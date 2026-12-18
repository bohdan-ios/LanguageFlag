import Cocoa

/// Swing around the top edge. Both properties run on the same Core Animation
/// timeline, so interrupting a swing also cancels its fade.
final class SwingAnimation: BaseWindowAnimation, WindowAnimation {
    // One damped motion instead of four separately eased segments. The
    // envelope brings both angle and angular velocity to zero at the end.
    static let entranceAngles: [Double] = (0...120).map { index in
        let t = Double(index) / 120
        let omega = 3 * Double.pi
        let decay = 2.8
        let wave = cos(omega * t) + decay / omega * sin(omega * t)
        let envelope = exp(-decay * t) * (1 - t * t) * (1 - t * t)
        return -.pi / 2 * envelope * wave
    }

    func animateIn(window: AnimationTarget, duration: TimeInterval, completion: (() -> Void)?) {
        setupWindow(window)
        let swing = CAKeyframeAnimation(keyPath: "transform.rotation.x")
        swing.values = Self.entranceAngles
        swing.calculationMode = .linear
        animate(window, swing: swing, entering: true, duration: duration, completion: completion)
    }

    func animateOut(window: AnimationTarget, duration: TimeInterval, completion: (() -> Void)?) {
        let swing = CABasicAnimation(keyPath: "transform.rotation.x")
        swing.fromValue = 0
        swing.toValue = -Double.pi / 2
        swing.timingFunction = AnimationTiming.easeIn
        animate(window, swing: swing, entering: false, duration: duration, completion: completion)
    }

    private func animate(_ window: AnimationTarget, swing: CAPropertyAnimation, entering: Bool,
                         duration: TimeInterval, completion: (() -> Void)?) {
        guard let layer = prepareLayer(from: window), let view = window.contentView else {
            completion?()
            return
        }

        let fade = createAnimation(keyPath: "opacity", from: entering ? 0 : 1, to: entering ? 1 : 0,
                                   duration: entering ? duration * 0.3 : duration)
        fade.fillMode = .forwards
        swing.duration = duration
        let group = CAAnimationGroup()
        group.animations = [swing, fade]
        group.duration = duration
        if let screen = view.window?.screen, screen.maximumFramesPerSecond > 0 {
            let fps = Float(screen.maximumFramesPerSecond)
            group.preferredFrameRateRange = CAFrameRateRange(minimum: min(60, fps), maximum: fps, preferred: fps)
        }

        let anchor = layer.anchorPoint
        let position = layer.position
        group.delegate = AnimationCompletionDelegate { [weak layer] finished in
            guard finished else { return }
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            layer?.shouldRasterize = false
            layer?.anchorPoint = anchor
            layer?.position = position
            CATransaction.commit()
            completion?()
        }

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        // Composite the flag, material and text at the display's native
        // resolution, then rotate that single surface in the render server.
        layer.rasterizationScale = view.window?.backingScaleFactor ?? layer.contentsScale
        layer.shouldRasterize = true
        layer.opacity = entering ? 1 : 0
        layer.anchorPoint = CGPoint(x: 0.5, y: 1)
        layer.position = CGPoint(x: position.x + (0.5 - anchor.x) * layer.bounds.width,
                                 y: position.y + (1 - anchor.y) * layer.bounds.height)
        layer.add(group, forKey: "swing")
        CATransaction.commit()
    }
}
