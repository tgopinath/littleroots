import AVFoundation
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var speech: Speech?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    keepRecordsOutOfBackup()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  /// The database key never leaves this device, so a restored copy could not be opened. Children's records stay out of iCloud.
  private func keepRecordsOutOfBackup() {
    guard var dir = try? FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true) else { return }
    var v = URLResourceValues()
    v.isExcludedFromBackup = true
    try? dir.setResourceValues(v)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    speech = Speech(messenger: engineBridge.applicationRegistrar.messenger())
  }
}

/// The device's own voice. `speak` answers once: "done", "stopped", or "missing" when no voice for the language is installed.
final class Speech: NSObject, AVSpeechSynthesizerDelegate {
  private let synth = AVSpeechSynthesizer()
  private let channel: FlutterMethodChannel
  private var open: (utterance: AVSpeechUtterance, result: FlutterResult)?

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "littleroots/speech", binaryMessenger: messenger)
    super.init()
    synth.delegate = self
    channel.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "speak": self?.speak(call.arguments as? [String: Any] ?? [:], result)
      case "voices": result(Speech.voices((call.arguments as? [String: Any])?["lang"] as? String ?? "en-IN").map(Speech.describe))
      case "stop":
        self?.stop()
        result(nil)
      default: result(FlutterMethodNotImplemented)
      }
    }
  }

  /// Voices for the language, best first: downloaded high-quality ones, then the warmer built-in ones. Joke and old robotic voices are left out.
  private static func voices(_ lang: String) -> [AVSpeechSynthesisVoice] {
    func score(_ v: AVSpeechSynthesisVoice) -> Int {
      v.quality.rawValue * 100 + (v.gender == .female ? 20 : 0) + (v.language == lang ? 10 : 0) + (v.identifier.contains("super-compact") ? 0 : 5) + (v.language == "en-US" ? 1 : 0)
    }
    return AVSpeechSynthesisVoice.speechVoices()
      .filter { $0.language.prefix(2) == lang.prefix(2) && !$0.identifier.contains("eloquence") && !$0.identifier.contains("speech.synthesis.voice") }
      .sorted { (score($0), $1.name) > (score($1), $0.name) }
  }

  private static func describe(_ v: AVSpeechSynthesisVoice) -> [String: Any] {
    ["id": v.identifier, "name": v.name.components(separatedBy: " (")[0], "region": String(v.language.suffix(2)), "natural": v.quality != .default]
  }

  private func speak(_ a: [String: Any], _ result: @escaping FlutterResult) {
    stop()
    let lang = a["lang"] as? String ?? "en-IN"
    let all = Speech.voices(lang), chosen = a["voice"] as? String
    guard let voice = all.first(where: { $0.identifier == chosen }) ?? all.first else {
      return result("missing")
    }
    try? AVAudioSession.sharedInstance().setCategory(.playback, options: .mixWithOthers)
    let u = AVSpeechUtterance(string: a["text"] as? String ?? "")
    u.voice = voice
    u.rate = AVSpeechUtteranceDefaultSpeechRate * Float(a["rate"] as? Double ?? 1)
    u.pitchMultiplier = voice.quality == .default ? 1.08 : 1 // the small built-in voices sound flat
    u.volume = Float(a["volume"] as? Double ?? 1)
    open = (u, result)
    synth.speak(u)
  }

  private func stop() {
    if let o = open {
      open = nil
      o.result("stopped")
    }
    if synth.isSpeaking { synth.stopSpeaking(at: .immediate) }
  }

  private func finish(_ u: AVSpeechUtterance, _ how: String) {
    DispatchQueue.main.async {
      guard let o = self.open, o.utterance === u else { return }
      self.open = nil
      o.result(how)
    }
  }

  func speechSynthesizer(_ s: AVSpeechSynthesizer, didFinish u: AVSpeechUtterance) { finish(u, "done") }
  func speechSynthesizer(_ s: AVSpeechSynthesizer, didCancel u: AVSpeechUtterance) { finish(u, "stopped") }
}
