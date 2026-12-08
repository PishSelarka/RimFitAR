import simd

/// Raw triangle mesh data, independent of RealityKit so it can be unit tested.
struct MeshData: Sendable {
    var positions: [SIMD3<Float>]
    var normals: [SIMD3<Float>]
    var indices: [UInt32]
}

/// Builds a ring around the Z axis whose cross-section is an ellipse.
/// With a tall, wide section it's a tyre; with a thin one it's a rim lip.
enum TubeMesh {
    /// - Parameters:
    ///   - majorRadius: distance from the Z axis to the centre of the cross-section.
    ///   - radialRadius: half-height of the cross-section, in the wheel plane.
    ///   - axialRadius: half-width of the cross-section, along Z.
    ///   - segments: steps around the ring.
    ///   - sides: steps around the cross-section.
    static func make(
        majorRadius: Float,
        radialRadius: Float,
        axialRadius: Float,
        segments: Int = 72,
        sides: Int = 24
    ) -> MeshData {
        precondition(segments >= 3 && sides >= 3, "A tube needs at least 3 segments and 3 sides")

        var positions: [SIMD3<Float>] = []
        var normals: [SIMD3<Float>] = []
        positions.reserveCapacity(segments * sides)
        normals.reserveCapacity(segments * sides)

        for i in 0..<segments {
            let theta = Float(i) / Float(segments) * 2 * .pi
            let outward = SIMD3<Float>(cos(theta), sin(theta), 0)
            for j in 0..<sides {
                let phi = Float(j) / Float(sides) * 2 * .pi
                positions.append(outward * (majorRadius + radialRadius * cos(phi)) + [0, 0, axialRadius * sin(phi)])
                // Normal of an ellipse (a cos φ, b sin φ) is proportional to (cos φ / a, sin φ / b).
                let n = outward * (cos(phi) / radialRadius) + [0, 0, sin(phi) / axialRadius]
                normals.append(simd_normalize(n))
            }
        }

        var indices: [UInt32] = []
        indices.reserveCapacity(segments * sides * 6)
        for i in 0..<segments {
            let nextI = (i + 1) % segments
            for j in 0..<sides {
                let nextJ = (j + 1) % sides
                let a = UInt32(i * sides + j)
                let b = UInt32(nextI * sides + j)
                let c = UInt32(nextI * sides + nextJ)
                let d = UInt32(i * sides + nextJ)
                // Counter-clockwise when seen from outside, so faces point outward.
                indices += [a, b, c, a, c, d]
            }
        }

        return MeshData(positions: positions, normals: normals, indices: indices)
    }
}
