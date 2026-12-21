import AuthenticationServices
import AVFoundation
import Darwin
import Flutter
import PDFKit
import UIKit
import UniformTypeIdentifiers
import UserNotifications
import Vision

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var nativeBridge: KandlyStudioIOSBridge?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "KandlyStudioNativePlugin") {
      let channel = FlutterMethodChannel(
        name: "com.kandly.studio/native",
        binaryMessenger: registrar.messenger()
      )
      let bridge = KandlyStudioIOSBridge()
      self.nativeBridge = bridge
      channel.setMethodCallHandler { [weak bridge] call, result in
        bridge?.handle(call, result: result)
      }
    }
  }
}

private final class KandlyStudioIOSBridge: NSObject, UIDocumentPickerDelegate, ASWebAuthenticationPresentationContextProviding {
  private var audioPlayer: AVAudioPlayer?
  private var pendingPickerResult: FlutterResult?
  private var activeAuthSession: ASWebAuthenticationSession?
  private lazy var pencilSoundEngine = PencilPaperSoundEngine()
  private lazy var focusSoundEngine = FocusChimeSoundEngine()
  private var activeBonjourDiscovery: KandlyBonjourDiscovery?

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any]
    switch call.method {
    case "pickFileBytes":
      let exts = args?["extensions"] as? [String] ?? []
      pickFileBytes(extensions: exts, result: result)
    case "saveExportFile":
      guard let filename = args?["filename"] as? String,
            let typedData = args?["bytes"] as? FlutterStandardTypedData else {
        result(false)
        return
      }
      saveExportFile(filename: filename, data: typedData.data, result: result)
    case "renderPdfPage":
      guard let typedData = args?["bytes"] as? FlutterStandardTypedData else {
        result(nil)
        return
      }
      let pageIndex = (args?["pageIndex"] as? NSNumber)?.intValue ?? 0
      let width = (args?["width"] as? NSNumber)?.doubleValue ?? 1224.0
      let height = (args?["height"] as? NSNumber)?.doubleValue ?? 1584.0
      renderPdfPage(data: typedData.data, pageIndex: pageIndex, width: width, height: height, result: result)
    case "pasteClipboardImage":
      pasteClipboardImage(result: result)
    case "recognizeHandwritingVision":
      guard let typedData = args?["bytes"] as? FlutterStandardTypedData else {
        result(nil)
        return
      }
      let langs = args?["languages"] as? [String] ?? ["es-ES", "en-US"]
      recognizeHandwritingVision(data: typedData.data, languages: langs, result: result)
    case "googleOAuthAuthorize":
      guard let authUrlStr = args?["authUrl"] as? String,
            let scheme = args?["callbackScheme"] as? String,
            let authUrl = URL(string: authUrlStr) else {
        result(nil)
        return
      }
      googleOAuthAuthorize(authUrl: authUrl, callbackScheme: scheme, result: result)
    case "audioLoadBytes":
      guard let typedData = args?["bytes"] as? FlutterStandardTypedData else {
        result(FlutterError(code: "INVALID_ARGS", message: "Missing audio bytes", details: nil))
        return
      }
      let mimeType = args?["mimeType"] as? String ?? ""
      audioLoadBytes(data: typedData.data, mimeType: mimeType, result: result)
    case "audioPlay":
      audioPlay(result: result)
    case "audioPause":
      audioPlayer?.pause()
      result(true)
    case "audioSeek":
      let posMs = (args?["positionMs"] as? NSNumber)?.intValue ?? 0
      audioSeek(positionMs: posMs, result: result)
    case "audioPosition":
      audioPosition(result: result)
    case "audioDispose":
      audioPlayer?.stop()
      audioPlayer = nil
      result(true)
    case "writingSoundUpdate":
      let active = (args?["active"] as? NSNumber)?.boolValue ?? false
      let velocity = (args?["velocity"] as? NSNumber)?.doubleValue ?? 0.0
      let pressure = (args?["pressure"] as? NSNumber)?.doubleValue ?? 1.0
      let tool = args?["tool"] as? String ?? "fountain_pen"
      let volume = (args?["volume"] as? NSNumber)?.doubleValue ?? 0.75
      let texture = args?["texture"] as? String ?? "cotton"
      pencilSoundEngine.update(
        active: active,
        velocity: velocity,
        pressure: pressure,
        tool: tool,
        volume: volume,
        texture: texture
      )
      result(true)
    case "writingSoundClick":
      let kind = args?["kind"] as? String ?? "snap"
      let volume = (args?["volume"] as? NSNumber)?.doubleValue ?? 0.75
      pencilSoundEngine.playClick(kind: kind, volume: volume)
      result(true)
    case "writingSoundStop":
      pencilSoundEngine.stop()
      result(true)
    case "playFocusChime":
      let chime = args?["chime"] as? String ?? "zen_bowl"
      let volume = (args?["volume"] as? NSNumber)?.doubleValue ?? 0.85
      focusSoundEngine.playChime(id: chime, volume: volume)
      result(true)
    case "setFocusAmbient":
      let ambient = args?["ambient"] as? String ?? "none"
      let active = (args?["active"] as? NSNumber)?.boolValue ?? false
      let volume = (args?["volume"] as? NSNumber)?.doubleValue ?? 0.35
      focusSoundEngine.setAmbient(id: ambient, active: active, volume: volume)
      result(true)
    case "discoverLocalMacServers":
      let timeoutMs = (args?["timeoutMs"] as? NSNumber)?.intValue ?? 2400
      discoverLocalMacServers(timeoutMs: timeoutMs, result: result)
    case "scanMacQrCode":
      scanMacQrCode(result: result)
    case "scheduleDailyReminder":
      let enabled = (args?["enabled"] as? NSNumber)?.boolValue ?? false
      let hour = (args?["hour"] as? NSNumber)?.intValue ?? 6
      let minute = (args?["minute"] as? NSNumber)?.intValue ?? 0
      let title = args?["title"] as? String ?? "Kandly · Momento de repasar"
      let body = args?["body"] as? String ?? "Tus tarjetas de hoy están listas para repasar."
      scheduleDailyReminder(enabled: enabled, hour: hour, minute: minute, title: title, body: body, result: result)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func pickFileBytes(extensions: [String], result: @escaping FlutterResult) {
    DispatchQueue.main.async {
      if let previous = self.pendingPickerResult {
        previous(nil)
        self.pendingPickerResult = nil
      }

      guard let presenter = self.topViewController() else {
        result(nil)
        return
      }

      var normalizedExts: [String] = []
      for rawExt in extensions {
        let ext = rawExt.trimmingCharacters(in: CharacterSet(charactersIn: ". ")).lowercased()
        if !ext.isEmpty {
          normalizedExts.append(ext)
        }
      }

      let picker: UIDocumentPickerViewController
      if #available(iOS 14.0, *) {
        var contentTypes: [UTType] = []
        var hasCustomExtension = false
        for ext in normalizedExts {
          if ext == "pdf" {
            contentTypes.append(.pdf)
          } else if ext == "png" {
            contentTypes.append(.png)
          } else if ext == "jpg" || ext == "jpeg" {
            contentTypes.append(.jpeg)
          } else if ext == "webp" {
            contentTypes.append(.webP)
          } else if let ut = UTType(filenameExtension: ext) {
            contentTypes.append(ut)
            if ut.isDynamic {
              hasCustomExtension = true
            }
          } else {
            hasCustomExtension = true
          }
        }
        if contentTypes.isEmpty || hasCustomExtension {
          contentTypes.append(.zip)
          contentTypes.append(.data)
          contentTypes.append(.item)
        }
        picker = UIDocumentPickerViewController(forOpeningContentTypes: contentTypes, asCopy: true)
      } else {
        var legacyTypes: [String] = []
        for ext in normalizedExts {
          if ext == "pdf" {
            legacyTypes.append("com.adobe.pdf")
          } else if ext == "png" {
            legacyTypes.append("public.png")
          } else if ext == "jpg" || ext == "jpeg" {
            legacyTypes.append("public.jpeg")
          } else {
            legacyTypes.append("public.data")
            legacyTypes.append("public.item")
          }
        }
        if legacyTypes.isEmpty {
          legacyTypes = ["public.data", "public.item"]
        }
        picker = UIDocumentPickerViewController(documentTypes: legacyTypes, in: .import)
      }
      picker.allowsMultipleSelection = false
      picker.delegate = self
      self.pendingPickerResult = result
      presenter.present(picker, animated: true, completion: nil)
    }
  }

  func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
    guard let callback = pendingPickerResult else { return }
    pendingPickerResult = nil
    guard let url = urls.first else {
      callback(nil)
      return
    }
    DispatchQueue.global(qos: .userInitiated).async {
      let accessed = url.startAccessingSecurityScopedResource()
      defer {
        if accessed {
          url.stopAccessingSecurityScopedResource()
        }
      }
      let coordinator = NSFileCoordinator(filePresenter: nil)
      var coordErr: NSError?
      var loadedData: Data?
      var resolvedName = url.lastPathComponent

      coordinator.coordinate(readingItemAt: url, options: [.forUploading], error: &coordErr) { coordinatedUrl in
        // `.forUploading` automatically zips directory packages (like iOS `.cnote` bundles)
        // AND materializes iCloud Drive placeholders cleanly!
        loadedData = try? Data(contentsOf: coordinatedUrl)
        if resolvedName.isEmpty {
          resolvedName = coordinatedUrl.lastPathComponent
        }
      }
      if loadedData == nil {
        loadedData = try? Data(contentsOf: url)
      }
      DispatchQueue.main.async {
        if let data = loadedData, !data.isEmpty {
          callback([
            "name": resolvedName,
            "bytes": FlutterStandardTypedData(bytes: data),
          ])
        } else {
          callback(nil)
        }
      }
    }
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    guard let callback = pendingPickerResult else { return }
    pendingPickerResult = nil
    callback(nil)
  }

  private func saveExportFile(filename: String, data: Data, result: @escaping FlutterResult) {
    DispatchQueue.main.async {
      guard let presenter = self.topViewController() else {
        result(false)
        return
      }
      let safeName = filename.replacingOccurrences(of: "/", with: "_")
      let tempUrl = FileManager.default.temporaryDirectory.appendingPathComponent(safeName)
      do {
        try data.write(to: tempUrl, options: .atomic)
        let activity = UIActivityViewController(activityItems: [tempUrl], applicationActivities: nil)
        if let pop = activity.popoverPresentationController {
          pop.sourceView = presenter.view
          pop.sourceRect = CGRect(
            x: presenter.view.bounds.midX,
            y: 80,
            width: 1,
            height: 1
          )
        }
        presenter.present(activity, animated: true) {
          result(true)
        }
      } catch {
        result(false)
      }
    }
  }

  private func renderPdfPage(
    data: Data,
    pageIndex: Int,
    width: Double,
    height: Double,
    result: @escaping FlutterResult
  ) {
    DispatchQueue.global(qos: .userInitiated).async {
      guard let doc = PDFDocument(data: data),
            pageIndex >= 0,
            pageIndex < doc.pageCount,
            let page = doc.page(at: pageIndex) else {
        DispatchQueue.main.async { result(nil) }
        return
      }
      let size = CGSize(width: max(64.0, width), height: max(64.0, height))
      let img = page.thumbnail(of: size, for: .mediaBox)
      let png = img.pngData()
      DispatchQueue.main.async {
        if let pngData = png {
          result(FlutterStandardTypedData(bytes: pngData))
        } else {
          result(nil)
        }
      }
    }
  }

  private func pasteClipboardImage(result: @escaping FlutterResult) {
    DispatchQueue.main.async {
      if let image = UIPasteboard.general.image, let pngData = image.pngData() {
        result([
          "name": "clipboard.png",
          "bytes": FlutterStandardTypedData(bytes: pngData),
        ])
        return
      }
      result(nil)
    }
  }

  private func fileTypeHint(for mimeType: String) -> String? {
    let lower = mimeType.lowercased()
    if lower.contains("mp4") || lower.contains("m4a") || lower.contains("aac") {
      return AVFileType.m4a.rawValue
    }
    if lower.contains("wav") {
      return AVFileType.wav.rawValue
    }
    if lower.contains("mpeg") || lower.contains("mp3") {
      return AVFileType.mp3.rawValue
    }
    return nil
  }

  private func audioLoadBytes(data: Data, mimeType: String, result: @escaping FlutterResult) {
    audioPlayer?.stop()
    audioPlayer = nil
    do {
      let session = AVAudioSession.sharedInstance()
      try? session.setCategory(.playback, mode: .default)
      try? session.setActive(true)
      let player: AVAudioPlayer
      if let hint = fileTypeHint(for: mimeType),
         let hinted = try? AVAudioPlayer(data: data, fileTypeHint: hint) {
        player = hinted
      } else {
        player = try AVAudioPlayer(data: data)
      }
      player.prepareToPlay()
      self.audioPlayer = player
      let durMs = Int((player.duration * 1000.0).rounded())
      result(["durationMs": max(0, durMs)])
    } catch {
      result(
        FlutterError(
          code: "AUDIO_LOAD_FAILED",
          message: error.localizedDescription,
          details: nil
        )
      )
    }
  }

  private func audioPlay(result: @escaping FlutterResult) {
    guard let player = audioPlayer else {
      result(false)
      return
    }
    let session = AVAudioSession.sharedInstance()
    try? session.setCategory(.playback, mode: .default)
    try? session.setActive(true)
    result(player.play())
  }

  private func audioSeek(positionMs: Int, result: @escaping FlutterResult) {
    guard let player = audioPlayer else {
      result(0)
      return
    }
    let durSec = max(0.0, player.duration)
    let targetSec = min(max(0.0, Double(positionMs) / 1000.0), durSec)
    player.currentTime = targetSec
    result(Int((targetSec * 1000.0).rounded()))
  }

  private func audioPosition(result: @escaping FlutterResult) {
    guard let player = audioPlayer else {
      result(["positionMs": 0, "durationMs": 0, "isPlaying": false])
      return
    }
    let posMs = Int((player.currentTime * 1000.0).rounded())
    let durMs = Int((player.duration * 1000.0).rounded())
    result([
      "positionMs": max(0, posMs),
      "durationMs": max(0, durMs),
      "isPlaying": player.isPlaying,
    ])
  }

  private func recognizeHandwritingVision(
    data: Data,
    languages: [String],
    result: @escaping FlutterResult
  ) {
    DispatchQueue.global(qos: .userInitiated).async {
      guard let image = UIImage(data: data), let cgImage = image.cgImage else {
        DispatchQueue.main.async { result(nil) }
        return
      }
      let request = VNRecognizeTextRequest()
      request.recognitionLevel = .accurate
      request.usesLanguageCorrection = true
      if #available(iOS 16.0, *) {
        request.revision = VNRecognizeTextRequestRevision3
        request.automaticallyDetectsLanguage = languages.isEmpty
      }
      if !languages.isEmpty {
        request.recognitionLanguages = languages
      }
      request.customWords = [
        "Regresión", "regresión", "lineal", "linealmente",
        "independiente", "dependiente", "Decimos", "variable",
        "ecuación", "función", "derivada", "integral", "pendiente",
        "teorema", "demostración", "hipótesis", "definición",
        "matriz", "vector", "límite", "continua", "converge",
        "diverge", "f(x)", "y = mx + b", "Δx", "Δy"
      ]
      let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
      do {
        try handler.perform([request])
        let observations = request.results ?? []
        var lines: [String] = []
        var blocks: [[String: Any]] = []
        var confSum: Double = 0
        for obs in observations {
          if let best = obs.topCandidates(1).first {
            let trimmed = best.string.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty {
              lines.append(trimmed)
              confSum += Double(best.confidence)
              let bb = obs.boundingBox
              blocks.append([
                "text": trimmed,
                "x": Double(bb.origin.x),
                "y": Double(max(0.0, 1.0 - bb.origin.y - bb.height)),
                "w": Double(bb.size.width),
                "h": Double(bb.size.height),
                "confidence": Double(best.confidence),
              ])
            }
          }
        }
        let avgConf = lines.isEmpty ? 0.0 : (confSum / Double(lines.count))
        let joined = lines.joined(separator: "\n")
        DispatchQueue.main.async {
          result([
            "text": joined,
            "lines": lines,
            "blocks": blocks,
            "confidence": avgConf,
          ])
        }
      } catch {
        DispatchQueue.main.async { result(nil) }
      }
    }
  }

  private func googleOAuthAuthorize(
    authUrl: URL,
    callbackScheme: String,
    result: @escaping FlutterResult
  ) {
    DispatchQueue.main.async {
      let session = ASWebAuthenticationSession(
        url: authUrl,
        callbackURLScheme: callbackScheme
      ) { [weak self] callbackUrl, _ in
        self?.activeAuthSession = nil
        result(callbackUrl?.absoluteString)
      }
      session.presentationContextProvider = self
      session.prefersEphemeralWebBrowserSession = false
      self.activeAuthSession = session
      if !session.start() {
        self.activeAuthSession = nil
        result(nil)
      }
    }
  }

  func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    if let win = scenes.flatMap({ $0.windows }).first(where: { $0.isKeyWindow }) {
      return win
    }
    return scenes.flatMap { $0.windows }.first ?? ASPresentationAnchor()
  }

  private func discoverLocalMacServers(timeoutMs: Int, result: @escaping FlutterResult) {
    DispatchQueue.main.async {
      let discovery = KandlyBonjourDiscovery()
      self.activeBonjourDiscovery = discovery
      discovery.discover(timeoutMs: timeoutMs) { [weak self] servers in
        self?.activeBonjourDiscovery = nil
        result(servers)
      }
    }
  }

  private func scanMacQrCode(result: @escaping FlutterResult) {
    DispatchQueue.main.async {
      guard let presenter = self.topViewController() else {
        result(nil)
        return
      }
      let scanner = KandlyQrScannerViewController { code in
        result(code)
      }
      scanner.modalPresentationStyle = .formSheet
      presenter.present(scanner, animated: true, completion: nil)
    }
  }

  private func scheduleDailyReminder(
    enabled: Bool,
    hour: Int,
    minute: Int,
    title: String,
    body: String,
    result: @escaping FlutterResult
  ) {
    let center = UNUserNotificationCenter.current()
    let identifier = "kandly_daily_study_reminder"
    if !enabled {
      center.removePendingNotificationRequests(withIdentifiers: [identifier])
      result(true)
      return
    }
    center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
      guard granted else {
        DispatchQueue.main.async { result(false) }
        return
      }
      center.removePendingNotificationRequests(withIdentifiers: [identifier])
      let content = UNMutableNotificationContent()
      content.title = title
      content.body = body
      content.sound = .default
      var comps = DateComponents()
      comps.hour = max(0, min(23, hour))
      comps.minute = max(0, min(59, minute))
      let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
      let req = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
      center.add(req) { err in
        DispatchQueue.main.async { result(err == nil) }
      }
    }
  }

  private func topViewController() -> UIViewController? {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    let keyWindow = scenes
      .flatMap { $0.windows }
      .first { $0.isKeyWindow } ?? scenes.flatMap { $0.windows }.first
    var top = keyWindow?.rootViewController
    while let presented = top?.presentedViewController {
      top = presented
    }
    return top
  }
}

/// Procedural per-tool writing & tactile stationery sound synthesizer using AVAudioEngine.
/// Uses `.ambient` with `.mixWithOthers` so background audio/lecture playback is never interrupted.
private final class PencilPaperSoundEngine {
  private struct ToolProfile {
    let lpHz: Float
    let hpAlpha: Float
    let gainScale: Float
    let grainFreq: Float
    let grainDepth: Float
    let toothFloor: Float
  }

  private var engine: AVAudioEngine?
  private var sourceNode: AVAudioSourceNode?
  private let lock = NSLock()
  private var targetGain: Float = 0.0
  private var currentGain: Float = 0.0
  private var activeLpHz: Float = 2600.0
  private var activeHpAlpha: Float = 0.92
  private var activeGrainFreq: Float = 0.065
  private var activeGrainDepth: Float = 0.28
  private var activeToothFloor: Float = 0.72
  private var lastUpdateTs: CFTimeInterval = 0
  private var decayTimer: Timer?
  private var rngState: UInt64 = 0x9E3779B97F4A7C15
  private var lpState: Float = 0.0
  private var hpPrevIn: Float = 0.0
  private var hpPrevOut: Float = 0.0
  private var grainPhase: Float = 0.0

  // Short one-shot tactile click state (ruler snap, shape snap, tool click)
  private var clickSamplesLeft: Int = 0
  private var clickTotalSamples: Int = 1
  private var clickFreq: Float = 1480.0
  private var clickPhase: Float = 0.0
  private var clickGain: Float = 0.0
  private var sampleRate: Float = 44100.0

  private static func profile(for tool: String) -> ToolProfile {
    switch tool {
    case "pencil":
      // Crisp, toothy graphite whisper
      return ToolProfile(lpHz: 3200.0, hpAlpha: 0.90, gainScale: 1.05, grainFreq: 0.115, grainDepth: 0.34, toothFloor: 0.66)
    case "fountain_pen":
      // Delicate metallic nib glide with light capillary shimmer
      return ToolProfile(lpHz: 2450.0, hpAlpha: 0.93, gainScale: 0.85, grainFreq: 0.055, grainDepth: 0.18, toothFloor: 0.82)
    case "technical_pen":
      // Fine, steady micro-liner glide
      return ToolProfile(lpHz: 3800.0, hpAlpha: 0.86, gainScale: 0.72, grainFreq: 0.085, grainDepth: 0.16, toothFloor: 0.84)
    case "brush":
      // Warm, velvety bristle sweep
      return ToolProfile(lpHz: 1450.0, hpAlpha: 0.96, gainScale: 1.08, grainFreq: 0.028, grainDepth: 0.20, toothFloor: 0.80)
    case "highlighter":
      // Soft wide felt-tip swoosh
      return ToolProfile(lpHz: 1180.0, hpAlpha: 0.97, gainScale: 0.92, grainFreq: 0.022, grainDepth: 0.12, toothFloor: 0.88)
    case "eraser":
      // Damped rubber friction rub
      return ToolProfile(lpHz: 920.0, hpAlpha: 0.98, gainScale: 1.15, grainFreq: 0.048, grainDepth: 0.38, toothFloor: 0.62)
    case "lasso":
      // Airy silk selection whisper
      return ToolProfile(lpHz: 4200.0, hpAlpha: 0.83, gainScale: 0.50, grainFreq: 0.095, grainDepth: 0.14, toothFloor: 0.86)
    default:
      return ToolProfile(lpHz: 2600.0, hpAlpha: 0.92, gainScale: 0.90, grainFreq: 0.065, grainDepth: 0.24, toothFloor: 0.76)
    }
  }

  private static func textureMultiplier(for texture: String) -> (gain: Float, lp: Float, grain: Float) {
    switch texture {
    case "smooth":
      return (0.76, 0.84, 0.68)
    case "notebook":
      return (1.14, 1.16, 1.32)
    default: // "cotton"
      return (1.00, 1.00, 1.00)
    }
  }

  func update(
    active: Bool,
    velocity: Double,
    pressure: Double,
    tool: String = "fountain_pen",
    volume: Double = 0.75,
    texture: String = "cotton"
  ) {
    ensureStarted()
    let prof = Self.profile(for: tool)
    let tex = Self.textureMultiplier(for: texture)
    let normVel = min(max(Float(velocity) / 2.2, 0.0), 1.0)
    let normPress = min(max(Float(pressure), 0.4), 1.6)
    let normVol = min(max(Float(volume), 0.0), 1.0)
    let base = (0.018 + 0.092 * powf(normVel, 0.72)) * (0.7 + 0.25 * normPress)
    let g = active ? min(0.20, base * prof.gainScale * tex.gain * normVol) : 0.0

    lock.lock()
    targetGain = g
    activeLpHz = min(6500.0, max(500.0, prof.lpHz * tex.lp))
    activeHpAlpha = prof.hpAlpha
    activeGrainFreq = prof.grainFreq * tex.grain
    activeGrainDepth = prof.grainDepth
    activeToothFloor = prof.toothFloor
    lastUpdateTs = CFAbsoluteTimeGetCurrent()
    lock.unlock()

    DispatchQueue.main.async { [weak self] in
      self?.decayTimer?.invalidate()
      self?.decayTimer = Timer.scheduledTimer(withTimeInterval: 0.12, repeats: false) { [weak self] _ in
        self?.lock.lock()
        self?.targetGain = 0.0
        self?.lock.unlock()
      }
    }
  }

  func playClick(kind: String, volume: Double) {
    ensureStarted()
    let normVol = min(max(Float(volume), 0.0), 1.0)
    if normVol <= 0.01 { return }
    let freq: Float
    let durSec: Float
    let amp: Float
    switch kind {
    case "ruler":
      freq = 1950.0; durSec = 0.022; amp = 0.08
    case "tool":
      freq = 1320.0; durSec = 0.018; amp = 0.06
    default: // "snap"
      freq = 1560.0; durSec = 0.032; amp = 0.10
    }
    lock.lock()
    let count = max(64, Int(sampleRate * durSec))
    clickFreq = freq
    clickTotalSamples = count
    clickSamplesLeft = count
    clickPhase = 0.0
    clickGain = amp * normVol
    lock.unlock()
  }

  func stop() {
    lock.lock()
    targetGain = 0.0
    lock.unlock()
    DispatchQueue.main.async { [weak self] in
      self?.decayTimer?.invalidate()
      self?.decayTimer = nil
    }
  }

  private func ensureStarted() {
    if engine?.isRunning == true { return }
    let session = AVAudioSession.sharedInstance()
    try? session.setCategory(.ambient, options: [.mixWithOthers])
    try? session.setActive(true)

    let eng = AVAudioEngine()
    let format = eng.outputNode.outputFormat(forBus: 0)
    let sr = Float(max(22050.0, format.sampleRate))
    self.sampleRate = sr

    let node = AVAudioSourceNode { [weak self] _, _, frameCount, audioBufferList -> OSStatus in
      guard let self = self else { return noErr }
      let ablPointer = UnsafeMutableAudioBufferListPointer(audioBufferList)
      self.lock.lock()
      let tgt = (CFAbsoluteTimeGetCurrent() - self.lastUpdateTs > 0.18) ? 0.0 : self.targetGain
      let lpHz = self.activeLpHz
      let hpAlpha = self.activeHpAlpha
      let grainFreq = self.activeGrainFreq
      let grainDepth = self.activeGrainDepth
      let toothFloor = self.activeToothFloor
      self.lock.unlock()

      let alphaLp: Float = min(0.55, 2.0 * Float.pi * lpHz / sr)

      for frame in 0..<Int(frameCount) {
        self.currentGain += (tgt - self.currentGain) * 0.0045
        var sample: Float = 0.0

        if self.currentGain >= 0.0001 || tgt > 0.0 {
          // Xorshift64 white noise -> band-passed + tool/paper tooth micro-grain
          self.rngState ^= self.rngState >> 12
          self.rngState ^= self.rngState << 25
          self.rngState ^= self.rngState >> 27
          let raw = Float(Int64(bitPattern: self.rngState) & 0xFFFF) / 32768.0 - 1.0

          self.lpState += alphaLp * (raw - self.lpState)
          let hp = hpAlpha * (self.hpPrevOut + self.lpState - self.hpPrevIn)
          self.hpPrevIn = self.lpState
          self.hpPrevOut = hp

          self.grainPhase += grainFreq
          if self.grainPhase > 6.28318 { self.grainPhase -= 6.28318 }
          let tooth = toothFloor + grainDepth * sinf(self.grainPhase)
          sample += hp * self.currentGain * tooth
        }

        if self.clickSamplesLeft > 0 {
          let progress = Float(self.clickSamplesLeft) / Float(max(1, self.clickTotalSamples))
          let env = progress * progress
          self.clickPhase += (2.0 * Float.pi * self.clickFreq) / sr
          if self.clickPhase > 6.28318 { self.clickPhase -= 6.28318 }
          sample += sinf(self.clickPhase) * env * self.clickGain
          self.clickSamplesLeft -= 1
        }

        for buf in ablPointer {
          let ptr = buf.mData?.assumingMemoryBound(to: Float.self)
          ptr?[frame] = sample
        }
      }
      return noErr
    }

    eng.attach(node)
    eng.connect(node, to: eng.mainMixerNode, format: format)
    eng.mainMixerNode.outputVolume = 0.9
    do {
      try eng.start()
      self.engine = eng
      self.sourceNode = node
    } catch {
      // Ignore if audio device unavailable
    }
  }
}

/// Offline musical Pomodoro chime library (8 chimes) + gentle ambient sound beds (4 modes).
/// Uses `.ambient` with `.mixWithOthers` so music or lectures continue uninterrupted.
private final class FocusChimeSoundEngine {
  private struct ToneNote {
    let startSec: Double
    let durationSec: Double
    let freqHz: Float
    let gain: Float
    let harmonicRatio: Float
    let harmonicGain: Float
  }

  private var engine: AVAudioEngine?
  private var sourceNode: AVAudioSourceNode?
  private var sampleRate: Float = 44100.0
  private let lock = NSLock()

  // Active chime notes
  private var notes: [(startFrame: Int, totalFrames: Int, cursor: Int, freq: Float, gain: Float, harmRatio: Float, harmGain: Float, phase1: Float, phase2: Float)] = []
  private var frameCounter: Int = 0

  // Ambient bed state
  private var ambientId: String = "none"
  private var ambientTargetGain: Float = 0.0
  private var ambientCurrentGain: Float = 0.0
  private var rngState: UInt64 = 0xD1B54A32D192ED03
  private var rainLp1: Float = 0.0
  private var rainLp2: Float = 0.0
  private var tickPhaseSamples: Int = 0
  private var tickEnv: Float = 0.0
  private var tickOscPhase: Float = 0.0

  private static func chimeScore(for id: String) -> [ToneNote] {
    switch id {
    case "warm_marimba":
      return [
        ToneNote(startSec: 0.00, durationSec: 0.42, freqHz: 392.0, gain: 0.30, harmonicRatio: 4.0, harmonicGain: 0.08),
        ToneNote(startSec: 0.14, durationSec: 0.46, freqHz: 493.88, gain: 0.28, harmonicRatio: 4.0, harmonicGain: 0.07),
        ToneNote(startSec: 0.28, durationSec: 0.72, freqHz: 587.33, gain: 0.32, harmonicRatio: 4.0, harmonicGain: 0.06),
      ]
    case "soft_piano":
      return [
        ToneNote(startSec: 0.00, durationSec: 1.55, freqHz: 261.63, gain: 0.22, harmonicRatio: 2.0, harmonicGain: 0.10),
        ToneNote(startSec: 0.04, durationSec: 1.48, freqHz: 329.63, gain: 0.19, harmonicRatio: 2.0, harmonicGain: 0.08),
        ToneNote(startSec: 0.08, durationSec: 1.42, freqHz: 392.00, gain: 0.19, harmonicRatio: 2.0, harmonicGain: 0.08),
        ToneNote(startSec: 0.12, durationSec: 1.65, freqHz: 493.88, gain: 0.16, harmonicRatio: 2.0, harmonicGain: 0.06),
      ]
    case "desk_bell":
      return [
        ToneNote(startSec: 0.00, durationSec: 1.35, freqHz: 1046.5, gain: 0.28, harmonicRatio: 2.756, harmonicGain: 0.14),
        ToneNote(startSec: 0.00, durationSec: 1.10, freqHz: 2093.0, gain: 0.09, harmonicRatio: 1.0, harmonicGain: 0.0),
      ]
    case "soft_harp":
      return [
        ToneNote(startSec: 0.00, durationSec: 0.95, freqHz: 329.63, gain: 0.20, harmonicRatio: 2.0, harmonicGain: 0.06),
        ToneNote(startSec: 0.09, durationSec: 0.98, freqHz: 392.00, gain: 0.20, harmonicRatio: 2.0, harmonicGain: 0.06),
        ToneNote(startSec: 0.18, durationSec: 1.05, freqHz: 493.88, gain: 0.20, harmonicRatio: 2.0, harmonicGain: 0.05),
        ToneNote(startSec: 0.27, durationSec: 1.25, freqHz: 659.25, gain: 0.22, harmonicRatio: 2.0, harmonicGain: 0.05),
      ]
    case "crystal_drop":
      return [
        ToneNote(startSec: 0.00, durationSec: 0.72, freqHz: 1174.66, gain: 0.24, harmonicRatio: 2.0, harmonicGain: 0.08),
        ToneNote(startSec: 0.16, durationSec: 0.96, freqHz: 1567.98, gain: 0.20, harmonicRatio: 2.0, harmonicGain: 0.06),
      ]
    case "japanese_wood":
      return [
        ToneNote(startSec: 0.00, durationSec: 0.18, freqHz: 840.0, gain: 0.30, harmonicRatio: 1.62, harmonicGain: 0.12),
        ToneNote(startSec: 0.20, durationSec: 0.22, freqHz: 960.0, gain: 0.26, harmonicRatio: 1.62, harmonicGain: 0.10),
      ]
    case "subtle_pulse":
      return [
        ToneNote(startSec: 0.00, durationSec: 0.34, freqHz: 440.0, gain: 0.22, harmonicRatio: 1.5, harmonicGain: 0.03),
        ToneNote(startSec: 0.42, durationSec: 0.38, freqHz: 440.0, gain: 0.18, harmonicRatio: 1.5, harmonicGain: 0.03),
      ]
    default: // "zen_bowl"
      return [
        ToneNote(startSec: 0.00, durationSec: 2.15, freqHz: 293.66, gain: 0.28, harmonicRatio: 2.71, harmonicGain: 0.11),
        ToneNote(startSec: 0.00, durationSec: 1.85, freqHz: 295.40, gain: 0.16, harmonicRatio: 1.0, harmonicGain: 0.0),
      ]
    }
  }

  func playChime(id: String, volume: Double) {
    ensureStarted()
    let normVol = min(max(Float(volume), 0.0), 1.0)
    if normVol <= 0.01 { return }
    let score = Self.chimeScore(for: id)
    lock.lock()
    let baseFrame = frameCounter
    for note in score {
      notes.append((
        startFrame: baseFrame + Int(note.startSec * Double(sampleRate)),
        totalFrames: max(256, Int(note.durationSec * Double(sampleRate))),
        cursor: 0,
        freq: note.freqHz,
        gain: note.gain * normVol,
        harmRatio: note.harmonicRatio,
        harmGain: note.harmonicGain * normVol,
        phase1: 0.0,
        phase2: 0.0
      ))
    }
    lock.unlock()
  }

  func setAmbient(id: String, active: Bool, volume: Double) {
    let shouldPlay = active && id != "none" && volume > 0.01
    if shouldPlay {
      ensureStarted()
    }
    lock.lock()
    ambientId = id
    ambientTargetGain = shouldPlay ? min(0.18, Float(volume) * 0.22) : 0.0
    if !shouldPlay {
      tickEnv = 0.0
    }
    lock.unlock()
  }

  private func ensureStarted() {
    if engine?.isRunning == true { return }
    let session = AVAudioSession.sharedInstance()
    try? session.setCategory(.ambient, options: [.mixWithOthers])
    try? session.setActive(true)

    let eng = AVAudioEngine()
    let format = eng.outputNode.outputFormat(forBus: 0)
    let sr = Float(max(22050.0, format.sampleRate))
    self.sampleRate = sr

    let node = AVAudioSourceNode { [weak self] _, _, frameCount, audioBufferList -> OSStatus in
      guard let self = self else { return noErr }
      let ablPointer = UnsafeMutableAudioBufferListPointer(audioBufferList)

      self.lock.lock()
      for frame in 0..<Int(frameCount) {
        var sample: Float = 0.0
        let curGlobal = self.frameCounter
        self.frameCounter += 1

        // Mix active musical chime notes
        if !self.notes.isEmpty {
          var i = 0
          while i < self.notes.count {
            if curGlobal < self.notes[i].startFrame {
              i += 1
              continue
            }
            let c = self.notes[i].cursor
            let tot = self.notes[i].totalFrames
            if c >= tot {
              self.notes.remove(at: i)
              continue
            }
            let t = Float(c) / Float(tot)
            let attack = min(1.0, Float(c) / max(1.0, sr * 0.012))
            let decay = expf(-4.2 * t)
            let env = attack * decay

            self.notes[i].phase1 += (2.0 * Float.pi * self.notes[i].freq) / sr
            if self.notes[i].phase1 > 6.28318 { self.notes[i].phase1 -= 6.28318 }
            var s = sinf(self.notes[i].phase1) * self.notes[i].gain
            if self.notes[i].harmGain > 0.0 {
              self.notes[i].phase2 += (2.0 * Float.pi * self.notes[i].freq * self.notes[i].harmRatio) / sr
              if self.notes[i].phase2 > 6.28318 { self.notes[i].phase2 -= 6.28318 }
              s += sinf(self.notes[i].phase2) * self.notes[i].harmGain
            }
            sample += s * env
            self.notes[i].cursor = c + 1
            i += 1
          }
        }

        // Smooth ambient bed fade
        self.ambientCurrentGain += (self.ambientTargetGain - self.ambientCurrentGain) * 0.0012
        if self.ambientCurrentGain > 0.0002 {
          switch self.ambientId {
          case "gentle_rain":
            self.rngState ^= self.rngState >> 12
            self.rngState ^= self.rngState << 25
            self.rngState ^= self.rngState >> 27
            let white = Float(Int64(bitPattern: self.rngState) & 0xFFFF) / 32768.0 - 1.0
            self.rainLp1 += 0.08 * (white - self.rainLp1)
            self.rainLp2 += 0.028 * (self.rainLp1 - self.rainLp2)
            sample += self.rainLp2 * self.ambientCurrentGain * 1.4
          case "library_paper":
            self.rngState ^= self.rngState >> 12
            self.rngState ^= self.rngState << 25
            self.rngState ^= self.rngState >> 27
            let white = Float(Int64(bitPattern: self.rngState) & 0xFFFF) / 32768.0 - 1.0
            self.rainLp1 += 0.045 * (white - self.rainLp1)
            self.rainLp2 += 0.012 * (self.rainLp1 - self.rainLp2)
            sample += (self.rainLp1 - self.rainLp2) * self.ambientCurrentGain * 0.9
          case "soft_tick":
            let interval = Int(sr)
            if self.tickPhaseSamples % interval == 0 {
              self.tickEnv = 1.0
              self.tickOscPhase = 0.0
            }
            self.tickPhaseSamples += 1
            if self.tickEnv > 0.002 {
              let f: Float = ((self.tickPhaseSamples / interval) % 2 == 0) ? 1050.0 : 880.0
              self.tickOscPhase += (2.0 * Float.pi * f) / sr
              sample += sinf(self.tickOscPhase) * self.tickEnv * self.ambientCurrentGain * 0.55
              self.tickEnv *= 0.992
            }
          default:
            break
          }
        }

        // Soft limiter to prevent clipping
        let out = max(-0.85, min(0.85, sample))
        for buf in ablPointer {
          let ptr = buf.mData?.assumingMemoryBound(to: Float.self)
          ptr?[frame] = out
        }
      }
      self.lock.unlock()
      return noErr
    }

    eng.attach(node)
    eng.connect(node, to: eng.mainMixerNode, format: format)
    eng.mainMixerNode.outputVolume = 0.95
    do {
      try eng.start()
      self.engine = eng
      self.sourceNode = node
    } catch {
      // Ignore if audio device unavailable
    }
  }
}

private final class KandlyBonjourDiscovery: NSObject, NetServiceBrowserDelegate, NetServiceDelegate {
  private let browser = NetServiceBrowser()
  private var services: [NetService] = []
  private var discovered: [[String: Any]] = []
  private var completion: (([[String: Any]]) -> Void)?
  private var finished = false

  func discover(timeoutMs: Int, completion: @escaping ([[String: Any]]) -> Void) {
    self.completion = completion
    browser.delegate = self
    browser.searchForServices(ofType: "_kandly._tcp.", inDomain: "local.")
    let delay = Double(max(800, min(6000, timeoutMs))) / 1000.0
    DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
      self?.finish()
    }
  }

  func netServiceBrowser(_ browser: NetServiceBrowser, didFind service: NetService, moreComing: Bool) {
    services.append(service)
    service.delegate = self
    service.resolve(withTimeout: 2.0)
  }

  func netServiceDidResolveAddress(_ sender: NetService) {
    guard sender.port > 0 else { return }
    let ip = extractIPv4(from: sender.addresses) ?? sender.hostName?.trimmingCharacters(in: CharacterSet(charactersIn: "."))
    guard let host = ip, !host.isEmpty else { return }
    let url = "http://\(host):\(sender.port)"
    if !discovered.contains(where: { ($0["url"] as? String) == url }) {
      discovered.append([
        "name": sender.name,
        "host": host,
        "port": sender.port,
        "url": url,
      ])
    }
  }

  private func extractIPv4(from addresses: [Data]?) -> String? {
    guard let addresses = addresses else { return nil }
    for data in addresses {
      var addr = sockaddr_storage()
      if data.count <= MemoryLayout<sockaddr_storage>.size {
        (data as NSData).getBytes(&addr, length: data.count)
        if addr.ss_family == sa_family_t(AF_INET) {
          var sin = sockaddr_in()
          (data as NSData).getBytes(&sin, length: MemoryLayout<sockaddr_in>.size)
          var buf = [CChar](repeating: 0, count: Int(INET_ADDRSTRLEN))
          var inAddr = sin.sin_addr
          if inet_ntop(AF_INET, &inAddr, &buf, socklen_t(INET_ADDRSTRLEN)) != nil {
            return String(cString: buf)
          }
        }
      }
    }
    return nil
  }

  private func finish() {
    guard !finished else { return }
    finished = true
    browser.stop()
    for s in services { s.stop() }
    services.removeAll()
    completion?(discovered)
    completion = nil
  }
}

private final class KandlyQrScannerViewController: UIViewController, AVCaptureMetadataOutputObjectsDelegate {
  private let onScanned: (String?) -> Void
  private var session: AVCaptureSession?
  private var previewLayer: AVCaptureVideoPreviewLayer?
  private var didComplete = false

  init(onScanned: @escaping (String?) -> Void) {
    self.onScanned = onScanned
    super.init(nibName: nil, bundle: nil)
  }

  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = .black

    let status = AVCaptureDevice.authorizationStatus(for: .video)
    if status == .notDetermined {
      AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
        DispatchQueue.main.async {
          if granted { self?.setupCamera() } else { self?.finishWith(nil) }
        }
      }
    } else if status == .authorized {
      setupCamera()
    } else {
      setupOverlay(message: "Activa el permiso de Cámara en Ajustes del iPad para escanear el QR.")
    }
  }

  private func setupCamera() {
    let cap = AVCaptureSession()
    guard let device = AVCaptureDevice.default(for: .video),
          let input = try? AVCaptureDeviceInput(device: device),
          cap.canAddInput(input) else {
      setupOverlay(message: "Cámara no disponible en este dispositivo.")
      return
    }
    cap.addInput(input)
    let output = AVCaptureMetadataOutput()
    if cap.canAddOutput(output) {
      cap.addOutput(output)
      output.setMetadataObjectsDelegate(self, queue: .main)
      output.metadataObjectTypes = [.qr]
    }
    let layer = AVCaptureVideoPreviewLayer(session: cap)
    layer.videoGravity = .resizeAspectFill
    layer.frame = view.bounds
    view.layer.insertSublayer(layer, at: 0)
    self.previewLayer = layer
    self.session = cap
    updatePreviewOrientation()
    setupOverlay(message: "Apunta al código QR que aparece en tu Mac")
    DispatchQueue.global(qos: .userInitiated).async {
      cap.startRunning()
    }
  }

  private func updatePreviewOrientation() {
    previewLayer?.frame = view.bounds
    guard let connection = previewLayer?.connection else { return }
    let interfaceOrientation = view.window?.windowScene?.interfaceOrientation
      ?? UIApplication.shared.windows.first?.windowScene?.interfaceOrientation
      ?? .portrait

    if #available(iOS 17.0, *) {
      let angle: CGFloat
      switch interfaceOrientation {
      case .portrait:
        angle = 90
      case .landscapeLeft:
        angle = 180
      case .landscapeRight:
        angle = 0
      case .portraitUpsideDown:
        angle = 270
      default:
        angle = 90
      }
      if connection.isVideoRotationAngleSupported(angle) {
        connection.videoRotationAngle = angle
      }
    } else if connection.isVideoOrientationSupported {
      switch interfaceOrientation {
      case .portrait:
        connection.videoOrientation = .portrait
      case .landscapeLeft:
        connection.videoOrientation = .landscapeLeft
      case .landscapeRight:
        connection.videoOrientation = .landscapeRight
      case .portraitUpsideDown:
        connection.videoOrientation = .portraitUpsideDown
      default:
        connection.videoOrientation = .portrait
      }
    }
  }

  private func setupOverlay(message: String) {
    let label = UILabel()
    label.text = message
    label.textColor = .white
    label.font = UIFont.systemFont(ofSize: 15, weight: .semibold)
    label.textAlignment = .center
    label.numberOfLines = 2
    label.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(label)

    let reticle = UIView()
    reticle.layer.borderColor = UIColor.systemOrange.cgColor
    reticle.layer.borderWidth = 3
    reticle.layer.cornerRadius = 18
    reticle.backgroundColor = .clear
    reticle.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(reticle)

    let cancelBtn = UIButton(type: .system)
    cancelBtn.setTitle("Cancelar", for: .normal)
    cancelBtn.setTitleColor(.white, for: .normal)
    cancelBtn.titleLabel?.font = UIFont.systemFont(ofSize: 16, weight: .semibold)
    cancelBtn.backgroundColor = UIColor.black.withAlphaComponent(0.6)
    cancelBtn.layer.cornerRadius = 14
    cancelBtn.contentEdgeInsets = UIEdgeInsets(top: 10, left: 20, bottom: 10, right: 20)
    cancelBtn.translatesAutoresizingMaskIntoConstraints = false
    cancelBtn.addTarget(self, action: #selector(onCancelTap), for: .touchUpInside)
    view.addSubview(cancelBtn)

    NSLayoutConstraint.activate([
      reticle.centerXAnchor.constraint(equalTo: view.centerXAnchor),
      reticle.centerYAnchor.constraint(equalTo: view.centerYAnchor),
      reticle.widthAnchor.constraint(equalToConstant: 240),
      reticle.heightAnchor.constraint(equalToConstant: 240),
      label.bottomAnchor.constraint(equalTo: reticle.topAnchor, constant: -20),
      label.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
      label.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
      cancelBtn.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -24),
      cancelBtn.centerXAnchor.constraint(equalTo: view.centerXAnchor),
    ])
  }

  override func viewDidLayoutSubviews() {
    super.viewDidLayoutSubviews()
    updatePreviewOrientation()
  }

  override func viewWillTransition(
    to size: CGSize,
    with coordinator: UIViewControllerTransitionCoordinator
  ) {
    super.viewWillTransition(to: size, with: coordinator)
    coordinator.animate(alongsideTransition: { [weak self] _ in
      self?.updatePreviewOrientation()
    })
  }

  @objc private func onCancelTap() {
    finishWith(nil)
  }

  func metadataOutput(
    _ output: AVCaptureMetadataOutput,
    didOutput metadataObjects: [AVMetadataObject],
    from connection: AVCaptureConnection
  ) {
    guard !didComplete,
          let obj = metadataObjects.first as? AVMetadataMachineReadableCodeObject,
          let value = obj.stringValue,
          !value.isEmpty else { return }
    let generator = UINotificationFeedbackGenerator()
    generator.notificationOccurred(.success)
    finishWith(value)
  }

  private func finishWith(_ code: String?) {
    guard !didComplete else { return }
    didComplete = true
    session?.stopRunning()
    dismiss(animated: true) {
      self.onScanned(code)
    }
  }
}
