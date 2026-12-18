//
//  LanguageWindow.swift
//  LanguageFlag
//
//  Created by Bohdan on 19.04.2020.
//  Copyright © 2020 Bohdan. All rights reserved.
//

import Cocoa
import Combine

final class LanguageWindowController: NSWindowController {

    // MARK: - Variables
    var screenRect: NSRect?

    private var hideTask: Task<Void, Never>?
    private var entrance = IndicatorEntrance()

    private let preferences = UserPreferences.shared

    private let positionCalculator = WindowPositionCalculator()
    private let animationCoordinator = AnimationCoordinator()
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Life cycle
    override func windowDidLoad() {
        super.windowDidLoad()

        configureWindow()
        configureContentViewController()
        addObservers()
        observePreferencesChanges()
        updateWindowFrame()
    }

    // MARK: - Deinit
    deinit {
        NotificationCenter.default.removeObserver(self)
        hideTask?.cancel()
        cancellables.removeAll()
    }

    // MARK: - Public Methods

    /// Updates the window frame based on the current screenRect
    func updateWindowFrameIfNeeded() {
        updateWindowFrame()
    }
}

// MARK: - Actions
private extension LanguageWindowController {

    @objc
    func keyboardLayoutChanged(notification: NSNotification) {
        presentIndicator()
    }

    @objc
    func capsLockChanged(notification: NSNotification) {
        guard preferences.showCapsLockIndicator, notification.object is Bool else { return }

        presentIndicator()
    }

    func presentIndicator() {
        hideTask?.cancel()
        if entrance.shouldAnimate(at: ProcessInfo.processInfo.systemUptime, duration: preferences.animationDuration) {
            runShowWindowAnimation()
        }
        scheduleHide()
    }
}

// MARK: - Configuration
private extension LanguageWindowController {

    func configureWindow() {
        guard screenRect != nil else {
            print("❌ No screen rect provided")
            return
        }
        let win = LanguageWindow(contentRect: .zero)
        win.setAccessibilityIdentifier("LanguageIndicatorWindow")
        window = win
    }

    func configureContentViewController() {
        let flagVC = LanguageViewController()
        window?.contentViewController = flagVC

        let cornerRadius: CGFloat = 16
        [window?.contentView, window?.contentView?.superview].forEach {
            $0?.wantsLayer = true
            $0?.layer?.cornerRadius = cornerRadius
        }
    }

    func addObservers() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(keyboardLayoutChanged),
            name: .keyboardLayoutChanged,
            object: nil
        )

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(capsLockChanged),
            name: .capsLockChanged,
            object: nil
        )
    }

    func observePreferencesChanges() {
        preferences.$opacity
            .dropFirst()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] newOpacity in
                self?.window?.alphaValue = CGFloat(newOpacity)
            }
            .store(in: &cancellables)
    }
}

// MARK: - Window Management
private extension LanguageWindowController {

    func updateWindowFrame() {
        guard
            let targetRect = screenRect,
            let window = window
        else {
            return
        }

        let newRect = positionCalculator.calculateWindowFrame(
            in: targetRect,
            position: preferences.displayPosition,
            size: preferences.windowSize
        )

        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.3
            context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            context.allowsImplicitAnimation = true
            window.animator().setFrame(newRect, display: true)
        }
    }

    func scheduleHide() {
        let nanoseconds = UInt64(preferences.indicatorHideDelay * 1_000_000_000)
        let animationNanoseconds = UInt64((preferences.animationDuration + 0.1) * 1_000_000_000)

        hideTask = Task { [weak self] in
            guard let self else { return }

            do {
                try await Task.sleep(nanoseconds: nanoseconds)
            } catch {
                return
            }

            entrance = IndicatorEntrance()
            runHideWindowAnimation()

            // After the animation finishes, remove the window from screen so it
            // disappears from the accessibility tree (needed for UI tests and to
            // prevent hover effects on invisible borderless windows).
            do {
                try await Task.sleep(nanoseconds: animationNanoseconds)
            } catch {
                return
            }

            if let window, window.isVisible { window.orderOut(nil) }
        }
    }
}

/// Update the contents immediately during an entrance. Replaying it from
/// frame zero for every rapid switch makes the flag look stuck or flicker.
struct IndicatorEntrance {
    private var endsAt: TimeInterval = 0

    mutating func shouldAnimate(at now: TimeInterval, duration: TimeInterval) -> Bool {
        guard now >= endsAt else { return false }
        endsAt = now + duration
        return true
    }
}

// MARK: - Animation Dispatch
private extension LanguageWindowController {

    func runShowWindowAnimation() {
        guard
            let window = window,
            let screenRect = screenRect
        else {
            return
        }

        animationCoordinator.animateIn(
            window: window,
            style: preferences.animationStyle,
            duration: preferences.animationDuration,
            screenRect: screenRect
        )
    }

    func runHideWindowAnimation() {
        guard
            let window = window,
            let screenRect = screenRect
        else {
            return
        }

        animationCoordinator.animateOut(
            window: window,
            style: preferences.animationStyle,
            duration: preferences.animationDuration,
            screenRect: screenRect
        )
    }
}
