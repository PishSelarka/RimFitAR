import simd

/// Works out where a rim goes and which way it faces when you tap a wheel in AR.
enum PlacementMath {
    /// Surfaces whose normal is steeper than this (|y|) count as floors or ceilings, not car sides.
    static let verticalThreshold: Float = 0.6

    /// The horizontal direction the rim face (+Z) should point.
    ///
    /// On a vertical surface such as a car's side it points out of the surface, toward the camera.
    /// On anything else, or with no surface, it faces the camera. The rim always stays upright.
    static func faceDirection(
        surfaceNormal: SIMD3<Float>?,
        position: SIMD3<Float>,
        cameraPosition: SIMD3<Float>
    ) -> SIMD3<Float> {
        let toCamera = flatten(cameraPosition - position)

        if let normal = surfaceNormal,
           simd_length(normal) > 0,
           abs(simd_normalize(normal).y) < verticalThreshold,
           let face = flatten(normal) {
            if let toCamera, simd_dot(face, toCamera) < 0 {
                return -face
            }
            return face
        }
        return toCamera ?? [0, 0, 1]
    }

    /// A world transform for the rim: upright, facing `faceDirection`, nudged `standoff` metres off the surface.
    static func wheelTransform(
        at position: SIMD3<Float>,
        surfaceNormal: SIMD3<Float>?,
        cameraPosition: SIMD3<Float>,
        standoff: Float = 0.04
    ) -> simd_float4x4 {
        let face = faceDirection(surfaceNormal: surfaceNormal, position: position, cameraPosition: cameraPosition)
        // Rotating +Z by `yaw` about +Y gives (sin yaw, 0, cos yaw).
        let yaw = atan2(face.x, face.z)
        var transform = simd_float4x4(simd_quatf(angle: yaw, axis: [0, 1, 0]))
        let placed = position + face * standoff
        transform.columns.3 = SIMD4<Float>(placed.x, placed.y, placed.z, 1)
        return transform
    }

    /// Drops the vertical part of `vector` and normalises it; nil when nothing is left.
    static func flatten(_ vector: SIMD3<Float>) -> SIMD3<Float>? {
        let flat = SIMD3<Float>(vector.x, 0, vector.z)
        let length = simd_length(flat)
        return length < 1e-4 ? nil : flat / length
    }
}
