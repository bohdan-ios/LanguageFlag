import Cocoa

/// Swing around the top edge. Both properties run on the same Core Animation
/// timeline, so interrupting a swing also cancels its fade.
final class SwingAnimation: BaseWindowAnimation, WindowAnimation {
    func animateIn(window: AnimationTarget, duration: TimeInterval, completion: (() -> Void)?) {
        setupWindow(window)
        let swing = CAKeyframeAnimation(keyPath: "transform")
        let angles: [CGFloat] = [-.pi / 2, .pi / 4, -.pi / 8, .pi / 16, 0]
        swing.values = angles.map(rotation)
        swing.keyTimes = [0, 0.4, 0.6, 0.8, 1]
        swing.timingFunctions = [
            AnimationTiming.easeOut, AnimationTiming.easeInOut,
            AnimationTiming.easeInOut, AnimationTiming.easeInOut
        ]
        animate(window, swing: swing, entering: true, duration: duration, completion: completion)
    }

    func animateOut(window: AnimationTarget, duration: TimeInterval, completion: (() -> Void)?) {
        let swing = CABasicAnimation(keyPath: "transform")
        swing.fromValue = CATransform3DIdentity
        swing.toValue = rotation(-.pi / 2)
        swing.timingFunction = AnimationTiming.easeIn
        animate(window, swing: swing, entering: false, duration: duration, completion: completion)
    }

    private func rotation(_ angle: CGFloat) -> CATransform3D {
        var perspective = CATransform3DIdentity
        perspective.m34 = -1 / 500
        return CATransform3DRotate(perspective, angle, 1, 0, 0)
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

        let anchor = layer.anchorPoint
        let position = layer.position
        group.delegate = AnimationCompletionDelegate { [weak layer] finished in
            guard finished else { return }
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            layer?.anchorPoint = anchor
            layer?.position = position
            CATransaction.commit()
            completion?()
        }

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        view.alphaValue = entering ? 1 : 0
        layer.anchorPoint = CGPoint(x: 0.5, y: 1)
        layer.position = CGPoint(x: position.x + (0.5 - anchor.x) * layer.bounds.width,
                                 y: position.y + (1 - anchor.y) * layer.bounds.height)
        layer.add(group, forKey: "swing")
        CATransaction.commit()
    }
}
