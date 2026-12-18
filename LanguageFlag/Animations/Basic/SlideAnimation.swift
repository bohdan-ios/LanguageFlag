import Cocoa

/// Slide animation - window slides in from edge or out to edge
class SlideAnimation: BaseWindowAnimation, WindowAnimation {

    // Configuration properties
    var forcedDirection: SlideDirection?
    var forcedMaxDistance: CGFloat?
    
    func animateIn(window: AnimationTarget, duration: TimeInterval, completion: (() -> Void)?) {
        setupWindow(window)
        
        let currentFrame = window.frame
        let direction = forcedDirection ?? determineSlideDirection(for: window)
        let maxDistance = forcedMaxDistance ?? calculateMaxDistance(for: direction, frame: currentFrame)
        
        // Calculate start position (Legacy Logic)
        var startFrame = currentFrame
        switch direction {
        case .up:
            startFrame.origin.y += maxDistance // Start High (Top), Move Down
        case .down:
            startFrame.origin.y -= maxDistance // Start Low (Bottom), Move Up
        case .left:
            startFrame.origin.x -= maxDistance // Start Left, Move Right
        case .right:
            startFrame.origin.x += maxDistance // Start Right, Move Left
        }
        
        window.move(to: startFrame, animated: false)
        window.setVisible(false, animated: false)

        NSAnimationContext.runAnimationGroup({ context in
            context.duration = duration
            context.timingFunction = AnimationTiming.easeOut
            window.move(to: currentFrame, animated: true)
            window.setVisible(true, animated: true)
        }, completionHandler: completion)
    }
    
    func animateOut(window: AnimationTarget, duration: TimeInterval, completion: (() -> Void)?) {
        let currentFrame = window.frame
        let direction = forcedDirection ?? determineSlideDirection(for: window)
        let maxDistance = forcedMaxDistance ?? calculateMaxDistance(for: direction, frame: currentFrame)
        
        // Calculate end position (Legacy Logic)
        var endFrame = currentFrame
        switch direction {
        case .up:
            endFrame.origin.y += maxDistance // Move Up (Pass through)
        case .down:
            endFrame.origin.y -= maxDistance // Move Down (Pass through)
        case .left:
            endFrame.origin.x -= maxDistance // Move Left (Drawer Close)
        case .right:
            endFrame.origin.x += maxDistance // Move Right (Drawer Close)
        }
        
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = duration
            context.timingFunction = AnimationTiming.easeIn
            window.move(to: endFrame, animated: true)
            window.setVisible(false, animated: true)
        }, completionHandler: completion)
    }
    
    // MARK: - Helper Methods
    
    private func determineSlideDirection(for window: AnimationTarget) -> SlideDirection {
        guard let screen = window.animationBounds else { return .down }
        return WindowPositionCalculator().slideDirection(for: window.frame, in: screen)
    }

    private func calculateMaxDistance(for direction: SlideDirection, frame: CGRect) -> CGFloat {
        switch direction {
        case .up, .down:
            return frame.height + 50
        case .left, .right:
            return frame.width + 50
        }
    }
}
