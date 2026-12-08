import simd
import Testing
@testable import RimFitAR

@Suite("Tube mesh")
struct TubeMeshTests {
    let mesh = TubeMesh.make(majorRadius: 0.3, radialRadius: 0.05, axialRadius: 0.1, segments: 32, sides: 12)

    @Test func hasOneVertexPerGridPointAndTwoTrianglesPerQuad() {
        #expect(mesh.positions.count == 32 * 12)
        #expect(mesh.normals.count == mesh.positions.count)
        #expect(mesh.indices.count == 32 * 12 * 6)
        #expect(mesh.indices.allSatisfy { Int($0) < mesh.positions.count })
    }

    @Test func normalsAreUnitLength() {
        #expect(mesh.normals.allSatisfy { abs(simd_length($0) - 1) < 1e-4 })
    }

    @Test func fitsInsideTheExpectedRing() {
        let radial = mesh.positions.map { simd_length(SIMD2($0.x, $0.y)) }
        #expect(abs(radial.max()! - 0.35) < 1e-4)
        #expect(abs(radial.min()! - 0.25) < 1e-4)
        #expect(abs(mesh.positions.map(\.z).max()! - 0.1) < 0.01)
    }

    @Test func trianglesFaceOutward() {
        // The first triangle sits on the outer equator at angle 0, so its normal should point along +X.
        let a = mesh.positions[Int(mesh.indices[0])]
        let b = mesh.positions[Int(mesh.indices[1])]
        let c = mesh.positions[Int(mesh.indices[2])]
        let faceNormal = simd_normalize(simd_cross(b - a, c - a))
        #expect(faceNormal.x > 0.9)
    }
}

@Suite("Spoke layout")
struct SpokeLayoutTests {
    @Test(arguments: RimStyle.allCases)
    func spokeCountMatchesTheStyle(style: RimStyle) {
        let layout = style.layout
        #expect(layout.angles().count == layout.groups * layout.perGroup)
    }

    @Test func singleSpokesAreEvenlySpacedFromTwelveOClock() {
        let angles = RimStyle.fiveSpoke.layout.angles()
        #expect(angles.first == 0)
        for (index, angle) in angles.enumerated() {
            #expect(abs(angle - Float(index) * 2 * .pi / 5) < 1e-5)
        }
    }

    @Test func splitSpokesSitEitherSideOfTheGroupCentre() {
        let layout = RimStyle.splitSpoke.layout
        let angles = layout.angles()
        #expect(abs(angles[0] + layout.spread / 2) < 1e-5)
        #expect(abs(angles[1] - layout.spread / 2) < 1e-5)
    }

    @Test func emptyLayoutHasNoSpokes() {
        let layout = SpokeLayout(groups: 0, perGroup: 1, spread: 0, widthRatio: 0.1, twist: 0, concavity: 0)
        #expect(layout.angles().isEmpty)
    }
}

@Suite("Rim spec")
struct RimSpecTests {
    @Test func convertsInchesToMetres() {
        let spec = RimSpec(diameterInches: 20)
        #expect(abs(spec.rimRadius - 0.254) < 1e-5)
        #expect(abs(spec.outerRadius - 0.354) < 1e-5)
    }

    @Test(arguments: RimFinish.allCases)
    func finishValuesAreValidMaterialInputs(finish: RimFinish) {
        let channels = [finish.rgb.x, finish.rgb.y, finish.rgb.z, finish.metallic, finish.roughness]
        #expect(channels.allSatisfy { (0...1).contains($0) })
    }
}
