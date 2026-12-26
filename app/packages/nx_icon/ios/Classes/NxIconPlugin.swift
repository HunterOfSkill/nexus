import Flutter
import UIKit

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
    default:
      result(FlutterMethodNotImplemented)
    }
  }
}
