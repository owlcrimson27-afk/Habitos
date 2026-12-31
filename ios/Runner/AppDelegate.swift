import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    if let controller = window?.rootViewController as? FlutterViewController {
      let channel = FlutterMethodChannel(
        name: "com.auren.app/local_storage",
        binaryMessenger: controller.binaryMessenger
      )
      channel.setMethodCallHandler { call, result in
        switch call.method {
        case "read":
          do {
            let stateURL = try Self.localStateURL()
            if FileManager.default.fileExists(atPath: stateURL.path) {
              result(try String(contentsOf: stateURL, encoding: .utf8))
            } else {
              result(nil)
            }
          } catch {
            result(FlutterError(code: "storage_error", message: error.localizedDescription, details: nil))
          }
        case "write":
          guard let value = call.arguments as? String else {
            result(FlutterError(code: "invalid_state", message: "El estado local debe ser texto.", details: nil))
            return
          }
          do {
            try value.write(to: Self.localStateURL(), atomically: true, encoding: .utf8)
            result(nil)
          } catch {
            result(FlutterError(code: "storage_error", message: error.localizedDescription, details: nil))
          }
        case "clear":
          do {
            let stateURL = try Self.localStateURL()
            if FileManager.default.fileExists(atPath: stateURL.path) {
              try FileManager.default.removeItem(at: stateURL)
            }
            result(nil)
          } catch {
            result(FlutterError(code: "storage_error", message: error.localizedDescription, details: nil))
          }
        default:
          result(FlutterMethodNotImplemented)
        }
      }
    }

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  private static func localStateURL() throws -> URL {
    guard let supportDirectory = FileManager.default.urls(
      for: .applicationSupportDirectory,
      in: .userDomainMask
    ).first else {
      throw NSError(
        domain: "AurenLocalStorage",
        code: 1,
        userInfo: [NSLocalizedDescriptionKey: "No se encontró el almacenamiento local."]
      )
    }
    let appDirectory = supportDirectory.appendingPathComponent("AUREN", isDirectory: true)
    try FileManager.default.createDirectory(at: appDirectory, withIntermediateDirectories: true)
    return appDirectory.appendingPathComponent("state.json")
  }
}
