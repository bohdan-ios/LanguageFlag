import AppKit
import Carbon

final class CustomImagesViewModel: ObservableObject {

    // MARK: - Variables
    @Published private(set) var layouts: [LayoutEntry] = []
    @Published private(set) var isLoading = false

    @Published var previewID = ""
    @Published var imageError: String?

    var previewLayout: LayoutEntry? {
        layouts.first { $0.id == previewID } ?? layouts.first
    }

    private let imageContainer = LayoutImageContainer.shared
    private let imageStore = CustomLayoutImageStore.shared

    // MARK: - Data
    func loadLayouts() {
        guard !isLoading else { return }
        if previewID.isEmpty {
            previewID = TISCopyCurrentKeyboardInputSource().takeRetainedValue().id
        }

        // TISCreateInputSourceList must run on the main thread (HIToolbox assertion).
        // Collect stable (id, name) pairs here, then load images off-thread.
        let sources = collectSources()
        guard !sources.elementsEqual(layouts, by: { $0.id == $1.id && $0.name == $1.name }) else { return }
        isLoading = true

        Task.detached(priority: .userInitiated) { [weak self] in
            guard let self else { return }

            let result = self.buildLayoutEntries(from: sources)

            await MainActor.run {
                self.layouts = result
                self.isLoading = false
            }
        }
    }

    /// Must be called on the main thread.
    private func collectSources() -> [(id: String, name: String)] {
        let all = TISCreateInputSourceList(nil, false).takeRetainedValue() as? [TISInputSource] ?? []
        let category = kTISCategoryKeyboardInputSource as String
        var sources: [(id: String, name: String)] = []

        for source in all {
            guard
                source.category == category,
                source.isSelectable
            else {
                continue
            }

            sources.append((id: source.id, name: source.name))
        }

        if sources.isEmpty {
            let current = TISCopyCurrentKeyboardInputSource().takeRetainedValue()
            if !current.id.isEmpty { sources.append((current.id, current.name)) }
        }

        return sources.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    private func buildLayoutEntries(from sources: [(id: String, name: String)]) -> [LayoutEntry] {
        sources.map { source in
            LayoutEntry(
                id: source.id,
                name: source.name,
                image: imageContainer.getImage(forID: source.id, name: source.name),
                hasCustom: imageStore.hasCustomImage(forID: source.id)
            )
        }
    }

    // MARK: - Actions
    func upload(layoutID: String, layoutName: String) {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.png, .jpeg, .tiff, .bmp, .gif, .svg]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.message = "Choose an image for \"\(layoutName)\""

        guard panel.runModal() == .OK, let url = panel.url else { return }
        save(url: url, layoutID: layoutID)
    }

    func save(url: URL, layoutID: String) {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        guard url.isFileURL, let image = NSImage(contentsOf: url), image.isValid else {
            imageError = "Choose a readable PNG, JPEG, TIFF, BMP, GIF or SVG image."
            return
        }
        do {
            try imageStore.save(image, forID: layoutID)
            refresh(layoutID: layoutID)
        } catch {
            imageError = error.localizedDescription
        }
    }

    func reset(layoutID: String) {
        do {
            try imageStore.delete(forID: layoutID)
            refresh(layoutID: layoutID)
        } catch {
            imageError = error.localizedDescription
        }
    }

    // MARK: - Private
    private func refresh(layoutID: String) {
        imageContainer.clearCachedImages()
        guard let index = layouts.firstIndex(where: { $0.id == layoutID }) else { return }
        var entry = layouts[index]
        entry.image = imageContainer.getImage(forID: layoutID, name: entry.name)
        entry.hasCustom = imageStore.hasCustomImage(forID: layoutID)
        layouts[index] = entry
    }
}

// MARK: - LayoutEntry

extension CustomImagesViewModel {

    struct LayoutEntry: Identifiable {

        let id: String
        let name: String
        var image: NSImage?
        var hasCustom: Bool
    }
}
