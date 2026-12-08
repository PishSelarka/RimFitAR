import SwiftUI

struct SnapshotSheet: View {
    let item: SnapshotItem
    let spec: RimSpec
    @Environment(\.dismiss) private var dismiss

    private var caption: String {
        "Trying \(spec.diameterInches)\" \(spec.style.title) rims in \(spec.finish.title) with \(spec.caliper.title.lowercased()) calipers. Made with RimFit."
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Image(uiImage: item.image)
                    .resizable()
                    .scaledToFit()
                    .clipShape(.rect(cornerRadius: 20))
                    .shadow(radius: 12)
                    .accessibilityLabel("Snapshot of your rims")

                Text(caption)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                let image = Image(uiImage: item.image)
                ShareLink(item: image, message: Text(caption), preview: SharePreview("RimFit snapshot", image: image)) {
                    Label("Share or save", systemImage: "square.and.arrow.up")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }
            .padding()
            .navigationTitle("Snapshot")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.large])
    }
}
