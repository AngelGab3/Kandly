import AuthenticationServices
import AVFoundation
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
        request.automaticallyDetectsLanguage = true
      }
      if !languages.isEmpty {
        request.recognitionLanguages = languages
      }
      let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
      do {
        try handler.perform([request])
        let observations = request.results ?? []
        var lines: [String] = []
        var confSum: Double = 0
        for obs in observations {
          if let best = obs.topCandidates(1).first {
            let trimmed = best.string.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty {
              lines.append(trimmed)
              confSum += Double(best.confidence)
            }
          }
        }
        let avgConf = lines.isEmpty ? 0.0 : (confSum / Double(lines.count))
        let joined = lines.joined(separator: "\n")
        DispatchQueue.main.async {
          result([
            "text": joined,
            "lines": lines,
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
