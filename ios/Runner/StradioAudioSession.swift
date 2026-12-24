import AVFoundation
import Flutter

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

  init(messenger: FlutterBinaryMessenger) {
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
    guard configure(mixing: mixing) else { return "denied" }
    do {
      try session.setActive(true)
      return "granted"
    } catch {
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
      send("lostBriefly")
    case .ended:
      let options = AVAudioSession.InterruptionOptions(
        rawValue: info[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0)
      guard options.contains(.shouldResume) else { return }
      try? session.setActive(true)
      send("gained")
    @unknown default:
      break
    }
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
