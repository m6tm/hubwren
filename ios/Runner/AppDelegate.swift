import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    excludeDataFromBackup()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }

  /// Conversations et journal restent hors d'iCloud et des sauvegardes sur
  /// ordinateur, comme sur Android (docs/SECURITE.md).
  private func excludeDataFromBackup() {
    let folders: [FileManager.SearchPathDirectory] = [
      .applicationSupportDirectory, .documentDirectory,
    ]
    for folder in folders {
      do {
        var url = try FileManager.default.url(
          for: folder, in: .userDomainMask, appropriateFor: nil, create: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try url.setResourceValues(values)
      } catch {
        NSLog("Hubwren: backup exclusion failed")
      }
    }
  }
}
