import Cocoa

/// The same effects can run on the desktop window or on the miniature in Settings.
protocol AnimationTarget: AnyObject {
    var contentView: NSView? { get }
    var frame: NSRect { get }
    var animationBounds: NSRect? { get }
    func presentForAnimation()
    func setVisible(_ visible: Bool, animated: Bool)
    func move(to frame: NSRect, animated: Bool)
}

extension NSWindow: AnimationTarget {
    var animationBounds: NSRect? { screen?.visibleFrame }

    func presentForAnimation() {
        orderFrontRegardless()
        setVisible(true, animated: false)
    }

    func setVisible(_ visible: Bool, animated: Bool) {
        let target = animated ? animator() : self
        target.alphaValue = visible ? CGFloat(UserPreferences.shared.opacity) : 0
    }

    func move(to frame: NSRect, animated: Bool) {
        if animated {
            animator().setFrame(frame, display: true)
        } else {
            setFrame(frame, display: false, animate: false)
        }
    }
}

/// Protocol defining the contract for window animations
/// Implementations provide both "in" (appear) and "out" (disappear) animations
protocol WindowAnimation {

    /// Animates the window appearing
    /// - Parameters:
    ///   - window: The indicator to animate
    ///   - duration: Animation duration in seconds
    ///   - completion: Optional completion handler called when animation finishes
    func animateIn(window: AnimationTarget, duration: TimeInterval, completion: (() -> Void)?)

    /// Animates the window disappearing
    /// - Parameters:
    ///   - window: The indicator to animate
    ///   - duration: Animation duration in seconds
    ///   - completion: Optional completion handler called when animation finishes
    func animateOut(window: AnimationTarget, duration: TimeInterval, completion: (() -> Void)?)
}
