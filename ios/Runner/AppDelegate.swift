import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    // Total RAM, used to choose between the 2048 and 4096 page atlas.
    if let registrar = self.registrar(forPlugin: "MushafDevice") {
      let channel = FlutterMethodChannel(
        name: "nigerian_mushaf/device", binaryMessenger: registrar.messenger())
      channel.setMethodCallHandler { call, result in
        if call.method == "memory" {
          result([
            "totalBytes": NSNumber(value: ProcessInfo.processInfo.physicalMemory),
            "lowRam": false,
          ])
        } else {
          result(FlutterMethodNotImplemented)
        }
      }
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
