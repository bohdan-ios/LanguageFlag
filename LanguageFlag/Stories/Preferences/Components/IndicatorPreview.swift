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
    let restartOnLayoutChange: Bool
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
        private var entrance: IndicatorEntrance?
        private var hideAt: TimeInterval = 0

        func cancel() {
            entrance = nil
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

            // The static preview is already visible. Its Replay button is
            // independent of the preference for automatic layout changes.
            let now = ProcessInfo.processInfo.systemUptime
            let restart = entrance?.shouldRestart(at: now, enabled: next.restartOnLayoutChange)
                ?? (playback == nil && next.restartOnLayoutChange)
            let play = requested || (!next.reduceMotion && (effectChanged || (layoutChanged && restart)))
            if !play, !needsRebuild, !effectChanged, let tile {
                tile.rootView = PreviewTile(preview: next)
                if layoutChanged, let entrance {
                    hideAt = now + entrance.hideDelay(at: now, displayDuration: next.timeOnScreen)
                }
                return
            }

            cancel()
            let target = install(next)
            guard play else { return }

            playback = Task { @MainActor [weak self] in
                do {
                    // Coalesce continuous slider changes.
                    try await Task.sleep(nanoseconds: requested ? 1_000_000 : 140_000_000)
                    try Task.checkCancellation()
                    let effect = WindowAnimationFactory.animation(for: next.style)
                    if let slide = effect as? SlideAnimation {
                        slide.forcedDirection = next.direction
                        slide.forcedMaxDistance = next.distance
                    }
                    let start = ProcessInfo.processInfo.systemUptime
                    let entrance = IndicatorEntrance(style: next.style, duration: next.duration, at: start)
                    self?.entrance = entrance
                    self?.hideAt = start + entrance.hideDelay(at: start, displayDuration: next.timeOnScreen)
                    effect.animateIn(window: target, duration: next.duration, completion: nil)
                    // A flag update can extend the deadline without replacing the layer.
                    while let deadline = self?.hideAt {
                        let remaining = deadline - ProcessInfo.processInfo.systemUptime
                        guard remaining > 0 else { break }
                        try await Task.sleep(nanoseconds: UInt64(remaining * 1e9))
                    }
                    try Task.checkCancellation()
                    self?.entrance = nil
                    effect.animateOut(window: target, duration: next.duration, completion: nil)
                    try await Task.sleep(nanoseconds: UInt64((max(0, next.duration) + 0.25) * 1e9))
                    guard !Task.isCancelled, let self, let current = self.current else { return }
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
