import Cocoa
import Carbon
import Combine

final class StatusBarManager: NSObject, NSMenuDelegate {

    // MARK: - Properties
    private let statusItem: NSStatusItem
    private let layoutImageContainer: LayoutImageContainer
    private let menuBuilder: StatusBarMenuBuilder
    private lazy var defaultIcon = createDefaultIcon(size: NSSize(width: 24, height: 24))
    private let soundManager: SoundManager
    private lazy var preferencesWindowController: PreferencesWindowController = {
        PreferencesWindowController(soundManager: soundManager)
    }()
    private let preferences = UserPreferences.shared
    #if FEATURE_ANALYTICS
    private let analytics = LayoutAnalytics.shared
    #endif
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Initialization
    init(
        soundManager: SoundManager,
        layoutImageContainer: LayoutImageContainer = LayoutImageContainer.shared,
        menuBuilder: StatusBarMenuBuilder = StatusBarMenuBuilder()
    ) {
        self.soundManager = soundManager
        self.layoutImageContainer = layoutImageContainer
        self.menuBuilder = menuBuilder
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        super.init()
        setupStatusBar()
        addObservers()
        observePreferencesChanges()
        #if FEATURE_ANALYTICS
        initializeAnalytics()
        #endif
    }

    // MARK: - Deinit
    deinit {
        NotificationCenter.default.removeObserver(self)
        cancellables.removeAll()
    }
}

// MARK: - Setup Methods
private extension StatusBarManager {

    /// Configures the status bar and initial menu.
    func setupStatusBar() {
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu

        let currentSource = TISCopyCurrentKeyboardInputSource().takeRetainedValue()
        let initialModel = KeyboardLayoutNotification(keyboardLayout: currentSource.name,
                                                      keyboardLayoutID: currentSource.id,
                                                      isCapsLockEnabled: false,
                                                      iconRef: currentSource.iconRef)
        updateStatusBarIcon(for: initialModel)
    }

    /// Subscribes to relevant notifications.
    func addObservers() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(keyboardLayoutChanged),
            name: .keyboardLayoutChanged,
            object: nil
        )
    }
}

// MARK: - Actions
private extension StatusBarManager {

    /// Handles keyboard layout change notifications.
    @objc
    func keyboardLayoutChanged(notification: NSNotification) {
        guard let model = notification.object as? KeyboardLayoutNotification else { return }

        updateStatusBarIcon(for: model)
        #if FEATURE_ANALYTICS
        analytics.startTracking(layout: model.keyboardLayout)
        #endif
    }
}

// MARK: - Menu Actions
extension StatusBarManager {

    @MainActor
    func menuNeedsUpdate(_ menu: NSMenu) {
        let current = TISCopyCurrentKeyboardInputSource().takeRetainedValue()
        let layouts = TISInputSource.selectableKeyboards().map { source in
            let id = source.id
            let name = source.name
            let image = layoutImageContainer.icon(forID: id, name: name, height: 18)
            return StatusBarMenuBuilder.Layout(id: id, name: name, image: image)
        }
        menuBuilder.update(
            menu,
            target: self,
            layouts: layouts,
            currentID: current.id,
            paused: preferences.indicatorPause.isActive()
        )
    }

    @objc
    func togglePause(_ sender: NSMenuItem) {
        preferences.indicatorPause.toggle()
    }

    /// Opens the preferences window.
    @objc
    func openPreferences() {
        preferencesWindowController.show()
    }

    /// Exits the application.
    @objc
    func exitApplication() {
        NSApplication.shared.terminate(self)
    }
}

// MARK: - Public Actions
extension StatusBarManager {

    /// Switches to a specific layout.
    @objc
    func switchToLayout(_ sender: NSMenuItem) {
        guard
            let id = sender.representedObject as? String,
            let source = TISInputSource.selectableKeyboards().first(where: { $0.id == id })
        else { return }
        TISSelectInputSource(source)
    }

    #if FEATURE_GROUPS
    /// Activates a layout group.
    @objc
    func activateGroup(_ sender: NSMenuItem) {
        guard let group = sender.representedObject as? LayoutGroup else { return }

        LayoutGroupManager.shared.activeGroup = group

        guard let first = group.layouts.first else { return }
        let sources = TISInputSource.selectableKeyboards()
        // Older groups store names. Never guess when two keyboards have the same label.
        if let source = sources.first(where: { $0.id == first }) {
            TISSelectInputSource(source)
        } else {
            let matches = sources.filter { $0.name == first }
            if matches.count == 1 { TISSelectInputSource(matches[0]) }
        }
    }
    #endif
}

// MARK: - Helper Methods
private extension StatusBarManager {

    func updateStatusBarIcon(for model: KeyboardLayoutNotification) {
        let image = layoutImageContainer.icon(forID: model.keyboardLayoutID, name: model.keyboardLayout, height: 24)
        guard let button = statusItem.button else { return }
        let icon = image ?? defaultIcon
        if button.image !== icon { button.image = icon }
        let title = preferences.showInMenuBar ? " \(model.keyboardLayout)" : ""
        if button.title != title { button.title = title }
        button.setAccessibilityLabel("LanguageFlag, \(model.keyboardLayout)")
    }

    func createDefaultIcon(size: NSSize) -> NSImage {
        NSImage(size: size, flipped: false) { rect in
            let emoji = "💂‍♀️" as NSString
            let fontSize = size.height * 0.75
            let font = NSFont.systemFont(ofSize: fontSize)
            let attributes: [NSAttributedString.Key: Any] = [.font: font]

            let stringSize = emoji.size(withAttributes: attributes)
            let point = NSPoint(
                x: rect.midX - stringSize.width / 2,
                y: rect.midY - stringSize.height / 2
            )

            emoji.draw(at: point, withAttributes: attributes)
            return true
        }
    }

    #if FEATURE_ANALYTICS
    func initializeAnalytics() {
        let currentLayout = TISCopyCurrentKeyboardInputSource().takeRetainedValue().name
        analytics.startTracking(layout: currentLayout)
    }
    #endif

    func observePreferencesChanges() {
        preferences.$showInMenuBar
            .dropFirst()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                let source = TISCopyCurrentKeyboardInputSource().takeRetainedValue()
                let model = KeyboardLayoutNotification(keyboardLayout: source.name,
                                                       keyboardLayoutID: source.id,
                                                       isCapsLockEnabled: false,
                                                       iconRef: source.iconRef)
                self?.updateStatusBarIcon(for: model)
            }
            .store(in: &cancellables)
    }
}
