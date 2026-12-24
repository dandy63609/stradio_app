import AVFoundation
import CallKit
import Flutter
import UIKit

/// Shares the phone's sound output with other apps. Tells the Dart audio engine
/// (audio_focus_service.dart) when a call or another app takes over, and when
/// earphones are unplugged. Android's version is StradioAudioFocus.kt.
final class StradioAudioSession {
  /// The sound engine needs a moment to stop its output after the last sound.
  private static let releaseDelay: TimeInterval = 1

  private let channel: FlutterMethodChannel
  private let session = AVAudioSession.sharedInstance()
  private var observers: [NSObjectProtocol] = []
  private var release: DispatchWorkItem?

  /// iOS leaves about 30 seconds after another app takes the sound. Short
  /// interruptions, such as an alarm, are over by then.
  private let patience: TimeInterval
  private let calls = CXCallObserver()
  /// Between "request" or "share" and "abandon": during a run or a preview.
  private var isHeld = false
  private var wantsMixing = true
  private var isInterrupted = false
  private var retry: DispatchWorkItem?
  private var extraTime = UIBackgroundTaskIdentifier.invalid

  init(messenger: FlutterBinaryMessenger, patience: TimeInterval = 20) {
    self.patience = patience
    channel = FlutterMethodChannel(name: "stradio/audio_focus", binaryMessenger: messenger)
    // Loading sounds must not stop the music that someone is already playing.
    configure(mixing: true)

    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else { return result(nil) }
      switch call.method {
      case "request":
        result(self.activate(mixing: false))
      case "share":
        result(self.activate(mixing: true))
      case "abandon":
        self.isHeld = false
        self.stopWaiting()
        self.releaseSoon()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    let center = NotificationCenter.default
    observers = [
      center.addObserver(
        forName: AVAudioSession.interruptionNotification, object: session, queue: .main
      ) { [weak self] in self?.interrupted($0) },
      center.addObserver(
        forName: AVAudioSession.routeChangeNotification, object: session, queue: .main
      ) { [weak self] in self?.routeChanged($0) },
      // iOS restarted its sound system.
      center.addObserver(
        forName: AVAudioSession.mediaServicesWereResetNotification, object: session, queue: .main
      ) { [weak self] _ in
        self?.isInterrupted = true
        self?.stayAwake()
      },
      // iOS does not always report the end of an interruption to a sleeping app.
      center.addObserver(
        forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main
      ) { [weak self] _ in self?.stayAwake() },
    ]
  }

  deinit {
    observers.forEach { NotificationCenter.default.removeObserver($0) }
  }

  /// `.playback` also sounds with the ring switch on silent and with the screen
  /// locked. With [mixing] other apps keep playing.
  @discardableResult
  private func configure(mixing: Bool) -> Bool {
    do {
      try session.setCategory(.playback, mode: .default, options: mixing ? [.mixWithOthers] : [])
      return true
    } catch {
      NSLog("Stradio: audio category failed: \(error)")
      return false
    }
  }

  private func activate(mixing: Bool) -> String {
    release?.cancel()
    release = nil
    isHeld = true
    wantsMixing = mixing
    guard configure(mixing: mixing) else { return "denied" }
    do {
      try session.setActive(true)
      isInterrupted = false
      stopWaiting()
      return "granted"
    } catch {
      isInterrupted = true
      stayAwake(after: 0.5)
      NSLog("Stradio: audio session failed: \(error)")
      // A phone call has priority. The runner can turn the music on later.
      let code = AVAudioSession.ErrorCode(rawValue: (error as NSError).code)
      return code == .insufficientPriority || code == .cannotInterruptOthers
        ? "delayed" : "denied"
    }
  }

  /// Gives the sound output back, so other music can go on.
  private func releaseSoon() {
    release?.cancel()
    let work = DispatchWorkItem { [weak self] in
      guard let self else { return }
      self.release = nil
      try? self.session.setActive(false, options: .notifyOthersOnDeactivation)
      self.configure(mixing: true)
    }
    release = work
    DispatchQueue.main.asyncAfter(deadline: .now() + Self.releaseDelay, execute: work)
  }

  private func interrupted(_ notification: Notification) {
    guard
      let info = notification.userInfo,
      let value = info[AVAudioSessionInterruptionTypeKey] as? UInt,
      let type = AVAudioSession.InterruptionType(rawValue: value)
    else { return }

    switch type {
    case .began:
      // Reason 1 only reports that iOS had put the app to sleep earlier.
      if info[AVAudioSessionInterruptionReasonKey] as? UInt == 1 { return }
      isInterrupted = true
      send("lostBriefly")
      stayAwake(after: patience)
    case .ended:
      let options = AVAudioSession.InterruptionOptions(
        rawValue: info[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0)
      if options.contains(.shouldResume) {
        takeBack()
      } else {
        stayAwake()
      }
    @unknown default:
      break
    }
  }

  /// Without sound output iOS puts the app to sleep once the screen is locked,
  /// and steps are lost. So when another app keeps the sound, for example a
  /// music player or a call, Stradio stays on silently next to it.
  private func stayAwake(after delay: TimeInterval = 0) {
    guard isHeld, isInterrupted else { return }
    retry?.cancel()
    if extraTime == .invalid {
      extraTime = UIApplication.shared.beginBackgroundTask { [weak self] in self?.stopWaiting() }
    }
    let work = DispatchWorkItem { [weak self] in
      guard let self, self.isHeld, self.isInterrupted else { return }
      guard self.configure(mixing: true), (try? self.session.setActive(true)) != nil else {
        // iOS refuses during some calls. Try again as long as it lets us run.
        return self.stayAwake(after: 3)
      }
      self.isInterrupted = false
      self.stopWaiting()
      self.send("outputKept")
      self.takeBackAfterCall()
    }
    retry = work
    DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
  }

  /// iOS may not report the end of a call that Stradio stayed awake in.
  private func takeBackAfterCall() {
    guard isInCall else { return }
    let work = DispatchWorkItem { [weak self] in
      guard let self, self.isHeld else { return }
      if self.isInCall { self.takeBackAfterCall() } else { self.takeBack() }
    }
    retry = work
    DispatchQueue.main.asyncAfter(deadline: .now() + 2, execute: work)
  }

  private var isInCall: Bool { calls.calls.contains { !$0.hasEnded } }

  /// The interruption is over, so the music may play again.
  private func takeBack() {
    guard isHeld else { return }
    if !configure(mixing: wantsMixing) || (try? session.setActive(true)) == nil {
      configure(mixing: true)
      try? session.setActive(true)
    }
    isInterrupted = false
    stopWaiting()
    send("gained")
  }

  private func stopWaiting() {
    retry?.cancel()
    retry = nil
    guard extraTime != .invalid else { return }
    UIApplication.shared.endBackgroundTask(extraTime)
    extraTime = .invalid
  }

  private func routeChanged(_ notification: Notification) {
    guard
      let info = notification.userInfo,
      info[AVAudioSessionRouteChangeReasonKey] as? UInt
        == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue,
      let previous = info[AVAudioSessionRouteChangePreviousRouteKey]
        as? AVAudioSessionRouteDescription
    else { return }
    if Self.isPrivate(previous.outputs.map(\.portType)) { send("earphonesRemoved") }
  }

  /// True when nobody but the runner could hear these outputs.
  static func isPrivate(_ outputs: [AVAudioSession.Port]) -> Bool {
    let personal: Set<AVAudioSession.Port> = [
      .headphones, .bluetoothA2DP, .bluetoothLE, .bluetoothHFP, .usbAudio, .lineOut, .carAudio,
      .airPlay,
    ]
    return outputs.contains(where: personal.contains)
  }

  private func send(_ event: String) {
    channel.invokeMethod(event, arguments: nil)
  }
}
