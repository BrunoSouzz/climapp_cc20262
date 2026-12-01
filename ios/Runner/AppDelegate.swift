import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let deviceChannelName = "br.dev.yago.climapp/device"

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let channel = FlutterMethodChannel(
      name: deviceChannelName,
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )

    channel.setMethodCallHandler { [weak self] (call, result) in
      guard call.method == "getDeviceCountry" else {
        result(FlutterMethodNotImplemented)
        return
      }

      if let country = self?.getDeviceCountry() {
        result(country)
      } else {
        result(
          FlutterError(
            code: "COUNTRY_UNAVAILABLE",
            message: "Não foi possível identificar o país do dispositivo.",
            details: nil
          )
        )
      }
    }
  }

  private func getDeviceCountry() -> String? {
    if #available(iOS 16, *) {
      if let regionCode = Locale.current.region?.identifier, !regionCode.isEmpty {
        return regionCode.uppercased()
      }
    }
    if let regionCode = (Locale.current as NSLocale).object(forKey: .countryCode) as? String,
       !regionCode.isEmpty {
      return regionCode.uppercased()
    }
    return nil
  }
}
