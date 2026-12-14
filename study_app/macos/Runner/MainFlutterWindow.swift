import AuthenticationServices
import AVFoundation
import Cocoa
import Darwin
import FlutterMacOS
import PDFKit
import UniformTypeIdentifiers
import UserNotifications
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
  private lazy var pencilSoundEngine = MacPencilPaperSoundEngine()
  private var activeBonjourDiscovery: MacKandlyBonjourDiscovery?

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
    case "writingSoundUpdate":
      let active = (args?["active"] as? NSNumber)?.boolValue ?? false
      let velocity = (args?["velocity"] as? NSNumber)?.doubleValue ?? 0.0
      let pressure = (args?["pressure"] as? NSNumber)?.doubleValue ?? 1.0
      pencilSoundEngine.update(active: active, velocity: velocity, pressure: pressure)
      result(true)
    case "writingSoundStop":
      pencilSoundEngine.stop()
      result(true)
    case "discoverLocalMacServers":
      let timeoutMs = (args?["timeoutMs"] as? NSNumber)?.intValue ?? 2400
      discoverLocalMacServers(timeoutMs: timeoutMs, result: result)
    case "scanMacQrCode":
      result(nil)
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
        DispatchQueue.main.async {
          result([
            "text": lines.joined(separator: "\n"),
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

  private func discoverLocalMacServers(timeoutMs: Int, result: @escaping FlutterResult) {
    DispatchQueue.main.async {
      let discovery = MacKandlyBonjourDiscovery()
      self.activeBonjourDiscovery = discovery
      discovery.discover(timeoutMs: timeoutMs) { [weak self] servers in
        self?.activeBonjourDiscovery = nil
        result(servers)
      }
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

  func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
    return window ?? NSApplication.shared.windows.first ?? ASPresentationAnchor()
  }
}

private final class MacPencilPaperSoundEngine {
  private var engine: AVAudioEngine?
  private var sourceNode: AVAudioSourceNode?
  private let lock = NSLock()
  private var targetGain: Float = 0.0
  private var currentGain: Float = 0.0
  private var lastUpdateTs: CFTimeInterval = 0
  private var decayTimer: Timer?
  private var rngState: UInt64 = 0x9E3779B97F4A7C15
  private var lpState: Float = 0.0
  private var hpPrevIn: Float = 0.0
  private var hpPrevOut: Float = 0.0
  private var grainPhase: Float = 0.0

  func update(active: Bool, velocity: Double, pressure: Double) {
    ensureStarted()
    let normVel = min(max(Float(velocity) / 2.2, 0.0), 1.0)
    let normPress = min(max(Float(pressure), 0.4), 1.6)
    let g = active ? min(0.14, (0.018 + 0.085 * powf(normVel, 0.72)) * (0.7 + 0.25 * normPress)) : 0.0

    lock.lock()
    targetGain = g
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
    let eng = AVAudioEngine()
    let format = eng.outputNode.outputFormat(forBus: 0)
    let sr = Float(max(22050.0, format.sampleRate))

    let node = AVAudioSourceNode { [weak self] _, _, frameCount, audioBufferList -> OSStatus in
      guard let self = self else { return noErr }
      let ablPointer = UnsafeMutableAudioBufferListPointer(audioBufferList)
      self.lock.lock()
      let tgt = (CFAbsoluteTimeGetCurrent() - self.lastUpdateTs > 0.18) ? 0.0 : self.targetGain
      self.lock.unlock()

      for frame in 0..<Int(frameCount) {
        self.currentGain += (tgt - self.currentGain) * 0.0045
        if self.currentGain < 0.0001 && tgt == 0.0 {
          for buf in ablPointer {
            let ptr = buf.mData?.assumingMemoryBound(to: Float.self)
            ptr?[frame] = 0.0
          }
          continue
        }
        self.rngState ^= self.rngState >> 12
        self.rngState ^= self.rngState << 25
        self.rngState ^= self.rngState >> 27
        let raw = Float(Int64(bitPattern: self.rngState) & 0xFFFF) / 32768.0 - 1.0

        let alphaLp: Float = min(0.45, 2.0 * Float.pi * 2600.0 / sr)
        self.lpState += alphaLp * (raw - self.lpState)
        let hp = 0.92 * (self.hpPrevOut + self.lpState - self.hpPrevIn)
        self.hpPrevIn = self.lpState
        self.hpPrevOut = hp

        self.grainPhase += 0.065
        if self.grainPhase > 6.28318 { self.grainPhase -= 6.28318 }
        let tooth = 0.72 + 0.28 * sinf(self.grainPhase)
        let sample = hp * self.currentGain * tooth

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
    } catch {}
  }
}

private final class MacKandlyBonjourDiscovery: NSObject, NetServiceBrowserDelegate, NetServiceDelegate {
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
