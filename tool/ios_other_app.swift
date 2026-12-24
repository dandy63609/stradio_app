import AVFoundation
import UIKit

/// A tiny music app for the test drive. It takes the sound away from Stradio,
/// like Spotify would. Not part of the released app.
@main
final class OtherApp: UIResponder, UIApplicationDelegate {
  var window: UIWindow?
  private let engine = AVAudioEngine()

  func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    window = UIWindow(frame: UIScreen.main.bounds)
    window?.rootViewController = UIViewController()
    window?.rootViewController?.view.backgroundColor = .systemGreen
    window?.makeKeyAndVisible()

    var phase = 0.0
    let format = engine.outputNode.outputFormat(forBus: 0)
    let tone = AVAudioSourceNode { _, _, frames, buffers in
      let list = UnsafeMutableAudioBufferListPointer(buffers)
      for frame in 0..<Int(frames) {
        phase += 440.0 / format.sampleRate
        let value = Float(sin(phase * 2 * .pi)) * 0.1
        for buffer in list {
          buffer.mData?.assumingMemoryBound(to: Float.self)[frame] = value
        }
      }
      return noErr
    }
    do {
      try AVAudioSession.sharedInstance().setCategory(.playback)
      try AVAudioSession.sharedInstance().setActive(true)
      engine.attach(tone)
      engine.connect(tone, to: engine.mainMixerNode, format: format)
      try engine.start()
      NSLog("OtherApp: playing")
    } catch {
      NSLog("OtherApp: \(error)")
    }
    return true
  }
}
