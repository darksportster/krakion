import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}

/// Compatibility shim for third-party ad SDKs referencing Apple's removed iAd.framework `ADClient`.
@objc(ADClient)
final class ADClient: NSObject {
  @objc static func sharedClient() -> ADClient? { nil }
  @objc func requestAttributionDetailsWithBlock(
    _ completionHandler: (([AnyHashable: Any]?, Error?) -> Void)?
  ) {
    completionHandler?(nil, nil)
  }
}
