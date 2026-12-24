import Flutter
import MediaPlayer
import UIKit

/// Shows the run on the lock screen and in Control Center, and reports the play
/// and pause buttons there. The Dart side is IosWorkoutControls in
/// foreground_notification_service.dart.
final class StradioWorkoutControls {
  private let channel: FlutterMethodChannel
  private let center = MPNowPlayingInfoCenter.default()
  private let commands = MPRemoteCommandCenter.shared()
  private var isShown = false

  private lazy var artwork: MPMediaItemArtwork? = {
    guard let image = UIImage(named: "NowPlaying") else { return nil }
    return MPMediaItemArtwork(boundsSize: image.size) { _ in image }
  }()

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "stradio/workout_controls", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "show":
        self?.show(call.arguments as? [String: Any] ?? [:])
        result(nil)
      case "hide":
        self?.hide()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func show(_ run: [String: Any]) {
    if !isShown {
      isShown = true
      listen()
    }
    let isPlaying = run["isPlaying"] as? Bool ?? false
    var info: [String: Any] = [
      MPMediaItemPropertyTitle: run["title"] as? String ?? "Stradio",
      MPMediaItemPropertyArtist: run["text"] as? String ?? "",
      MPNowPlayingInfoPropertyElapsedPlaybackTime: run["elapsedSeconds"] as? Double ?? 0,
      MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0,
    ]
    info[MPMediaItemPropertyArtwork] = artwork
    center.nowPlayingInfo = info
    center.playbackState = isPlaying ? .playing : .paused
  }

  private func hide() {
    guard isShown else { return }
    isShown = false
    for command in [commands.playCommand, commands.pauseCommand, commands.togglePlayPauseCommand] {
      command.removeTarget(nil)
    }
    center.nowPlayingInfo = nil
    center.playbackState = .stopped
  }

  private func listen() {
    // Nothing can be skipped or rewound during a run.
    commands.changePlaybackPositionCommand.isEnabled = false
    for (command, action) in [
      (commands.playCommand, "play"),
      (commands.pauseCommand, "pause"),
      (commands.togglePlayPauseCommand, "toggle"),
    ] {
      command.isEnabled = true
      command.addTarget { [weak self] _ in
        guard let self else { return .commandFailed }
        self.channel.invokeMethod(action, arguments: nil)
        return .success
      }
    }
  }
}
