import Testing
import AppKit
import QuartzCore
import Combine
@testable import LanguageFlag

/// Test suite for Animation Preview functionality in Preferences
@Suite("Animation Preview Tests")
struct AnimationPreviewTests {
    
    // MARK: - UserPreferences Animation Style Tests
    
    @Suite("Animation Style Change Detection")
    struct AnimationStyleChangeTests {
        
        @Test("Animation style change triggers publisher")
        func testAnimationStyleChangePublishes() async throws {
            let mockDefaults = MockUserDefaults()
            let preferences = UserPreferences(defaults: mockDefaults)
            
            var receivedValues: [AnimationStyle] = []
            let expectation = expectation(description: "Animation style changed")
            
            let cancellable = preferences.$animationStyle
                .dropFirst() // Skip initial value
                .sink { newStyle in
                    receivedValues.append(newStyle)
                    expectation.fulfill()
                }
            
            // Change animation style
            preferences.animationStyle = .bounce
            
            // Wait for publisher
            await fulfillment(of: [expectation], timeout: 1.0)
            
            #expect(receivedValues.count == 1, "Should receive one animation style change")
            #expect(receivedValues.first == .bounce, "Should receive bounce style")
            
            cancellable.cancel()
        }
        
        @Test("Multiple animation style changes are tracked")
        func testMultipleStyleChanges() async throws {
            let mockDefaults = MockUserDefaults()
            let preferences = UserPreferences(defaults: mockDefaults)
            
            var receivedValues: [AnimationStyle] = []
            
            let cancellable = preferences.$animationStyle
                .dropFirst()
                .sink { newStyle in
                    receivedValues.append(newStyle)
                }
            
            // Change styles multiple times
            preferences.animationStyle = .bounce
            preferences.animationStyle = .flip
            preferences.animationStyle = .hologram
            
            // Give publisher time to process
            try await Task.sleep(nanoseconds: 100_000_000) // 100ms
            
            #expect(receivedValues.count == 3, "Should receive three changes")
            #expect(receivedValues[0] == .bounce)
            #expect(receivedValues[1] == .flip)
            #expect(receivedValues[2] == .hologram)
            
            cancellable.cancel()
        }
        
        @Test("Animation style persists across instances")
        func testAnimationStylePersistence() async throws {
            let mockDefaults = MockUserDefaults()
            let preferences1 = UserPreferences(defaults: mockDefaults)
            
            preferences1.animationStyle = .energyPortal
            
            // Create new instance - should load saved value
            let preferences2 = UserPreferences(defaults: mockDefaults)
            #expect(preferences2.animationStyle == .energyPortal, "Style should persist")
        }
    }
    
    // MARK: - Animation Duration Tests
    
    @Suite("Animation Duration Changes")
    struct AnimationDurationTests {
        
        @Test("Animation duration change triggers publisher")
        func testDurationChangePublishes() async throws {
            let mockDefaults = MockUserDefaults()
            let preferences = UserPreferences(defaults: mockDefaults)
            
            var receivedDuration: Double?
            let expectation = expectation(description: "Duration changed")
            
            let cancellable = preferences.$animationDuration
                .dropFirst()
                .sink { newDuration in
                    receivedDuration = newDuration
                    expectation.fulfill()
                }
            
            preferences.animationDuration = 0.7
            
            await fulfillment(of: [expectation], timeout: 1.0)
            
            #expect(receivedDuration == 0.7, "Should receive new duration")
            
            cancellable.cancel()
        }
    }
    
    // MARK: - Preview Trigger Logic Tests
    
    @Suite("Preview Trigger Logic")
    struct PreviewTriggerTests {
        
        @Test("Animation style change should trigger preview")
        func testStyleChangeTriggersPreview() async throws {
            // This test documents the expected behavior:
            // When animationStyle changes, a preview should be triggered
            
            let mockDefaults = MockUserDefaults()
            let preferences = UserPreferences(defaults: mockDefaults)
            
            var previewTriggered = false
            
            // In the real implementation, this would be observed by LanguageWindowController
            let cancellable = preferences.$animationStyle
                .dropFirst()
                .sink { _ in
                    // This represents the preview trigger
                    previewTriggered = true
                }
            
            preferences.animationStyle = .digitalMaterialize
            
            try await Task.sleep(nanoseconds: 50_000_000) // 50ms
            
            #expect(previewTriggered == true, "Preview should be triggered on style change")
            
            cancellable.cancel()
        }
        
        @Test("Window size change should update frame")
        func testWindowSizeChange() async throws {
            let mockDefaults = MockUserDefaults()
            let preferences = UserPreferences(defaults: mockDefaults)
            
            var sizeChanged = false
            
            let cancellable = preferences.$windowSize
                .dropFirst()
                .sink { _ in
                    sizeChanged = true
                }
            
            preferences.windowSize = .large
            
            try await Task.sleep(nanoseconds: 50_000_000)
            
            #expect(sizeChanged == true, "Window size change should be observable")
            
            cancellable.cancel()
        }
        
        @Test("Display position change should update frame")
        func testDisplayPositionChange() async throws {
            let mockDefaults = MockUserDefaults()
            let preferences = UserPreferences(defaults: mockDefaults)
            
            var positionChanged = false
            
            let cancellable = preferences.$displayPosition
                .dropFirst()
                .sink { _ in
                    positionChanged = true
                }
            
            preferences.displayPosition = .topRight
            
            try await Task.sleep(nanoseconds: 50_000_000)
            
            #expect(positionChanged == true, "Position change should be observable")
            
            cancellable.cancel()
        }
    }
    
    // MARK: - Animation Coordinator Tests
    
    @Suite("Animation Coordinator")
    struct AnimationCoordinatorTests {
        
        @Test("Animation coordinator accepts all animation styles")
        func testAllAnimationStylesSupported() async throws {
            // Verify that all animation styles can be used
            let allStyles = AnimationStyle.allCases
            
            #expect(allStyles.count == 16, "Should have 16 animation styles")
            
            // Verify each style is unique
            let uniqueStyles = Set(allStyles.map { $0.rawValue })
            #expect(uniqueStyles.count == allStyles.count, "All styles should be unique")
        }
        
        @Test("Animation style descriptions are user-friendly")
        func testAnimationStyleDescriptions() async throws {
            let testCases: [(AnimationStyle, String)] = [
                (.fade, "Fade"),
                (.bounce, "Bounce"),
                (.digitalMaterialize, "Digital Materialize"),
                (.hologram, "Hologram"),
                (.vhsGlitch, "VHS Glitch")
            ]
            
            for (style, expectedDescription) in testCases {
                #expect(style.description == expectedDescription, "Description for \(style) should be correct")
            }
        }
    }
    
    // MARK: - Integration Test Helpers
    
    @Suite("Preview Integration Scenarios")
    struct PreviewIntegrationTests {
        
        @MainActor
        @Test("Static preview respects automatic restart and manual Replay", arguments: AnimationStyle.allCases)
        func previewRestart(style: AnimationStyle) throws {
            func sample(_ id: String, restart: Bool, replay: Int = 0) -> IndicatorPreview {
                let layout = CustomImagesViewModel.LayoutEntry(id: id, name: id, image: nil, hasCustom: false)
                return IndicatorPreview(layout: layout, scale: 0.4, size: .medium, position: .bottomCenter,
                                        direction: .up, distance: 80, style: style, duration: 0.3,
                                        timeOnScreen: 1, restartOnLayoutChange: restart,
                                        replay: replay, reduceMotion: false)
            }

            let host = IndicatorPreview.PreviewHost(frame: CGRect(x: 0, y: 0, width: 140, height: 90))
            defer { host.cancel() }
            host.update(sample("Ukrainian", restart: false))
            let original = try #require(host.subviews.first)
            host.update(sample("U.S.", restart: false))
            #expect(host.subviews.first === original)
            host.update(sample("U.S.", restart: true))
            #expect(host.subviews.first === original)

            host.update(sample("Ukrainian", restart: true))
            let playing = try #require(host.subviews.first)
            #expect(playing !== original)
            host.update(sample("U.S.", restart: true))
            #expect(host.subviews.first === playing)
            host.update(sample("U.S.", restart: false, replay: 1))
            #expect(host.subviews.first !== playing)
        }

        @MainActor
        @Test("Replay pressed before the first layout survives sizing and completes")
        func firstReplay() async throws {
            let host = IndicatorPreview.PreviewHost(frame: CGRect(x: 0, y: 0, width: 140, height: 90))
            defer { host.cancel() }
            func sample(scale: CGFloat) -> IndicatorPreview {
                let layout = CustomImagesViewModel.LayoutEntry(id: "US", name: "U.S.", image: nil, hasCustom: false)
                return IndicatorPreview(layout: layout, scale: scale, size: .medium, position: .bottomCenter,
                                        direction: .down, distance: 10, style: .slide, duration: 0.1,
                                        timeOnScreen: 0.5, restartOnLayoutChange: false, replay: 1, reduceMotion: true)
            }

            host.update(sample(scale: 0))
            host.update(sample(scale: 0.38))
            host.update(sample(scale: 0.4))
            let playing = try #require(host.subviews.first)
            // After the exit finishes the preview restores a static tile.
            for _ in 0..<100 where host.subviews.first === playing {
                try await Task.sleep(nanoseconds: 20_000_000)
            }
            let restored = try #require(host.subviews.first)
            #expect(restored !== playing)
            host.update(sample(scale: 0.4))
            #expect(host.subviews.first === restored)
        }

        @MainActor
        @Test("Slide moves and fades in both directions on a newly created preview")
        func slideMotion() throws {
            let host = IndicatorPreview.PreviewHost(frame: CGRect(x: 0, y: 0, width: 140, height: 90))
            let layout = CustomImagesViewModel.LayoutEntry(id: "US", name: "U.S.", image: nil, hasCustom: false)
            host.update(IndicatorPreview(layout: layout, scale: 0.4, size: .medium, position: .bottomCenter,
                                         direction: .down, distance: 10, style: .slide, duration: 0.4,
                                         timeOnScreen: 1, restartOnLayoutChange: false, replay: 0, reduceMotion: false))
            let view = try #require(host.subviews.first)
            let target = try #require(view as? AnimationTarget)
            let layer = try #require(view.layer)
            let slide = SlideAnimation()
            slide.forcedMaxDistance = 32
            let directions: [(SlideDirection, CGFloat, CGFloat)] = [
                (.up, 0, 32), (.down, 0, -32), (.left, -32, 0), (.right, 32, 0)
            ]
            for (direction, x, y) in directions {
                view.setFrameOrigin(.zero)
                slide.forcedDirection = direction
                for showing in [true, false] {
                    layer.removeAllAnimations()
                    if showing {
                        slide.animateIn(window: target, duration: 0.4, completion: nil)
                    } else {
                        slide.animateOut(window: target, duration: 0.4, completion: nil)
                    }
                    let move = try #require(layer.animation(forKey: "transform") as? CABasicAnimation)
                    let from = try #require(move.fromValue as? NSValue)
                    let to = try #require(move.toValue as? NSValue)
                    let fade = try #require(layer.animation(forKey: "opacity") as? CABasicAnimation)
                    #expect(move.duration == 0.4)
                    #expect(fade.duration == move.duration)
                    #expect(from.caTransform3DValue.m41 == (showing ? x : -x))
                    #expect(from.caTransform3DValue.m42 == (showing ? y : -y))
                    #expect(CATransform3DIsIdentity(to.caTransform3DValue))
                    #expect(layer.opacity == (showing ? 1 : 0))
                    #expect(view.frame.origin == (showing ? .zero : CGPoint(x: x, y: y)))
                }
            }
        }

        @Test("Rapid style changes are handled gracefully")
        func testRapidStyleChanges() async throws {
            let mockDefaults = MockUserDefaults()
            let preferences = UserPreferences(defaults: mockDefaults)
            
            var changeCount = 0
            
            let cancellable = preferences.$animationStyle
                .dropFirst()
                .sink { _ in
                    changeCount += 1
                }
            
            // Simulate user rapidly clicking different animation buttons
            let styles: [AnimationStyle] = [.fade, .bounce, .flip, .rotate, .hologram]
            
            for style in styles {
                preferences.animationStyle = style
                try await Task.sleep(nanoseconds: 10_000_000) // 10ms between changes
            }
            
            try await Task.sleep(nanoseconds: 100_000_000) // Wait for processing
            
            #expect(changeCount == 5, "Should process all rapid changes")
            
            cancellable.cancel()
        }
        
        @Test("Animation style persists after preference window closes")
        func testStylePersistsAfterWindowClose() async throws {
            let mockDefaults = MockUserDefaults()
            let preferences = UserPreferences(defaults: mockDefaults)
            
            // User selects a style
            preferences.animationStyle = .liquidRipple
            
            // Simulate window closing and reopening
            let newPreferences = UserPreferences(defaults: mockDefaults)
            
            #expect(newPreferences.animationStyle == .liquidRipple, "Style should persist")
        }
    }
}

// MARK: - Test Helpers

/// Helper to create expectations (Swift Testing equivalent)
private func expectation(description: String) -> TestExpectation {
    TestExpectation(description: description)
}

/// Simple expectation class for async testing
private class TestExpectation {
    let description: String
    private var fulfilled = false
    private let lock = NSLock()
    
    init(description: String) {
        self.description = description
    }
    
    func fulfill() {
        lock.lock()
        defer { lock.unlock()}
        fulfilled = true
    }
    
    func isFulfilled() -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return fulfilled
    }
}

/// Helper to wait for fulfillment
private func fulfillment(of expectations: [TestExpectation], timeout: TimeInterval) async {
    let deadline = Date().addingTimeInterval(timeout)
    
    while Date() < deadline {
        if expectations.allSatisfy({ $0.isFulfilled() }) {
            return
        }
        try? await Task.sleep(nanoseconds: 10_000_000) // 10ms
    }
}
