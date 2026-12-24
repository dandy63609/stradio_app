import AVFoundation
import Flutter
import XCTest

@testable import Runner

/// Stands in for the Dart side and notes what it is told.
private final class DartSide: NSObject, FlutterBinaryMessenger {
  private(set) var events: [String] = []
  private var handler: FlutterBinaryMessageHandler?
  private let codec = FlutterStandardMethodCodec.sharedInstance()

  func send(onChannel channel: String, message: Data?) { note(message) }

  func send(onChannel channel: String, message: Data?, binaryReply callback: FlutterBinaryReply?) {
    note(message)
  }

  func setMessageHandlerOnChannel(
    _ channel: String, binaryMessageHandler handler: FlutterBinaryMessageHandler?
  ) -> FlutterBinaryMessengerConnection {
    self.handler = handler
    return 1
  }

  func cleanUpConnection(_ connection: FlutterBinaryMessengerConnection) {}

  func call(_ method: String) {
    handler?(codec.encode(FlutterMethodCall(methodName: method, arguments: nil))) { _ in }
  }

  private func note(_ message: Data?) {
    if let message { events.append(codec.decodeMethodCall(message).method) }
  }
}

class RunnerTests: XCTestCase {
  private func interrupt(_ type: AVAudioSession.InterruptionType, resume: Bool = false) {
    NotificationCenter.default.post(
      name: AVAudioSession.interruptionNotification, object: AVAudioSession.sharedInstance(),
      userInfo: [
        AVAudioSessionInterruptionTypeKey: type.rawValue,
        AVAudioSessionInterruptionOptionKey:
          resume ? AVAudioSession.InterruptionOptions.shouldResume.rawValue : 0,
      ])
  }

  private func wait(_ seconds: TimeInterval) {
    RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds))
  }

  func testMusicReturnsAfterAnAlarm() {
    let dart = DartSide()
    let audio = StradioAudioSession(messenger: dart, patience: 5)
    dart.call("request")
    interrupt(.began)
    interrupt(.ended, resume: true)
    wait(0.5)
    XCTAssertEqual(dart.events, ["lostBriefly", "gained"])
    XCTAssertFalse(AVAudioSession.sharedInstance().categoryOptions.contains(.mixWithOthers))
    dart.call("abandon")
    withExtendedLifetime(audio) {}
  }

  func testStaysAwakeNextToAnotherMusicApp() {
    let dart = DartSide()
    let audio = StradioAudioSession(messenger: dart, patience: 0.3)
    dart.call("request")
    interrupt(.began)
    wait(1)
    XCTAssertEqual(dart.events, ["lostBriefly", "outputKept"])
    XCTAssertTrue(AVAudioSession.sharedInstance().categoryOptions.contains(.mixWithOthers))
    // The runner taps "Music paused": Stradio takes the sound over again.
    dart.call("request")
    XCTAssertFalse(AVAudioSession.sharedInstance().categoryOptions.contains(.mixWithOthers))
    dart.call("abandon")
    withExtendedLifetime(audio) {}
  }

  func testLeavesTheSoundAloneWithoutARun() {
    let dart = DartSide()
    let audio = StradioAudioSession(messenger: dart, patience: 0.1)
    dart.call("request")
    dart.call("abandon")
    interrupt(.began)
    interrupt(.ended)
    wait(1.5)
    XCTAssertFalse(dart.events.contains("outputKept"))
    XCTAssertFalse(dart.events.contains("gained"))
    withExtendedLifetime(audio) {}
  }

  func testUnpluggingEarphonesStopsMusicButTheSpeakerDoesNot() {
    XCTAssertTrue(StradioAudioSession.isPrivate([.bluetoothA2DP]))
    XCTAssertTrue(StradioAudioSession.isPrivate([.headphones]))
    XCTAssertFalse(StradioAudioSession.isPrivate([.builtInSpeaker]))
    XCTAssertFalse(StradioAudioSession.isPrivate([]))
  }

  /// iOS closes the app at once when it uses one of these without a text.
  func testEveryPermissionHasAnExplanation() {
    for key in [
      "NSMotionUsageDescription", "NSCameraUsageDescription",
      "NSPhotoLibraryUsageDescription", "NSPhotoLibraryAddUsageDescription",
    ] {
      let text = Bundle.main.object(forInfoDictionaryKey: key) as? String
      XCTAssertFalse(text?.isEmpty ?? true, key)
    }
  }

  func testRunGoesOnWithTheScreenLocked() {
    let modes = Bundle.main.object(forInfoDictionaryKey: "UIBackgroundModes") as? [String]
    XCTAssertEqual(modes, ["audio"])
  }
}
