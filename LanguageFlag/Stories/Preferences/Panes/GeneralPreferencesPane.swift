import SwiftUI
import LaunchAtLogin

struct GeneralPreferencesPane: View {
    @ObservedObject var preferences: UserPreferences
    let soundManager: SoundManager

    @State private var showResetConfirmation = false
    @State private var lastNonZeroVolume: Double = 0.7
    @State private var previewTask: Task<Void, Never>?

    var body: some View {
        PreferenceSection(title: "Indicator") {
            PreferenceRow(title: "Show indicator on Caps Lock change") {
                Toggle("Show indicator on Caps Lock change", isOn: $preferences.showCapsLockIndicator)
                    .accessibilityIdentifier("capsLockToggle")
                    .help("If Caps Lock switches input sources, hold it to turn Caps Lock on or off.")
            }
            Divider()
            PreferenceRow(title: "Ignore mouse clicks", detail: "Clicks go to the app underneath.") {
                Toggle("Ignore mouse clicks", isOn: $preferences.bypassClick)
                    .accessibilityIdentifier("bypassClickToggle")
            }
        }

        PreferenceSection(title: "System") {
            PreferenceRow(title: "Show layout name in menu bar") {
                Toggle("Show layout name in menu bar", isOn: $preferences.showInMenuBar)
                    .accessibilityIdentifier("menuBarToggle")
            }
            Divider()
            PreferenceRow(title: "Show flag in Dock") {
                Toggle("Show flag in Dock", isOn: $preferences.showDockIndicator)
                    .accessibilityIdentifier("dockIndicatorToggle")
            }
            Divider()
            PreferenceRow(title: "Launch at login") {
                LaunchAtLogin.Toggle()
                    .accessibilityIdentifier("launchAtLoginToggle")
            }
        }

        PreferenceSection(title: "Sound") {
            PreferenceRow(title: "Play sound on layout change") {
                Toggle("Play sound on layout change", isOn: $preferences.playSoundOnSwitch)
                    .accessibilityIdentifier("playSoundToggle")
                    .onChange(of: preferences.playSoundOnSwitch) { enabled in
                        if enabled { previewSound() }
                    }
            }
            if preferences.playSoundOnSwitch {
                Divider()
                soundControls
            }
        }
        .onDisappear { previewTask?.cancel() }

        #if DIRECT_DISTRIBUTION
        UpdatePreferences()
        #endif

        HStack {
            #if FEATURE_RECALCULATE_FRAMES
            Button("Recalculate Window Frames") {
                NotificationCenter.default.post(name: .recalculateWindowFrames, object: nil)
            }
            #endif
            Spacer()
            Button("Reset to Defaults…") { showResetConfirmation = true }
                .confirmationDialog("Reset LanguageFlag settings to their defaults?",
                                    isPresented: $showResetConfirmation, titleVisibility: .visible) {
                    Button("Reset", role: .destructive) { preferences.resetToDefaults() }
                    Button("Cancel", role: .cancel) {}
                } message: {
                    Text("Custom images and your login preference will stay as they are.")
                }
        }
    }

    private var soundControls: some View {
        HStack(spacing: 8) {
            Picker("Sound", selection: $preferences.selectedSoundEffect) {
                ForEach(SoundEffect.allCases, id: \.self) { effect in
                    Text(effect.displayName).tag(effect)
                }
            }
            .labelsHidden()
            .frame(width: 116, alignment: .leading)
            .onChange(of: preferences.selectedSoundEffect) { _ in previewSound() }

            Button(action: previewSound) { Image(systemName: "play.circle.fill") }
                .buttonStyle(.borderless)
                .help("Preview sound")
                .accessibilityLabel("Preview sound")
                .disabled(preferences.soundVolume == 0)

            Divider().frame(height: 18)

            Button {
                if preferences.soundVolume > 0 {
                    lastNonZeroVolume = preferences.soundVolume
                    preferences.soundVolume = 0
                } else {
                    preferences.soundVolume = lastNonZeroVolume
                }
            } label: {
                Image(systemName: preferences.soundVolume == 0 ? "speaker.slash.fill" : "speaker.wave.2.fill")
                    .frame(width: 19)
            }
            .buttonStyle(.borderless)
            .help(preferences.soundVolume == 0 ? "Unmute" : "Mute")
            .accessibilityLabel(preferences.soundVolume == 0 ? "Unmute" : "Mute")

            Slider(value: $preferences.soundVolume, in: 0...1, step: 0.05)
                .accessibilityLabel("Sound volume")
                .accessibilityValue(volume)
                .help("Volume relative to your Mac’s output volume")
                .onChange(of: preferences.soundVolume) { value in
                    previewTask?.cancel()
                    guard value > 0 else { return }
                    lastNonZeroVolume = value
                    previewTask = Task { @MainActor in
                        try? await Task.sleep(nanoseconds: 150_000_000)
                        guard !Task.isCancelled else { return }
                        previewSound()
                    }
                }
                .onDisappear { previewTask?.cancel() }

            Text(volume)
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .frame(width: 38, alignment: .trailing)
        }
        .padding(.vertical, 10)
    }

    private var volume: String {
        preferences.soundVolume.formatted(.percent.precision(.fractionLength(0)))
    }

    private func previewSound() {
        guard preferences.playSoundOnSwitch else { return }
        soundManager.previewSound(preferences.selectedSoundEffect)
    }
}
