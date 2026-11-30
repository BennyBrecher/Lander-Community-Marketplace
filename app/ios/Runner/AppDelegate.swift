import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  // The pipe between this Swift code and the Dart code. It is kept in a property so it stays alive for as
  // long as the app does.
  private var accessibilityChannel: FlutterMethodChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    registerAccessibilityChannel(messenger: engineBridge.applicationRegistrar.messenger())
  }

  // Flutter cannot read the iPhone's "Reduce Transparency" switch by itself, so the Dart side asks here.
  // The name "lcm/accessibility" must match lib/core/glass/glass_mode.dart exactly.
  private func registerAccessibilityChannel(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "lcm/accessibility", binaryMessenger: messenger)

    // Dart asks: is Reduce Transparency on right now?
    channel.setMethodCallHandler { call, result in
      if call.method == "isReduceTransparencyEnabled" {
        result(UIAccessibility.isReduceTransparencyEnabled)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }

    // iOS says the switch was flipped while the app is open: pass the new value on to Dart.
    NotificationCenter.default.addObserver(
      forName: UIAccessibility.reduceTransparencyStatusDidChangeNotification,
      object: nil,
      queue: .main
    ) { _ in
      channel.invokeMethod("reduceTransparencyChanged", arguments: UIAccessibility.isReduceTransparencyEnabled)
    }

    accessibilityChannel = channel
  }
}
