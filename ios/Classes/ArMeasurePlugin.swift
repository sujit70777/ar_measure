import ARKit
import Flutter
import UIKit

/// Plugin entry point: registers the global capability-check method
/// channel and the ``ArMeasureViewFactory`` platform view.
public class ArMeasurePlugin: NSObject, FlutterPlugin {
    public static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(name: "ar_measure", binaryMessenger: registrar.messenger())
        let instance = ArMeasurePlugin()
        registrar.addMethodCallDelegate(instance, channel: channel)

        let factory = ArMeasureViewFactory(messenger: registrar.messenger())
        registrar.register(factory, withId: "plugins.ar_measure/ar_view")
    }

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "isSupported":
            result(ARWorldTrackingConfiguration.isSupported)
        case "getPlatformVersion":
            result("iOS " + UIDevice.current.systemVersion)
        default:
            result(FlutterMethodNotImplemented)
        }
    }
}
