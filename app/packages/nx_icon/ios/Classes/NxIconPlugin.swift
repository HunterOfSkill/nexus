import Flutter
import UIKit
import Vision

/// Wechselt das App-Symbol (alternative Symbole „NexusN“ und „NexusName“ im Asset-Katalog)
public class NxIconPlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "nx_icon", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(NxIconPlugin(), channel: channel)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "get":
      result(UIApplication.shared.alternateIconName)
    case "set":
      let name = call.arguments as? String
      guard UIApplication.shared.supportsAlternateIcons else {
        result(false)
        return
      }
      DispatchQueue.main.async {
        UIApplication.shared.setAlternateIconName(name) { error in
          result(error == nil)
        }
      }
    case "ocr":
      // Texterkennung mit Apples Vision (auf dem Gerät, ohne Internet) – für Filament-Etiketten
      guard let path = call.arguments as? String, let img = UIImage(contentsOfFile: path), let cg = img.cgImage else {
        result("")
        return
      }
      DispatchQueue.global(qos: .userInitiated).async {
        let req = VNRecognizeTextRequest { r, _ in
          let lines = (r.results as? [VNRecognizedTextObservation] ?? []).compactMap { $0.topCandidates(1).first?.string }
          DispatchQueue.main.async { result(lines.joined(separator: "\n")) }
        }
        req.recognitionLevel = .accurate
        req.usesLanguageCorrection = false
        if #available(iOS 16.0, *) { req.recognitionLanguages = ["en-US", "de-DE"] }
        let h = VNImageRequestHandler(cgImage: cg, orientation: NxIconPlugin.orient(img.imageOrientation), options: [:])
        do { try h.perform([req]) } catch { DispatchQueue.main.async { result("") } }
      }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  static func orient(_ o: UIImage.Orientation) -> CGImagePropertyOrientation {
    switch o {
    case .up: return .up
    case .down: return .down
    case .left: return .left
    case .right: return .right
    case .upMirrored: return .upMirrored
    case .downMirrored: return .downMirrored
    case .leftMirrored: return .leftMirrored
    case .rightMirrored: return .rightMirrored
    @unknown default: return .up
    }
  }
}
