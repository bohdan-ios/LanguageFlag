import SwiftUI

/// Run the real entrance and exit effects in a clipped view. The static tile
/// comes back after playback so position and opacity are always editable.
struct IndicatorPreview: NSViewRepresentable {
    let layout: CustomImagesViewModel.LayoutEntry
    let scale: CGFloat
    let size: WindowSize
    let position: DisplayPosition
    let direction: SlideDirection
    let distance: CGFloat
    let style: AnimationStyle
    let duration: Double
    let timeOnScreen: Double
    let replay: Int
    let reduceMotion: Bool

    func makeNSView(context: Context) -> PreviewHost {
        let host = PreviewHost()
        // Slide and bounce can extend beyond the tile. Clip at the desktop edge.
        if #available(macOS 14.0, *) { host.clipsToBounds = false }
        return host
    }

    func updateNSView(_ host: PreviewHost, context: Context) {
        host.update(self)
    }

    static func dismantleNSView(_ host: PreviewHost, coordinator: ()) {
        host.cancel()
    }

    final class PreviewHost: NSView {
        private var current: IndicatorPreview?
        private weak var tile: NSHostingView<PreviewTile>?
        private var playback: Task<Void, Never>?

        func cancel() {
            playback?.cancel()
            playback = nil
        }

        func update(_ next: IndicatorPreview) {
            defer { current = next }
            guard let previous = current else {
                install(next)
                return
            }
            let requested = next.replay != previous.replay
            let effectChanged = next.style != previous.style || next.duration != previous.duration
                || next.timeOnScreen != previous.timeOnScreen
            let needsRebuild = next.scale != previous.scale || next.size != previous.size
                || next.position != previous.position || next.reduceMotion != previous.reduceMotion
            let layoutChanged = next.layout.id != previous.layout.id
            guard requested || effectChanged || needsRebuild || layoutChanged
                || next.layout.image !== previous.layout.image else { return }

            // Keep the animated layer when the preview picker changes flags.
            if next.style == .swing, playback != nil, !requested, !effectChanged, !needsRebuild, let tile {
                tile.rootView = PreviewTile(preview: next)
                return
            }

            cancel()
            let target = install(next)
            guard requested || ((effectChanged || layoutChanged) && !next.reduceMotion) else { return }

            playback = Task { @MainActor [weak self] in
                do {
                    // Coalesce continuous slider changes.
                    try await Task.sleep(nanoseconds: requested ? 1_000_000 : 140_000_000)
                    let effect = WindowAnimationFactory.animation(for: next.style)
                    if let slide = effect as? SlideAnimation {
                        slide.forcedDirection = next.direction
                        slide.forcedMaxDistance = next.distance
                    }
                    effect.animateIn(window: target, duration: next.duration, completion: nil)
                    try await Task.sleep(nanoseconds: UInt64(max(0, next.timeOnScreen) * 1e9))
                    effect.animateOut(window: target, duration: next.duration, completion: nil)
                    try await Task.sleep(nanoseconds: UInt64((max(0, next.duration) + 0.25) * 1e9))
                    guard let self, let current = self.current else { return }
                    self.install(current)
                    self.playback = nil
                } catch { return }
            }
        }

        // Isolate callbacks from interrupted effects on their original layers.
        @discardableResult
        private func install(_ preview: IndicatorPreview) -> PreviewTarget {
            subviews.forEach { $0.removeFromSuperview() }
            let dimensions = preview.size.dimensions
            let frame = CGRect(x: 0, y: 0, width: dimensions.width * preview.scale,
                               height: dimensions.height * preview.scale)
            let target = PreviewTarget(frame: frame)
            if #available(macOS 14.0, *) { target.clipsToBounds = false }
            let content = NSHostingView(rootView: PreviewTile(preview: preview))
            tile = content
            content.frame = target.bounds
            content.wantsLayer = true
            target.addSubview(content)
            addSubview(target)
            return target
        }
    }
}

private final class PreviewTarget: NSView, AnimationTarget {
    var contentView: NSView? { subviews.first }
    var animationBounds: NSRect? { superview?.bounds }

    func presentForAnimation() { alphaValue = 1 }

    func setVisible(_ visible: Bool, animated: Bool) {
        let target = animated ? animator() : self
        target.alphaValue = visible ? 1 : 0
    }

    func move(to frame: NSRect, animated: Bool) {
        let target = animated ? animator() : self
        target.frame = frame
    }
}

private struct PreviewTile: View {
    let preview: IndicatorPreview

    var body: some View {
        let margin = 16 * preview.scale
        let hasImage = preview.layout.image != nil
        let font = preview.size.fontSizes
        VStack(spacing: margin * 0.6) {
            if let image = preview.layout.image {
                Image(nsImage: image).resizable().scaledToFit()
            }
            Text(preview.layout.name)
                .font(.system(size: max(9, (hasImage ? font.label : font.title) * preview.scale)))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .layoutPriority(1)
        }
        .padding(margin)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(nsColor: .windowBackgroundColor).opacity(0.94))
        .clipShape(RoundedRectangle(cornerRadius: margin, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: margin, style: .continuous)
                .strokeBorder(.white.opacity(0.45), lineWidth: 0.7)
        }
    }
}
