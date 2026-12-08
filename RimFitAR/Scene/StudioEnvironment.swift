import CoreGraphics
import RealityKit

/// A photo-studio lighting environment drawn in code: a dark room with soft-box lights.
/// Metal finishes need something to reflect, and this avoids shipping an HDR image.
enum StudioEnvironment {
    /// An equirectangular image: the full 360° room unwrapped into a 2:1 rectangle.
    static func makeImage(width: Int = 1024) -> CGImage? {
        let height = width / 2
        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ) else { return nil }

        let w = CGFloat(width)
        let h = CGFloat(height)

        // Room: brighter ceiling, dark walls, slightly lit floor. CoreGraphics' origin is bottom-left.
        let colors = [
            CGColor(gray: 0.28, alpha: 1), // floor
            CGColor(gray: 0.12, alpha: 1), // horizon
            CGColor(gray: 0.65, alpha: 1), // ceiling
        ] as CFArray
        if let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: colors, locations: [0, 0.5, 1]) {
            context.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: h), options: [])
        }

        // Soft boxes: a big overhead strip, two tall side panels and a warm kicker.
        context.setFillColor(CGColor(gray: 1, alpha: 1))
        context.fill(CGRect(x: 0, y: h * 0.80, width: w, height: h * 0.12))
        context.fill(CGRect(x: w * 0.15, y: h * 0.38, width: w * 0.10, height: h * 0.40))
        context.fill(CGRect(x: w * 0.65, y: h * 0.40, width: w * 0.12, height: h * 0.36))
        context.fill(CGRect(x: w * 0.40, y: h * 0.45, width: w * 0.06, height: h * 0.30))
        context.setFillColor(CGColor(red: 1, green: 0.85, blue: 0.7, alpha: 1))
        context.fill(CGRect(x: w * 0.88, y: h * 0.50, width: w * 0.08, height: h * 0.20))

        return context.makeImage()
    }

    @MainActor
    static func makeResource() async -> EnvironmentResource? {
        guard let image = makeImage() else { return nil }
        return try? await EnvironmentResource(equirectangular: image)
    }
}
