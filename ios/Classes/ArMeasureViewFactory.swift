import Flutter
import UIKit

/// Creates one ``ArMeasureNativeView`` (and its own ARKit `ARSession`) per
/// `ArMeasureView` widget instance on the Dart side.
class ArMeasureViewFactory: NSObject, FlutterPlatformViewFactory {
    private let messenger: FlutterBinaryMessenger

    init(messenger: FlutterBinaryMessenger) {
        self.messenger = messenger
        super.init()
    }

    func create(
        withFrame frame: CGRect,
        viewIdentifier viewId: Int64,
        arguments args: Any?
    ) -> FlutterPlatformView {
        let creationParams = args as? [String: Any]
        return ArMeasureNativeView(
            frame: frame,
            viewId: viewId,
            messenger: messenger,
            creationParams: creationParams
        )
    }

    public func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
        return FlutterStandardMessageCodec.sharedInstance()
    }
}
