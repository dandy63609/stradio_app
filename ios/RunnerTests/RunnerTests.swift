import AVFoundation
import XCTest

@testable import Runner

class RunnerTests: XCTestCase {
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
