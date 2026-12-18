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
    private var entrance: IndicatorEntrance?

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
        guard notification.object is KeyboardLayoutNotification else { return }
        presentIndicator(restart: preferences.resetAnimationOnChange)
    }

    @objc
    func capsLockChanged(notification: NSNotification) {
        guard preferences.showCapsLockIndicator, notification.object is Bool else { return }
        presentIndicator(restart: false)
    }

    func presentIndicator(restart: Bool) {
        guard let window, let screenRect else { return }
        hideTask?.cancel()
        let now = ProcessInfo.processInfo.systemUptime
        // LanguageViewController updates the flag and label on every change.
        // Only an actual entrance should advance the animation deadline.
        if let entrance, !entrance.shouldRestart(at: now, enabled: restart) {
            scheduleHide(for: entrance, at: now)
            return
        }
        let effect = IndicatorEntrance(style: preferences.animationStyle,
                                       duration: preferences.animationDuration, at: now)
        entrance = effect
        animationCoordinator.animateIn(window: window, style: effect.style,
                                       duration: effect.duration, screenRect: screenRect)
        scheduleHide(for: effect, at: now)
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

    func scheduleHide(for effect: IndicatorEntrance, at now: TimeInterval) {
        let delay = effect.hideDelay(at: now, displayDuration: preferences.displayDuration)
        hideTask = Task { [weak self] in
            do {
                try await Task.sleep(nanoseconds: UInt64(delay * 1e9))
                guard !Task.isCancelled, let self, let window = self.window,
                      let screenRect = self.screenRect else { return }
                self.entrance = nil
                self.animationCoordinator.animateOut(window: window, style: effect.style,
                                                     duration: effect.duration, screenRect: screenRect)

                // Some effects only lower opacity. Remove the transparent window
                // unless a subsequent event has already cancelled this task.
                try await Task.sleep(nanoseconds: UInt64((effect.duration + 0.1) * 1e9))
                if !Task.isCancelled, window.isVisible { window.orderOut(nil) }
            } catch { return }
        }
    }
}

/// Keep the entrance and exit paired even if preferences change while visible.
struct IndicatorEntrance {
    let style: AnimationStyle
    let duration: TimeInterval
    private let endsAt: TimeInterval

    init(style: AnimationStyle, duration: TimeInterval, at now: TimeInterval) {
        self.style = style
        self.duration = duration
        endsAt = now + duration
    }

    func shouldRestart(at now: TimeInterval, enabled: Bool) -> Bool {
        enabled && now >= endsAt
    }

    func hideDelay(at now: TimeInterval, displayDuration: TimeInterval) -> TimeInterval {
        // A long entrance must finish, but changing just the flag should only
        // renew the configured time on screen.
        max(displayDuration, endsAt - now + 0.1)
    }
}
