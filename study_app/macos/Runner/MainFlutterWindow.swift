import AuthenticationServices
import AVFoundation
import Cocoa
import FlutterMacOS
import PDFKit
import UniformTypeIdentifiers
import Vision

class MainFlutterWindow: NSWindow {
  private var nativeBridge: KandlyStudioMacBridge?

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)

    let channel = FlutterMethodChannel(
      name: "com.kandly.studio/native",
      binaryMessenger: flutterViewController.engine.binaryMessenger
    )
    let bridge = KandlyStudioMacBridge(window: self)
    self.nativeBridge = bridge
    channel.setMethodCallHandler { [weak bridge] call, result in
      bridge?.handle(call, result: result)
    }

    super.awakeFromNib()
  }
}

private final class KandlyStudioMacBridge: NSObject, ASWebAuthenticationPresentationContextProviding {
  private weak var window: NSWindow?
  private var audioPlayer: AVAudioPlayer?
  private var activeAuthSession: ASWebAuthenticationSession?

  init(window: NSWindow) {
    self.window = window
    super.init()
  }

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
      guard let player = audioPlayer else {
        result(false)
        return
      }
      result(player.play())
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
      let panel = NSOpenPanel()
      panel.canChooseFiles = true
      panel.canChooseDirectories = false
      panel.allowsMultipleSelection = false

      var normalizedExts: [String] = []
      for rawExt in extensions {
        let ext = rawExt.trimmingCharacters(in: CharacterSet(charactersIn: ". ")).lowercased()
        if !ext.isEmpty {
          normalizedExts.append(ext)
        }
      }

      if #available(macOS 11.0, *) {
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
        if hasCustomExtension {
          contentTypes.append(.zip)
          contentTypes.append(.data)
        }
        if !contentTypes.isEmpty {
          panel.allowedContentTypes = contentTypes
        }
      } else if !normalizedExts.isEmpty {
        panel.allowedFileTypes = normalizedExts
      }

      let completion: (NSApplication.ModalResponse) -> Void = { response in
        guard response == .OK, let url = panel.url else {
          result(nil)
          return
        }
        DispatchQueue.global(qos: .userInitiated).async {
          let coordinator = NSFileCoordinator(filePresenter: nil)
          var coordErr: NSError?
          var loadedData: Data?
          coordinator.coordinate(readingItemAt: url, options: [.forUploading], error: &coordErr) { coordinatedUrl in
            loadedData = try? Data(contentsOf: coordinatedUrl)
          }
          if loadedData == nil {
            loadedData = try? Data(contentsOf: url)
          }
          DispatchQueue.main.async {
            if let data = loadedData, !data.isEmpty {
              result([
                "name": url.lastPathComponent,
                "bytes": FlutterStandardTypedData(bytes: data),
              ])
            } else {
              result(nil)
            }
          }
        }
      }

      if let win = self.window {
        panel.beginSheetModal(for: win, completionHandler: completion)
      } else {
        panel.begin(completionHandler: completion)
      }
    }
  }

  private func saveExportFile(filename: String, data: Data, result: @escaping FlutterResult) {
    DispatchQueue.main.async {
      let panel = NSSavePanel()
      panel.nameFieldStringValue = filename
      let completion: (NSApplication.ModalResponse) -> Void = { response in
        guard response == .OK, let url = panel.url else {
          result(false)
          return
        }
        do {
          try data.write(to: url, options: .atomic)
          result(true)
        } catch {
          result(false)
        }
      }
      if let win = self.window {
        panel.beginSheetModal(for: win, completionHandler: completion)
      } else {
        panel.begin(completionHandler: completion)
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
      let size = NSSize(width: max(64.0, width), height: max(64.0, height))
      let img = page.thumbnail(of: size, for: .mediaBox)
      var pngData: Data?
      if let tiff = img.tiffRepresentation,
         let rep = NSBitmapImageRep(data: tiff) {
        pngData = rep.representation(using: .png, properties: [:])
      }
      DispatchQueue.main.async {
        if let png = pngData {
          result(FlutterStandardTypedData(bytes: png))
        } else {
          result(nil)
        }
      }
    }
  }

  private func pasteClipboardImage(result: @escaping FlutterResult) {
    DispatchQueue.main.async {
      let pb = NSPasteboard.general
      if let pngData = pb.data(forType: .png), !pngData.isEmpty {
        result([
          "name": "clipboard.png",
          "bytes": FlutterStandardTypedData(bytes: pngData),
        ])
        return
      }
      if let image = NSImage(pasteboard: pb),
         let tiffData = image.tiffRepresentation,
         let bitmap = NSBitmapImageRep(data: tiffData),
         let pngData = bitmap.representation(using: .png, properties: [:]) {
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
      guard let nsImg = NSImage(data: data),
            let cgImage = nsImg.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
        DispatchQueue.main.async { result(nil) }
        return
      }
      let request = VNRecognizeTextRequest()
      request.recognitionLevel = .accurate
      request.usesLanguageCorrection = true
      if #available(macOS 13.0, *) {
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
        DispatchQueue.main.async {
          result([
            "text": lines.joined(separator: "\n"),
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
    return window ?? NSApplication.shared.windows.first ?? ASPresentationAnchor()
  }
}
