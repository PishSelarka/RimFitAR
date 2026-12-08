import ARKit
import Combine
import Observation
import RealityKit
import UIKit

/// Owns the RealityKit view and everything in it: AR placement, the 3D studio, spinning and snapshots.
@MainActor
@Observable
final class RimSceneController: NSObject {
    enum Mode: String, CaseIterable, Identifiable {
        case ar = "AR"
        case studio = "Studio"
        var id: String { rawValue }
    }

    /// False in the Simulator and on devices without world tracking; the app then offers Studio only.
    static var isARSupported: Bool { ARWorldTrackingConfiguration.isSupported }

    private(set) var mode: Mode = .studio
    private(set) var placedCount = 0
    private(set) var placementMessage: String?
    var isSpinning = true

    @ObservationIgnored let arView: ARView
    @ObservationIgnored private var spec: RimSpec
    @ObservationIgnored private var mounts: [ModelEntity] = []
    @ObservationIgnored private var anchors: [AnchorEntity] = []
    @ObservationIgnored private var updateSubscription: (any Cancellable)?
    @ObservationIgnored private var coachingOverlay: ARCoachingOverlayView?
    @ObservationIgnored private var panRecognizer: UIPanGestureRecognizer?
    @ObservationIgnored private var studioLighting: EnvironmentResource?
    @ObservationIgnored private var studioYaw: Float = -0.55
    @ObservationIgnored private var studioPitch: Float = 0.05

    init(spec: RimSpec = RimSpec()) {
        self.spec = spec
        arView = ARView(frame: .zero, cameraMode: .nonAR, automaticallyConfigureSession: false)
        super.init()
        configureView()
        showStudio()
    }

    // MARK: - Public API

    func setMode(_ newMode: Mode) {
        guard newMode != mode else { return }
        removeAllRims()
        if newMode == .ar, Self.isARSupported {
            startAR()
        } else {
            showStudio()
        }
    }

    func apply(_ newSpec: RimSpec) {
        guard newSpec != spec else { return }
        spec = newSpec
        mounts.forEach { RimBuilder.rebuild($0, for: newSpec) }
    }

    /// Removes the most recently placed AR rim.
    func undoLastRim() {
        guard mode == .ar, let anchor = anchors.popLast() else { return }
        mounts.removeLast()
        arView.scene.removeAnchor(anchor)
        placedCount = mounts.count
    }

    /// Removes every AR rim.
    func clearRims() {
        guard mode == .ar else { return }
        removeAllRims()
    }

    func snapshot() async -> UIImage? {
        await withCheckedContinuation { continuation in
            arView.snapshot(saveToHDR: false) { image in
                continuation.resume(returning: image)
            }
        }
    }

    // MARK: - Setup

    private func configureView() {
        arView.renderOptions.insert(.disableMotionBlur)

        let tap = UITapGestureRecognizer(target: self, action: #selector(handleTap(_:)))
        arView.addGestureRecognizer(tap)

        let pan = UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
        arView.addGestureRecognizer(pan)
        panRecognizer = pan

        updateSubscription = arView.scene.subscribe(to: SceneEvents.Update.self) { [weak self] event in
            let delta = Float(event.deltaTime)
            MainActor.assumeIsolated {
                self?.spinWheels(by: delta)
            }
        }
    }

    private func showStudio() {
        mode = .studio
        coachingOverlay?.removeFromSuperview()
        coachingOverlay = nil
        arView.session.pause()
        arView.cameraMode = .nonAR
        arView.environment.background = .color(UIColor(red: 0.06, green: 0.06, blue: 0.08, alpha: 1))
        panRecognizer?.isEnabled = true

        let anchor = AnchorEntity(world: .zero)

        // Aim a little below the wheel so it sits between the header and the customizer panel.
        let camera = PerspectiveCamera()
        camera.camera.fieldOfViewInDegrees = 38
        camera.look(at: [0, -0.16, 0], from: [0, -0.06, 2.5], relativeTo: nil)
        anchor.addChild(camera)

        let key = DirectionalLight()
        key.light.intensity = 5_000
        key.look(at: .zero, from: [1.2, 1.5, 2], relativeTo: nil)
        anchor.addChild(key)

        let rimLight = DirectionalLight()
        rimLight.light.intensity = 2_500
        rimLight.look(at: .zero, from: [-1.6, 0.6, -1], relativeTo: nil)
        anchor.addChild(rimLight)

        let fill = PointLight()
        fill.light.intensity = 30_000
        fill.light.attenuationRadius = 8
        fill.position = [-1, 0.3, 1.6]
        anchor.addChild(fill)

        let mount = RimBuilder.makeMount(for: spec)
        anchor.addChild(mount)
        mounts = [mount]
        anchors = [anchor]
        applyStudioOrientation()
        arView.scene.addAnchor(anchor)

        arView.environment.lighting.intensityExponent = 1.6
        if let studioLighting {
            arView.environment.lighting.resource = studioLighting
        } else {
            Task { [weak self] in
                guard let resource = await StudioEnvironment.makeResource(), let self else { return }
                self.studioLighting = resource
                if self.mode == .studio { self.arView.environment.lighting.resource = resource }
            }
        }
    }

    private func startAR() {
        mode = .ar
        panRecognizer?.isEnabled = false
        arView.cameraMode = .ar
        arView.environment.background = .cameraFeed()
        // In AR, lighting comes from the real world (environment texturing below).
        arView.environment.lighting.resource = nil
        arView.environment.lighting.intensityExponent = 0

        let configuration = ARWorldTrackingConfiguration()
        configuration.planeDetection = [.vertical, .horizontal]
        // Real reflections of the car's surroundings on chrome and gloss finishes.
        configuration.environmentTexturing = .automatic
        // LiDAR iPhones get a mesh of the car body, so taps land on the actual wheel.
        if ARWorldTrackingConfiguration.supportsSceneReconstruction(.mesh) {
            configuration.sceneReconstruction = .mesh
        }
        arView.session.run(configuration, options: [.resetTracking, .removeExistingAnchors])

        let overlay = ARCoachingOverlayView()
        overlay.session = arView.session
        overlay.goal = .anyPlane
        overlay.activatesAutomatically = true
        overlay.frame = arView.bounds
        overlay.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        arView.addSubview(overlay)
        coachingOverlay = overlay
    }

    private func removeAllRims() {
        anchors.forEach { arView.scene.removeAnchor($0) }
        anchors = []
        mounts = []
        placedCount = 0
        placementMessage = nil
    }

    // MARK: - Interaction

    @objc private func handleTap(_ recognizer: UITapGestureRecognizer) {
        guard mode == .ar else { return }
        let point = recognizer.location(in: arView)
        // Tapping a rim you already placed shouldn't add another one on top.
        if arView.entity(at: point) != nil { return }

        guard let transform = placementTransform(at: point) else {
            placementMessage = "Couldn't find the car. Move a little closer to the wheel."
            return
        }

        let anchor = AnchorEntity(world: transform)
        let mount = RimBuilder.makeMount(for: spec)
        anchor.addChild(mount)
        arView.scene.addAnchor(anchor)
        arView.installGestures([.translation, .rotation, .scale], for: mount)

        anchors.append(anchor)
        mounts.append(mount)
        placedCount = mounts.count
        placementMessage = nil
    }

    @objc private func handlePan(_ recognizer: UIPanGestureRecognizer) {
        guard mode == .studio else { return }
        let translation = recognizer.translation(in: arView)
        recognizer.setTranslation(.zero, in: arView)
        studioYaw += Float(translation.x) * 0.01
        studioPitch = min(max(studioPitch + Float(translation.y) * 0.01, -0.6), 0.6)
        applyStudioOrientation()
    }

    private func applyStudioOrientation() {
        mounts.first?.orientation = simd_quatf(angle: studioYaw, axis: [0, 1, 0]) * simd_quatf(angle: studioPitch, axis: [1, 0, 0])
    }

    private func placementTransform(at point: CGPoint) -> simd_float4x4? {
        let cameraPosition = arView.cameraTransform.translation
        if let hit = arView.raycast(from: point, allowing: .estimatedPlane, alignment: .any).first {
            let transform = hit.worldTransform
            let position = SIMD3<Float>(transform.columns.3.x, transform.columns.3.y, transform.columns.3.z)
            // ARKit puts a surface's normal on the hit's Y axis.
            let normal = SIMD3<Float>(transform.columns.1.x, transform.columns.1.y, transform.columns.1.z)
            return PlacementMath.wheelTransform(at: position, surfaceNormal: normal, cameraPosition: cameraPosition)
        }
        // No surface yet: drop the rim about a metre away so the user can drag it onto the wheel.
        guard let ray = arView.ray(through: point) else { return nil }
        return PlacementMath.wheelTransform(at: ray.origin + ray.direction * 1.2, surfaceNormal: nil, cameraPosition: cameraPosition)
    }

    private func spinWheels(by delta: Float) {
        guard isSpinning else { return }
        let step = simd_quatf(angle: -delta * 1.6, axis: [0, 0, 1])
        for mount in mounts {
            guard let wheel = mount.findEntity(named: RimBuilder.wheelName) else { continue }
            wheel.orientation = wheel.orientation * step
        }
    }
}
