import SwiftUI

struct CustomizerPanel: View {
    enum Section: String, CaseIterable, Identifiable {
        case style = "Style", finish = "Finish", size = "Size", brakes = "Brakes"
        var id: String { rawValue }
    }

    @Binding var spec: RimSpec
    let mode: RimSceneController.Mode
    let placedCount: Int
    let isCapturing: Bool
    let onUndo: () -> Void
    let onClear: () -> Void
    let onSnapshot: () -> Void

    @State private var section: Section = .style

    var body: some View {
        VStack(spacing: 14) {
            Picker("Customize", selection: $section) {
                ForEach(Section.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)

            Group {
                switch section {
                case .style: styleRow
                case .finish: swatchRow(RimFinish.allCases, selection: $spec.finish)
                case .size: sizeRow
                case .brakes: swatchRow(CaliperColor.allCases, selection: $spec.caliper)
                }
            }
            .frame(height: 76)
            .animation(.snappy, value: section)

            actionRow
        }
        .padding(16)
        .background(.ultraThinMaterial, in: .rect(cornerRadius: 28))
        .padding(.horizontal, 12)
    }

    private var styleRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(RimStyle.allCases) { style in
                    let selected = spec.style == style
                    Button {
                        spec.style = style
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: style.symbol)
                                .font(.title3)
                            Text(style.title)
                                .font(.caption.weight(.semibold))
                        }
                        .frame(width: 76, height: 68)
                        .background(selected ? Color.accentColor : Color.white.opacity(0.08), in: .rect(cornerRadius: 16))
                        .foregroundStyle(selected ? .white : .primary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
        }
    }

    private func swatchRow<Option: Swatch>(_ options: [Option], selection: Binding<Option>) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 14) {
                ForEach(options) { option in
                    let selected = selection.wrappedValue == option
                    Button {
                        selection.wrappedValue = option
                    } label: {
                        VStack(spacing: 6) {
                            Circle()
                                .fill(option.swatchColor.gradient)
                                .frame(width: 40, height: 40)
                                .overlay(Circle().strokeBorder(.white.opacity(selected ? 1 : 0.2), lineWidth: selected ? 3 : 1))
                                .padding(3)
                                .overlay(Circle().strokeBorder(selected ? Color.accentColor : .clear, lineWidth: 2))
                            Text(option.title)
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(selected ? .primary : .secondary)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(option.title)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            .padding(.horizontal, 2)
        }
    }

    private var sizeRow: some View {
        VStack(spacing: 8) {
            HStack {
                ForEach(Array(RimSpec.sizes), id: \.self) { size in
                    let selected = spec.diameterInches == size
                    Button("\(size)\"") { spec.diameterInches = size }
                        .font(.headline.monospacedDigit())
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(selected ? Color.accentColor : Color.white.opacity(0.08), in: .rect(cornerRadius: 12))
                        .foregroundStyle(selected ? .white : .primary)
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(size) inch")
                        .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            Text("Overall wheel diameter \(Int((spec.outerRadius * 2 * 100).rounded())) cm")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var actionRow: some View {
        HStack(spacing: 12) {
            if mode == .ar {
                Button("Undo", systemImage: "arrow.uturn.backward", action: onUndo)
                    .disabled(placedCount == 0)
                Button("Clear", systemImage: "trash", action: onClear)
                    .disabled(placedCount == 0)
            }
            Button(action: onSnapshot) {
                Label(isCapturing ? "Capturing…" : "Snapshot", systemImage: "camera.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .disabled(isCapturing)
        }
        .buttonStyle(.bordered)
        .controlSize(.large)
    }
}

/// Anything shown as a colour swatch: rim finishes and caliper colours.
protocol Swatch: Identifiable, Hashable {
    var title: String { get }
    var swatchColor: Color { get }
}

extension RimFinish: Swatch {
    var swatchColor: Color { Color(rgb: rgb) }
}

extension CaliperColor: Swatch {
    var swatchColor: Color { Color(rgb: rgb) }
}

extension Color {
    init(rgb: SIMD3<Float>) {
        self.init(red: Double(rgb.x), green: Double(rgb.y), blue: Double(rgb.z))
    }
}
