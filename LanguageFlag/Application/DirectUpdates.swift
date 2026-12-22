#if DIRECT_DISTRIBUTION
import Sparkle
import SwiftUI

/// Only the Developer ID download links Sparkle. App Store and Homebrew manage their own updates.
@MainActor
final class DirectUpdates: NSObject, @preconcurrency SPUStandardUserDriverDelegate {
    static let shared = DirectUpdates()

    private(set) lazy var controller = SPUStandardUpdaterController(
        startingUpdater: false, updaterDelegate: nil, userDriverDelegate: self
    )
    private var pendingVersion: String?

    func start() {
        controller.startUpdater()
    }

    func addMenuItem(to menu: NSMenu) {
        let title = pendingVersion.map { "View Update \($0)…" } ?? "Check for Updates…"
        let item = menu.addItem(withTitle: title,
                                action: #selector(SPUStandardUpdaterController.checkForUpdates(_:)),
                                keyEquivalent: "")
        item.target = controller
        item.image = NSImage(systemSymbolName: "arrow.down.circle", accessibilityDescription: nil)
    }

    // Make background offers discoverable even when LanguageFlag has no Dock icon.
    var supportsGentleScheduledUpdateReminders: Bool { true }

    func standardUserDriverWillHandleShowingUpdate(
        _ handleShowingUpdate: Bool, forUpdate update: SUAppcastItem, state: SPUUserUpdateState
    ) {
        if !state.userInitiated { pendingVersion = update.displayVersionString }
    }

    func standardUserDriverDidReceiveUserAttention(forUpdate update: SUAppcastItem) {
        pendingVersion = nil
    }

    func standardUserDriverWillFinishUpdateSession() {
        pendingVersion = nil
    }
}

@MainActor
struct UpdatePreferences: View {
    private let updater = DirectUpdates.shared.controller.updater
    @State private var checks = false
    @State private var downloads = false

    var body: some View {
        PreferenceSection(title: "Updates") {
            PreferenceRow(title: "Check for updates automatically", detail: "Checks GitHub once a day.") {
                Toggle("Check for updates automatically", isOn: Binding(
                    get: { checks },
                    set: { updater.automaticallyChecksForUpdates = $0 }
                ))
                .accessibilityIdentifier("automaticUpdateChecks")
            }
            if checks {
                Divider()
                PreferenceRow(title: "Download and install updates") {
                    Toggle("Download and install updates", isOn: Binding(
                        get: { downloads },
                        set: { updater.automaticallyDownloadsUpdates = $0 }
                    ))
                    .accessibilityIdentifier("automaticUpdateDownloads")
                }
            }
        }
        .onReceive(updater.publisher(for: \.automaticallyChecksForUpdates)) { checks = $0 }
        .onReceive(updater.publisher(for: \.automaticallyDownloadsUpdates)) { downloads = $0 }
    }
}
#endif
