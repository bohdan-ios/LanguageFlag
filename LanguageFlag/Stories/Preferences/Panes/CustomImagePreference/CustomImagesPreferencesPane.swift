import SwiftUI
import UniformTypeIdentifiers

struct CustomImagesPreferencesPane: View {
    @ObservedObject var viewModel: CustomImagesViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Keyboard layouts").font(.title3.weight(.semibold))
                    Text("Choose an image or drop a file onto a layout to replace its flag.")
                        .foregroundStyle(.secondary)
                }
                if viewModel.layouts.isEmpty {
                    if viewModel.isLoading {
                        ProgressView().frame(maxWidth: .infinity).padding()
                    } else {
                        Text("Add a keyboard input source in macOS to customize its image.")
                            .foregroundStyle(.secondary)
                    }
                } else {
                    LazyVStack(spacing: 0) {
                        ForEach(viewModel.layouts) { entry in
                            LayoutImageRow(entry: entry, viewModel: viewModel)
                            if entry.id != viewModel.layouts.last?.id {
                                Divider().padding(.leading, 84)
                            }
                        }
                    }
                    .background(Color(nsColor: .controlBackgroundColor).opacity(0.72))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(.primary.opacity(0.08))
                    }
                }
            }
            .frame(maxWidth: 670, alignment: .leading)
            .padding(28)
            .frame(maxWidth: .infinity)
        }
        .alert("Couldn’t update the image", isPresented: Binding(
            get: { viewModel.imageError != nil },
            set: { if !$0 { viewModel.imageError = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.imageError ?? "")
        }
    }
}

private struct LayoutImageRow: View {
    let entry: CustomImagesViewModel.LayoutEntry
    let viewModel: CustomImagesViewModel
    @State private var targeted = false

    var body: some View {
        HStack(spacing: 16) {
            Group {
                if let image = entry.image {
                    Image(nsImage: image).resizable().scaledToFit()
                } else {
                    Image(systemName: "keyboard").font(.title).foregroundStyle(.secondary)
                }
            }
            .frame(width: 52, height: 36)
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                Text(entry.name).fontWeight(.medium)
                Text(entry.hasCustom ? "Custom image" : "Default")
                    .font(.callout).foregroundStyle(.secondary)
            }
            Spacer()
            if entry.hasCustom {
                Button("Restore Default") { viewModel.reset(layoutID: entry.id) }
                    .buttonStyle(.link)
                    .accessibilityLabel("Restore default image for \(entry.name)")
            }
            Button(entry.hasCustom ? "Change Image…" : "Choose Image…") {
                viewModel.upload(layoutID: entry.id, layoutName: entry.name)
            }
            .accessibilityLabel("Choose image for \(entry.name)")
        }
        .padding(16)
        .contentShape(Rectangle())
        .background(Color.accentColor.opacity(targeted ? 0.14 : 0))
        .onDrop(of: [.fileURL], isTargeted: $targeted) { providers in
            guard let file = providers.first else { return false }
            file.loadObject(ofClass: NSURL.self) { object, _ in
                DispatchQueue.main.async {
                    guard let url = object as? URL else {
                        viewModel.imageError = "Choose an image file from your Mac."
                        return
                    }
                    viewModel.save(url: url, layoutID: entry.id)
                }
            }
            return true
        }
    }
}
