import RealityKit
import SwiftUI

struct ContentView: View {
    @State private var controller = RimSceneController()
    @State private var spec = RimSpec()
    @State private var snapshot: SnapshotItem?
    @State private var isCapturing = false

    var body: some View {
        RimSceneView(controller: controller)
            .ignoresSafeArea()
            .overlay(alignment: .top) { header }
            .safeAreaInset(edge: .bottom) {
                CustomizerPanel(
                    spec: $spec,
                    mode: controller.mode,
                    placedCount: controller.placedCount,
                    isCapturing: isCapturing,
                    onUndo: controller.undoLastRim,
                    onClear: controller.clearRims,
                    onSnapshot: takeSnapshot
                )
            }
            .onChange(of: spec) { _, newSpec in controller.apply(newSpec) }
            .sensoryFeedback(.impact(weight: .medium), trigger: controller.placedCount)
            .sensoryFeedback(.selection, trigger: spec)
            .sheet(item: $snapshot) { item in
                SnapshotSheet(item: item, spec: spec)
            }
    }

    private var header: some View {
        VStack(spacing: 12) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("RimFit")
                        .font(.title2.weight(.heavy))
                    Text("\(spec.diameterInches)\" \(spec.style.title) · \(spec.finish.title)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .contentTransition(.numericText())
                }
                Spacer()
                Button {
                    controller.isSpinning.toggle()
                } label: {
                    Image(systemName: controller.isSpinning ? "pause.fill" : "arrow.trianglehead.2.clockwise.rotate.90")
                        .font(.headline)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .background(.ultraThinMaterial, in: .circle)
                .accessibilityLabel(controller.isSpinning ? "Stop spinning" : "Spin wheels")
            }

            if RimSceneController.isARSupported {
                Picker("Mode", selection: Binding(get: { controller.mode }, set: { controller.setMode($0) })) {
                    ForEach(RimSceneController.Mode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
            }

            Label(hint, systemImage: hintSymbol)
                .font(.footnote.weight(.medium))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(.ultraThinMaterial, in: .capsule)
                .animation(.default, value: hint)
        }
        .padding(.horizontal)
        .padding(.top, 8)
    }

    private var hint: String {
        if let message = controller.placementMessage { return message }
        switch controller.mode {
        case .studio:
            return RimSceneController.isARSupported
                ? "Drag to turn the wheel"
                : "AR needs a real iPhone. Drag to turn the wheel."
        case .ar:
            return controller.placedCount == 0
                ? "Point at a car and tap the centre of a wheel"
                : "Drag to move · pinch to resize · twist to rotate"
        }
    }

    private var hintSymbol: String {
        switch controller.mode {
        case .studio: "hand.draw"
        case .ar: controller.placedCount == 0 ? "hand.tap" : "arrow.up.and.down.and.arrow.left.and.right"
        }
    }

    private func takeSnapshot() {
        guard !isCapturing else { return }
        isCapturing = true
        Task {
            if let image = await controller.snapshot() {
                snapshot = SnapshotItem(image: image)
            }
            isCapturing = false
        }
    }
}

/// Hosts the controller's `ARView` in SwiftUI.
struct RimSceneView: UIViewRepresentable {
    let controller: RimSceneController

    func makeUIView(context: Context) -> ARView { controller.arView }
    func updateUIView(_ uiView: ARView, context: Context) {}
}

struct SnapshotItem: Identifiable {
    let id = UUID()
    let image: UIImage
}

#Preview {
    ContentView()
        .preferredColorScheme(.dark)
}
