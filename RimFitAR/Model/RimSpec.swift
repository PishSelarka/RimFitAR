import Foundation

/// Spoke designs. Each one is just a different `SpokeLayout`, so adding a style is one `case`.
enum RimStyle: String, CaseIterable, Identifiable, Sendable {
    case fiveSpoke, splitSpoke, tenSpoke, turbine, mesh

    var id: String { rawValue }

    var title: String {
        switch self {
        case .fiveSpoke: "5-Spoke"
        case .splitSpoke: "Split"
        case .tenSpoke: "10-Spoke"
        case .turbine: "Turbine"
        case .mesh: "Mesh"
        }
    }

    var symbol: String {
        switch self {
        case .fiveSpoke: "star"
        case .splitSpoke: "staroflife"
        case .tenSpoke: "sun.max"
        case .turbine: "fan"
        case .mesh: "circle.hexagongrid"
        }
    }

    var layout: SpokeLayout {
        switch self {
        case .fiveSpoke: SpokeLayout(groups: 5, perGroup: 1, spread: 0, widthRatio: 0.17, twist: 0, concavity: 0.10)
        case .splitSpoke: SpokeLayout(groups: 5, perGroup: 2, spread: 0.16, widthRatio: 0.065, twist: 0, concavity: 0.14)
        case .tenSpoke: SpokeLayout(groups: 10, perGroup: 1, spread: 0, widthRatio: 0.075, twist: 0, concavity: 0.06)
        case .turbine: SpokeLayout(groups: 9, perGroup: 1, spread: 0, widthRatio: 0.14, twist: 0.75, concavity: 0.04)
        case .mesh: SpokeLayout(groups: 12, perGroup: 2, spread: 0.30, widthRatio: 0.04, twist: 0, concavity: 0.08)
        }
    }
}

/// Where the spokes go and what shape they are.
struct SpokeLayout: Equatable, Sendable {
    /// Number of spoke groups around the wheel.
    var groups: Int
    /// Spokes per group (2 makes a split-spoke design).
    var perGroup: Int
    /// Angle between spokes inside a group, in radians.
    var spread: Float
    /// Spoke width as a fraction of the rim radius.
    var widthRatio: Float
    /// Rotation of each spoke about its own length, in radians (turbine blades).
    var twist: Float
    /// How far the spokes dish inward toward the hub, in radians.
    var concavity: Float

    /// Spoke angles in radians, measured counter-clockwise from 12 o'clock.
    func angles() -> [Float] {
        guard groups > 0, perGroup > 0 else { return [] }
        var result: [Float] = []
        result.reserveCapacity(groups * perGroup)
        for group in 0..<groups {
            let base = Float(group) * 2 * .pi / Float(groups)
            for index in 0..<perGroup {
                let offset = (Float(index) - Float(perGroup - 1) / 2) * spread
                result.append(base + offset)
            }
        }
        return result
    }
}

enum RimFinish: String, CaseIterable, Identifiable, Sendable {
    case chrome, gunmetal, gloss, gold, bronze, white

    var id: String { rawValue }

    var title: String {
        switch self {
        case .chrome: "Chrome"
        case .gunmetal: "Gunmetal"
        case .gloss: "Gloss Black"
        case .gold: "Gold"
        case .bronze: "Bronze"
        case .white: "White"
        }
    }

    /// Linear base colour, 0...1 per channel.
    var rgb: SIMD3<Float> {
        switch self {
        case .chrome: [0.92, 0.92, 0.94]
        case .gunmetal: [0.42, 0.43, 0.46]
        case .gloss: [0.03, 0.03, 0.035]
        case .gold: [0.95, 0.74, 0.33]
        case .bronze: [0.55, 0.36, 0.18]
        case .white: [0.93, 0.93, 0.92]
        }
    }

    var metallic: Float {
        switch self {
        case .chrome, .gunmetal, .gold, .bronze: 1
        case .gloss: 0.3
        case .white: 0
        }
    }

    var roughness: Float {
        switch self {
        case .chrome: 0.05
        case .gunmetal: 0.32
        case .gloss: 0.15
        case .gold: 0.18
        case .bronze: 0.3
        case .white: 0.35
        }
    }
}

enum CaliperColor: String, CaseIterable, Identifiable, Sendable {
    case red, yellow, blue, graphite

    var id: String { rawValue }
    var title: String { rawValue.capitalized }

    var rgb: SIMD3<Float> {
        switch self {
        case .red: [0.80, 0.06, 0.06]
        case .yellow: [0.98, 0.78, 0.05]
        case .blue: [0.08, 0.32, 0.85]
        case .graphite: [0.12, 0.12, 0.13]
        }
    }
}

/// Everything needed to build one wheel. Sizes are in metres.
struct RimSpec: Equatable, Sendable {
    var style: RimStyle = .fiveSpoke
    var finish: RimFinish = .gunmetal
    var caliper: CaliperColor = .red
    var diameterInches: Int = 19

    static let sizes = 17...22

    var rimRadius: Float { Float(diameterInches) * 0.0254 / 2 }
    /// Sidewall height, rim edge to tread.
    var tireSection: Float { 0.10 }
    var tireWidth: Float { 0.235 }
    var outerRadius: Float { rimRadius + tireSection }
    var hubRadius: Float { rimRadius * 0.24 }
}
