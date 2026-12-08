import simd
import Testing
@testable import RimFitAR

@Suite("AR placement")
struct PlacementMathTests {
    let wheel = SIMD3<Float>(0, 0.35, 0)
    let camera = SIMD3<Float>(0, 1.4, 2)

    @Test func facesOutOfACarSide() {
        let face = PlacementMath.faceDirection(surfaceNormal: [0, 0, 1], position: wheel, cameraPosition: camera)
        #expect(simd_distance(face, [0, 0, 1]) < 1e-5)
    }

    @Test func flipsANormalThatPointsAwayFromTheCamera() {
        let face = PlacementMath.faceDirection(surfaceNormal: [0, 0, -1], position: wheel, cameraPosition: camera)
        #expect(simd_distance(face, [0, 0, 1]) < 1e-5)
    }

    @Test func facesTheCameraWhenTheTapHitsTheGround() {
        let camera = SIMD3<Float>(2, 1.4, 0)
        let face = PlacementMath.faceDirection(surfaceNormal: [0, 1, 0], position: wheel, cameraPosition: camera)
        #expect(simd_distance(face, [1, 0, 0]) < 1e-5)
    }

    @Test func staysUprightOnASlightlyTiltedPanel() {
        let face = PlacementMath.faceDirection(surfaceNormal: simd_normalize([0, 0.3, 1]), position: wheel, cameraPosition: camera)
        #expect(face.y == 0)
        #expect(abs(simd_length(face) - 1) < 1e-5)
    }

    @Test func transformTurnsTheRimFaceAndAddsStandoff() {
        let transform = PlacementMath.wheelTransform(at: wheel, surfaceNormal: [1, 0, 0], cameraPosition: [3, 1, 0], standoff: 0.05)
        let rimFace = simd_make_float3(transform * SIMD4<Float>(0, 0, 1, 0))
        let rimUp = simd_make_float3(transform * SIMD4<Float>(0, 1, 0, 0))
        #expect(simd_distance(rimFace, [1, 0, 0]) < 1e-5)
        #expect(simd_distance(rimUp, [0, 1, 0]) < 1e-5)
        #expect(simd_distance(simd_make_float3(transform.columns.3), [0.05, 0.35, 0]) < 1e-5)
    }

    @Test func fallsBackToForwardWhenCameraIsDirectlyAbove() {
        let face = PlacementMath.faceDirection(surfaceNormal: nil, position: .zero, cameraPosition: [0, 2, 0])
        #expect(face == [0, 0, 1])
    }
}
