import ARKit
import Flutter
import SceneKit
import UIKit

/// One AR world-tracking session, rendered into an `ARSCNView` and driven
/// by method/event channels namespaced with this view's id (see
/// `ar_measure_controller.dart`).
///
/// Anchor markers and the connecting line/polygon are drawn as plain
/// `SCNNode`s directly in the scene (rather than as a Flutter-side 2D
/// overlay) so that `captureFrame` can use `ARSCNView.snapshot()`, which
/// already composites the camera feed with rendered scene content — see
/// the architecture note in `measurement_export.dart`. The live numeric
/// readout stays owned by Dart (`ArMeasureOverlay`).
class ArMeasureNativeView: NSObject, FlutterPlatformView {
    private let sceneView: ARSCNView
    private let methodChannel: FlutterMethodChannel
    private let eventChannel: FlutterEventChannel
    private var eventSink: FlutterEventSink?

    private var anchorNodes: [String: SCNNode] = [:]
    private var anchorOrder: [String] = []
    private var lineNode: SCNNode?

    private var polygonMode = false
    private var planeSnappingEnabled = true
    private var lastTrackingState = "notAvailable"
    private var frameCounter = 0

    init(
        frame: CGRect,
        viewId: Int64,
        messenger: FlutterBinaryMessenger,
        creationParams: [String: Any]?
    ) {
        sceneView = ARSCNView(frame: frame)
        methodChannel = FlutterMethodChannel(
            name: "plugins.ar_measure/view_\(viewId)",
            binaryMessenger: messenger
        )
        eventChannel = FlutterEventChannel(
            name: "plugins.ar_measure/events_\(viewId)",
            binaryMessenger: messenger
        )
        super.init()

        sceneView.delegate = self
        sceneView.session.delegate = self
        sceneView.automaticallyUpdatesLighting = true
        sceneView.scene = SCNScene()

        methodChannel.setMethodCallHandler { [weak self] call, result in
            self?.handle(call, result: result)
        }
        eventChannel.setStreamHandler(self)

        applyConfig(creationParams)
    }

    func view() -> UIView { sceneView }

    deinit {
        methodChannel.setMethodCallHandler(nil)
        eventChannel.setStreamHandler(nil)
        sceneView.session.pause()
    }

    // MARK: - Method channel

    private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "startSession":
            applyConfig(call.arguments as? [String: Any])
            startSession()
            result(nil)
        case "pauseSession":
            sceneView.session.pause()
            result(nil)
        case "resumeSession":
            // ARKit has no true "resume that preserves exact prior state";
            // re-running the configuration is the documented way to
            // continue after a pause.
            startSession()
            result(nil)
        case "placeAnchor":
            let args = call.arguments as? [String: Any]
            let point: CGPoint
            if let x = (args?["x"] as? NSNumber)?.doubleValue,
                let y = (args?["y"] as? NSNumber)?.doubleValue
            {
                point = CGPoint(x: x, y: y)
            } else {
                point = CGPoint(x: sceneView.bounds.midX, y: sceneView.bounds.midY)
            }
            result(placeAnchor(at: point))
        case "removeAnchor":
            if let id = (call.arguments as? [String: Any])?["id"] as? String {
                removeAnchor(id: id)
            }
            result(nil)
        case "reset":
            clearMeasurement()
            result(nil)
        case "setPlaneSnappingEnabled":
            planeSnappingEnabled = (call.arguments as? [String: Any])?["enabled"] as? Bool ?? true
            result(nil)
        case "captureFrame":
            captureFrame(result: result)
        default:
            result(FlutterMethodNotImplemented)
        }
    }

    private func applyConfig(_ params: [String: Any]?) {
        guard let params = params else { return }
        polygonMode = (params["mode"] as? String) == "polygon"
        planeSnappingEnabled = (params["planeSnappingEnabled"] as? Bool) ?? true
    }

    // MARK: - Session lifecycle

    private func startSession() {
        guard ARWorldTrackingConfiguration.isSupported else {
            sendError("ARWorldTrackingConfiguration is not supported on this device.")
            return
        }
        let config = ARWorldTrackingConfiguration()
        config.planeDetection = [.horizontal, .vertical]
        sceneView.session.run(config, options: [.resetTracking, .removeExistingAnchors])
        clearMeasurement()
    }

    private func clearMeasurement() {
        anchorNodes.values.forEach { $0.removeFromParentNode() }
        anchorNodes.removeAll()
        anchorOrder.removeAll()
        lineNode?.removeFromParentNode()
        lineNode = nil
    }

    // MARK: - Anchors

    private func placeAnchor(at point: CGPoint) -> [String: Any]? {
        guard let (position, hitType) = hitTest(at: point) else { return nil }

        let id = UUID().uuidString
        let node = makeMarkerNode()
        node.position = position
        sceneView.scene.rootNode.addChildNode(node)
        anchorNodes[id] = node
        anchorOrder.append(id)
        updateConnectingGeometry()

        return [
            "id": id,
            "x": Double(position.x),
            "y": Double(position.y),
            "z": Double(position.z),
            "hitType": hitType,
        ]
    }

    private func removeAnchor(id: String) {
        anchorNodes[id]?.removeFromParentNode()
        anchorNodes.removeValue(forKey: id)
        anchorOrder.removeAll { $0 == id }
        updateConnectingGeometry()
    }

    private func makeMarkerNode() -> SCNNode {
        let sphere = SCNSphere(radius: 0.006)
        sphere.firstMaterial?.diffuse.contents = UIColor.white
        sphere.firstMaterial?.lightingModel = .constant
        return SCNNode(geometry: sphere)
    }

    private func updateConnectingGeometry() {
        lineNode?.removeFromParentNode()
        lineNode = nil
        guard anchorOrder.count >= 2 else { return }

        let positions = anchorOrder.compactMap { anchorNodes[$0]?.position }
        var indices: [Int32] = []
        for i in 0..<(positions.count - 1) {
            indices.append(Int32(i))
            indices.append(Int32(i + 1))
        }
        if polygonMode && positions.count >= 3 {
            indices.append(Int32(positions.count - 1))
            indices.append(0)
        }

        let source = SCNGeometrySource(vertices: positions)
        let data = Data(bytes: indices, count: indices.count * MemoryLayout<Int32>.size)
        let element = SCNGeometryElement(
            data: data,
            primitiveType: .line,
            primitiveCount: indices.count / 2,
            bytesPerIndex: MemoryLayout<Int32>.size
        )
        let geometry = SCNGeometry(sources: [source], elements: [element])
        geometry.firstMaterial?.diffuse.contents = UIColor.systemGreen
        geometry.firstMaterial?.lightingModel = .constant

        let node = SCNNode(geometry: geometry)
        sceneView.scene.rootNode.addChildNode(node)
        lineNode = node
    }

    // MARK: - Hit testing

    /// Raycasts at [point] (view-local coordinates), preferring a result
    /// against already-detected plane geometry when [planeSnappingEnabled]
    /// is true, falling back to ARKit's feature-point-derived "estimated
    /// plane" otherwise.
    private func hitTest(at point: CGPoint) -> (SCNVector3, String)? {
        if planeSnappingEnabled,
            let query = sceneView.raycastQuery(
                from: point, allowing: .existingPlaneGeometry, alignment: .any),
            let match = sceneView.session.raycast(query).first
        {
            return (position(from: match.worldTransform), "plane")
        }
        if let query = sceneView.raycastQuery(from: point, allowing: .estimatedPlane, alignment: .any),
            let match = sceneView.session.raycast(query).first
        {
            let type = match.target == .existingPlaneGeometry ? "plane" : "featurePoint"
            return (position(from: match.worldTransform), type)
        }
        return nil
    }

    private func position(from transform: simd_float4x4) -> SCNVector3 {
        SCNVector3(transform.columns.3.x, transform.columns.3.y, transform.columns.3.z)
    }

    // MARK: - Export

    private func captureFrame(result: @escaping FlutterResult) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            let image = self.sceneView.snapshot()
            guard let data = image.pngData() else {
                result(FlutterError(code: "capture_failed", message: "Could not encode snapshot", details: nil))
                return
            }
            result(FlutterStandardTypedData(bytes: data))
        }
    }

    // MARK: - Events

    private func sendError(_ message: String) {
        DispatchQueue.main.async { [weak self] in
            self?.eventSink?(["type": "error", "message": message])
        }
    }
}

// MARK: - ARSCNViewDelegate (per-frame reticle updates)

extension ArMeasureNativeView: ARSCNViewDelegate {
    func renderer(_ renderer: SCNSceneRenderer, updateAtTime time: TimeInterval) {
        frameCounter += 1
        guard frameCounter % 3 == 0 else { return }

        let point = CGPoint(x: sceneView.bounds.midX, y: sceneView.bounds.midY)
        let hit = hitTest(at: point)
        let trackingState = lastTrackingState

        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            var payload: [String: Any] = ["type": "reticle", "trackingState": trackingState]
            if let (position, hitType) = hit {
                payload["x"] = Double(position.x)
                payload["y"] = Double(position.y)
                payload["z"] = Double(position.z)
                payload["hitType"] = hitType
            } else {
                payload["hitType"] = "none"
            }
            self.eventSink?(payload)
        }
    }
}

// MARK: - ARSessionDelegate (tracking state + errors)

extension ArMeasureNativeView: ARSessionDelegate {
    func session(_ session: ARSession, cameraDidChangeTrackingState camera: ARCamera) {
        let state: String
        switch camera.trackingState {
        case .normal:
            state = "normal"
        case .limited:
            state = "limited"
        case .notAvailable:
            state = "notAvailable"
        }
        lastTrackingState = state
        DispatchQueue.main.async { [weak self] in
            self?.eventSink?(["type": "trackingState", "state": state])
        }
    }

    func session(_ session: ARSession, didFailWithError error: Error) {
        sendError(error.localizedDescription)
    }
}

// MARK: - FlutterStreamHandler

extension ArMeasureNativeView: FlutterStreamHandler {
    func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        eventSink = events
        return nil
    }

    func onCancel(withArguments arguments: Any?) -> FlutterError? {
        eventSink = nil
        return nil
    }
}
