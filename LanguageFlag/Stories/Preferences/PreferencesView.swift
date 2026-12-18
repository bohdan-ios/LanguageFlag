import SwiftUI

struct PreferencesView: View {
    static let minimumSize = NSSize(width: 750, height: 470)
    static let defaultSize = NSSize(width: 818, height: 525)

    let soundManager: SoundManager
    let preferences: UserPreferences

    @State private var selectedPane: PreferencePane
    @StateObject private var images = CustomImagesViewModel()

    init(soundManager: SoundManager, preferences: UserPreferences = .shared, selectedPane: PreferencePane = .general) {
        self.soundManager = soundManager
        self.preferences = preferences
        _selectedPane = State(initialValue: selectedPane)
    }

    var body: some View {
        VStack(spacing: 0) {
            Picker("Preferences", selection: $selectedPane) {
                ForEach(PreferencePane.availableCases) { pane in
                    Label(pane.rawValue, systemImage: pane.icon)
                        .labelStyle(.titleAndIcon)
                        .tag(pane)
                }
            }
            .labelsHidden()
            .pickerStyle(.segmented)
            .fixedSize()
            .accessibilityIdentifier("preferencesTabs")
            .padding(.vertical, 13)
            Divider()
            paneContent(for: selectedPane)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.primary.opacity(0.035))
        }
        .background(Color(nsColor: .windowBackgroundColor))
        .frame(minWidth: Self.minimumSize.width, idealWidth: Self.defaultSize.width,
               minHeight: Self.minimumSize.height, idealHeight: Self.defaultSize.height)
        .onAppear { images.loadLayouts() }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { event in
            guard let window = event.object as? NSWindow,
                  window.windowController is PreferencesWindowController else { return }
            images.loadLayouts()
        }
    }

    @ViewBuilder
    private func paneContent(for pane: PreferencePane) -> some View {
        switch pane {
        case .general:
            IndicatorSettings(preferences: preferences, images: images) {
                GeneralPreferencesPane(preferences: preferences, soundManager: soundManager)
            }
        case .appearance:
            IndicatorSettings(preferences: preferences, images: images) {
                AppearancePreferencesPane(preferences: preferences)
            }
        case .customImages:
            CustomImagesPreferencesPane(viewModel: images)

        case .shortcuts:
            #if FEATURE_SHORTCUTS
            ShortcutsPreferencesPane(showShortcuts: Binding(
                get: { preferences.showShortcuts },
                set: { preferences.showShortcuts = $0 }
            ))
            #else
            EmptyView()
            #endif

        case .analytics:
            #if FEATURE_ANALYTICS
            AnalyticsPreferencesPane()
            #else
            EmptyView()
            #endif

        case .groups:
            #if FEATURE_GROUPS
            GroupsPreferencesPane()
            #else
            EmptyView()
            #endif

        case .about:
            AboutPreferencesPane()
        }
    }
}

// MARK: - Preview
struct PreferencesView_Previews: PreviewProvider {

    static var previews: some View {
        PreferencesView(soundManager: SoundManager())
    }
}
