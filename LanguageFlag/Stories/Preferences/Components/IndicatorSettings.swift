import SwiftUI

/// Keep the preview and placement controls in the same place across both tabs.
struct IndicatorSettings<Controls: View>: View {
    @ObservedObject var preferences: UserPreferences
    @ObservedObject var images: CustomImagesViewModel
    @ViewBuilder let controls: () -> Controls

    @State private var replay = 0

    var body: some View {
        GeometryReader { proxy in
            HStack(alignment: .top, spacing: 0) {
                VStack(alignment: .leading, spacing: 12) {
                    previewHeader
                    PositionPickerView(preferences: preferences, layout: images.previewLayout, replay: replay)
                        .aspectRatio(1.6, contentMode: .fit)
                        .accessibilityIdentifier("indicatorPreview")
                    HStack {
                        Label(preferences.displayPosition.description, systemImage: "display")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button { replay += 1 } label: {
                            Label("Replay", systemImage: "arrow.clockwise")
                        }
                        .accessibilityIdentifier("replayIndicator")
                        .help("Replay the indicator animation here")
                    }
                    Text("Click or drag to position the indicator.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                    sizePicker.padding(.top, 8)
                }
                .frame(width: previewWidth(in: proxy.size))
                .padding(.horizontal, 24)
                .padding(.vertical, 20)

                Divider()

                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        controls()
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 20)
                }
            }
            .frame(maxWidth: 960)
            .frame(maxWidth: .infinity)
        }
    }

    private func previewWidth(in size: CGSize) -> CGFloat {
        // Reserve room for the layout menu, position label and size picker at minimum height.
        let widthForHeight = (size.height - 216) * 1.6
        return max(280, min(380, size.width * 0.42, widthForHeight))
    }

    private var previewHeader: some View {
        HStack {
            Text("Preview")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 12)
            if let layout = images.previewLayout {
                Picker("Preview layout", selection: Binding(
                    get: { images.previewLayout?.id ?? layout.id },
                    set: { images.previewID = $0 }
                )) {
                    ForEach(images.layouts) { item in
                        Text(item.name).tag(item.id)
                    }
                }
                .labelsHidden()
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: 165, alignment: .trailing)
                .accessibilityIdentifier("previewLayout")
                .help("Change the sample without switching your keyboard")
            }
        }
        .frame(height: 24)
    }

    private var sizePicker: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("Indicator size").font(.headline)
            Picker("Indicator size", selection: $preferences.windowSize) {
                ForEach(WindowSize.allCases, id: \.self) { size in
                    Text(size.description)
                        .accessibilityLabel(size.description)
                        .tag(size)
                }
            }
            .labelsHidden()
            .pickerStyle(.segmented)
            .accessibilityIdentifier("indicatorSize")
        }
    }
}
