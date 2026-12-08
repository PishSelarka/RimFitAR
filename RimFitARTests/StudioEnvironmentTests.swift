import RealityKit
import Testing
@testable import RimFitAR

@Suite("Studio lighting")
struct StudioEnvironmentTests {
    @Test func drawsATwoToOneImage() throws {
        let image = try #require(StudioEnvironment.makeImage(width: 256))
        #expect(image.width == 256)
        #expect(image.height == 128)
    }

    @Test @MainActor func makesAnEnvironmentResource() async throws {
        let image = try #require(StudioEnvironment.makeImage())
        _ = try await EnvironmentResource(equirectangular: image)
    }
}
