import Cocoa

/// The content stays live inside the swinging layer, so AppKit can replace
/// the flag and its label without rebuilding the animation.
final class SwingAnimation: BaseWindowAnimation, WindowAnimation {
    static let key = "swing"

    // Damped pendulum with a soft landing. Keep the first two rebounds close
    // to the original 45° and 22° while avoiding stops between keyframes.
    static let entranceAngles: [Double] = (0...120).map { index in
        let t = Double(index) / 120
        let omega = 3.2 * Double.pi
        let decay = 2.25
        let wave = cos(omega * t) + decay / omega * sin(omega * t)
        let tail = max(0, (t - 0.72) / 0.28)
        let envelope = exp(-decay * t) * (1 - tail * tail * (3 - 2 * tail))
        return -.pi / 2 * envelope * wave
    }

    private static let entrance = entranceAngles.map { NSValue(caTransform3D: rotation($0)) }

    private static func rotation(_ angle: Double) -> CATransform3D {
        var perspective = CATransform3DIdentity
        perspective.m34 = -1 / 680
        return CATransform3DRotate(perspective, angle, 1, 0, 0)
    }

    func animateIn(window: AnimationTarget, duration: TimeInterval, completion: (() -> Void)?) {
        // Capture the outgoing pose before setupWindow clears the old group.
        // A switch during dismissal should turn the sign back towards us.
        let layer = window.contentView?.layer
        let returning = layer?.opacity == 0 &&
            (layer?.animation(forKey: Self.key) != nil || (window as? NSWindow)?.isVisible == true)
        let pose = returning ? layer?.presentation() : nil
        let transform = pose?.transform ?? CATransform3DIdentity
        let opacity = pose?.opacity ?? 1
        setupWindow(window)

        if returning {
            let swing = createAnimation(keyPath: "transform", from: NSValue(caTransform3D: transform),
                                        to: NSValue(caTransform3D: CATransform3DIdentity),
                                        duration: min(duration, 0.32))
            animate(window, swing: swing, from: opacity, to: 1, completion: completion)
            return
        }
        let swing = CAKeyframeAnimation(keyPath: "transform")
        swing.values = Self.entrance
        swing.duration = duration
        animate(window, swing: swing, from: 0, to: 1, completion: completion)
    }

    /// Honor replay after settling without folding the visible flag away.
    func acknowledgeChange(window: AnimationTarget, duration: TimeInterval) {
        guard let layer = window.contentView?.layer, layer.animation(forKey: Self.key) == nil else { return }
        let rock = CAKeyframeAnimation(keyPath: "transform")
        rock.values = [0.0, -0.28, 0.13, 0.0].map { NSValue(caTransform3D: Self.rotation($0)) }
        rock.keyTimes = [0, 0.32, 0.7, 1]
        rock.timingFunctions = Array(repeating: AnimationTiming.easeInOut, count: 3)
        rock.duration = min(duration, 0.4)
        animate(window, swing: rock, from: 1, to: 1, completion: nil)
    }

    func animateOut(window: AnimationTarget, duration: TimeInterval, completion: (() -> Void)?) {
        let swing = createAnimation(keyPath: "transform", from: NSValue(caTransform3D: CATransform3DIdentity),
                                    to: NSValue(caTransform3D: Self.rotation(-.pi / 2)),
                                    duration: duration, timing: AnimationTiming.easeIn)
        animate(window, swing: swing, from: 1, to: 0, completion: completion)
    }

    private func animate(_ window: AnimationTarget, swing: CAPropertyAnimation, from: Float, to: Float,
                         completion: (() -> Void)?) {
        guard let layer = prepareLayer(from: window), let view = window.contentView else {
            completion?()
            return
        }

        let group = CAAnimationGroup()
        group.duration = swing.duration
        group.animations = [swing]
        if from != to {
            let fade = createAnimation(keyPath: "opacity", from: from, to: to,
                                       duration: to == 1 ? swing.duration * 0.3 : swing.duration)
            fade.fillMode = .forwards
            group.animations?.append(fade)
        }
        if let screen = view.window?.screen, screen.maximumFramesPerSecond > 0 {
            let fps = Float(screen.maximumFramesPerSecond)
            group.preferredFrameRateRange = CAFrameRateRange(minimum: min(60, fps), maximum: fps, preferred: fps)
        }

        let anchor = layer.anchorPoint
        let position = layer.position
        group.delegate = AnimationCompletionDelegate { [weak layer] finished in
            // An offscreen layer can lose its animation before the deadline.
            // Don't reset the geometry of an animation that took its place.
            guard finished || layer?.animation(forKey: Self.key) == nil else { return }
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            layer?.shouldRasterize = false
            layer?.anchorPoint = anchor
            layer?.position = position
            CATransaction.commit()
            if finished { completion?() }
        }

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer.rasterizationScale = view.window?.backingScaleFactor ?? layer.contentsScale
        layer.shouldRasterize = true
        layer.opacity = to
        layer.anchorPoint = CGPoint(x: 0.5, y: 1)
        layer.position = CGPoint(x: position.x + (0.5 - anchor.x) * layer.bounds.width,
                                 y: position.y + (1 - anchor.y) * layer.bounds.height)
        layer.add(group, forKey: Self.key)
        CATransaction.commit()
    }
}
