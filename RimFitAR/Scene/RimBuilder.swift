import RealityKit
import UIKit

/// Builds a complete wheel (tyre, rim, spokes, hub, brake) from a `RimSpec`, entirely in code.
/// The wheel lies in the XY plane with its face pointing toward +Z.
@MainActor
enum RimBuilder {
    static let wheelName = "wheel"
    static let mountName = "rimMount"

    /// A movable container for one wheel, with a collision shape so AR gestures can grab it.
    static func makeMount(for spec: RimSpec) -> ModelEntity {
        let mount = ModelEntity()
        mount.name = mountName
        mount.addChild(makeWheel(for: spec))
        mount.addChild(makeCaliper(for: spec))
        updateCollision(of: mount, for: spec)
        return mount
    }

    /// The brake caliper is attached to the car, not the wheel, so it stays still while the wheel spins.
    static func makeCaliper(for spec: RimSpec) -> Entity {
        let rimRadius = spec.rimRadius
        let paint = material(rgb: spec.caliper.rgb, metallic: 0.1, roughness: 0.35, clearcoat: true)
        let caliper = ModelEntity(
            mesh: .generateBox(width: rimRadius * 0.5, height: rimRadius * 0.26, depth: 0.07, cornerRadius: 0.02),
            materials: [paint]
        )
        // About 2 o'clock, hugging the outer edge of the brake disc.
        let angle: Float = -0.95
        caliper.position = direction(angle) * (rimRadius * 0.62) + [0, 0, spec.tireWidth * 0.28 - 0.08]
        caliper.orientation = simd_quatf(angle: angle, axis: [0, 0, 1])
        return caliper
    }

    /// Swaps the wheel inside a mount for one built from `spec`, keeping the mount's position, rotation and scale.
    static func rebuild(_ mount: ModelEntity, for spec: RimSpec) {
        let oldSpin = mount.findEntity(named: wheelName)?.orientation
        mount.children.removeAll()
        let wheel = makeWheel(for: spec)
        if let oldSpin { wheel.orientation = oldSpin }
        mount.addChild(wheel)
        mount.addChild(makeCaliper(for: spec))
        updateCollision(of: mount, for: spec)
    }

    static func updateCollision(of mount: ModelEntity, for spec: RimSpec) {
        let diameter = spec.outerRadius * 2
        mount.collision = CollisionComponent(shapes: [.generateBox(width: diameter, height: diameter, depth: spec.tireWidth)])
    }

    static func makeWheel(for spec: RimSpec) -> Entity {
        let wheel = Entity()
        wheel.name = wheelName

        let finish = material(rgb: spec.finish.rgb, metallic: spec.finish.metallic, roughness: spec.finish.roughness, clearcoat: true)
        let rubber = material(rgb: [0.06, 0.06, 0.065], metallic: 0, roughness: 0.85)
        let barrel = material(rgb: [0.03, 0.03, 0.035], metallic: 0.2, roughness: 0.7)
        let steel = material(rgb: [0.45, 0.45, 0.47], metallic: 1, roughness: 0.45)

        let rimRadius = spec.rimRadius
        let faceZ = spec.tireWidth * 0.28

        // Tyre
        if let mesh = tube(majorRadius: rimRadius + spec.tireSection / 2, radial: spec.tireSection / 2, axial: spec.tireWidth / 2) {
            wheel.addChild(ModelEntity(mesh: mesh, materials: [rubber]))
        }

        // Dark inner barrel, so you see depth between the spokes
        wheel.addChild(cylinder(radius: rimRadius * 0.98, height: 0.02, z: -spec.tireWidth * 0.3, material: barrel))

        // Brake disc, behind the spokes (the caliper is added by the mount)
        wheel.addChild(cylinder(radius: rimRadius * 0.72, height: 0.028, z: faceZ - 0.1, material: steel))

        // Rim lip
        if let mesh = tube(majorRadius: rimRadius, radial: 0.014, axial: 0.02, sides: 16) {
            let lip = ModelEntity(mesh: mesh, materials: [finish])
            lip.position.z = faceZ
            wheel.addChild(lip)
        }

        // Spokes
        let layout = spec.style.layout
        let inner = spec.hubRadius * 0.85
        let outer = rimRadius - 0.005
        let length = outer - inner
        let middle = (inner + outer) / 2
        let spokeMesh = MeshResource.generateBox(
            width: rimRadius * layout.widthRatio,
            height: length,
            depth: 0.026,
            cornerRadius: 0.006
        )
        for angle in layout.angles() {
            let spoke = ModelEntity(mesh: spokeMesh, materials: [finish])
            spoke.position = direction(angle) * middle + [0, 0, faceZ]
            // Twist about the spoke's own length, dish it inward, then turn it to its angle.
            spoke.orientation = simd_quatf(angle: angle, axis: [0, 0, 1])
                * simd_quatf(angle: -layout.concavity, axis: [1, 0, 0])
                * simd_quatf(angle: layout.twist, axis: [0, 1, 0])
            wheel.addChild(spoke)
        }

        // Hub, centre cap and lug nuts, pushed forward by the dish
        let hubZ = faceZ + sin(layout.concavity) * length / 2
        wheel.addChild(cylinder(radius: spec.hubRadius, height: 0.05, z: hubZ, material: finish))
        wheel.addChild(cylinder(radius: spec.hubRadius * 0.5, height: 0.012, z: hubZ + 0.028, material: barrel))
        for index in 0..<5 {
            let angle = Float(index) * 2 * .pi / 5
            let nut = cylinder(radius: 0.011, height: 0.02, z: hubZ + 0.03, material: steel)
            nut.position += direction(angle) * (spec.hubRadius * 0.7)
            wheel.addChild(nut)
        }

        return wheel
    }

    // MARK: - Helpers

    /// Unit vector in the wheel plane for an angle measured counter-clockwise from 12 o'clock.
    private static func direction(_ angle: Float) -> SIMD3<Float> {
        SIMD3<Float>(-sin(angle), cos(angle), 0)
    }

    /// A cylinder whose axis runs along Z (RealityKit's cylinders run along Y).
    private static func cylinder(radius: Float, height: Float, z: Float, material: some Material) -> ModelEntity {
        let entity = ModelEntity(mesh: .generateCylinder(height: height, radius: radius), materials: [material])
        entity.orientation = simd_quatf(angle: .pi / 2, axis: [1, 0, 0])
        entity.position.z = z
        return entity
    }

    private static func tube(majorRadius: Float, radial: Float, axial: Float, sides: Int = 24) -> MeshResource? {
        let data = TubeMesh.make(majorRadius: majorRadius, radialRadius: radial, axialRadius: axial, sides: sides)
        var descriptor = MeshDescriptor(name: "tube")
        descriptor.positions = MeshBuffers.Positions(data.positions)
        descriptor.normals = MeshBuffers.Normals(data.normals)
        descriptor.primitives = .triangles(data.indices)
        return try? MeshResource.generate(from: [descriptor])
    }

    private static func material(rgb: SIMD3<Float>, metallic: Float, roughness: Float, clearcoat: Bool = false) -> PhysicallyBasedMaterial {
        var material = PhysicallyBasedMaterial()
        material.baseColor = .init(tint: UIColor(red: CGFloat(rgb.x), green: CGFloat(rgb.y), blue: CGFloat(rgb.z), alpha: 1))
        material.metallic = .init(floatLiteral: metallic)
        material.roughness = .init(floatLiteral: roughness)
        if clearcoat {
            material.clearcoat = .init(floatLiteral: 1)
            material.clearcoatRoughness = .init(floatLiteral: 0.05)
        }
        return material
    }
}
