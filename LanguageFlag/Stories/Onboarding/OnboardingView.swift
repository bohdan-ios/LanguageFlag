import Carbon
import LaunchAtLogin
import SwiftUI

struct OnboardingView: View {

    let openPreferences: () -> Void
    let dismiss: () -> Void
    @State private var state: OnboardingState
    @State private var settingsUnavailable = false

    init(openPreferences: @escaping () -> Void, dismiss: @escaping () -> Void) {
        self.openPreferences = openPreferences
        self.dismiss = dismiss
        let current = TISCopyCurrentKeyboardInputSource().takeRetainedValue()
        _state = State(initialValue: OnboardingState(
            sourceID: current.id, name: current.name, hasMultipleLayouts: Self.hasMultipleLayouts()
        ))
    }

    private static func hasMultipleLayouts() -> Bool {
        let sources = TISCreateInputSourceList(nil, false).takeRetainedValue() as? [TISInputSource] ?? []
        return sources.lazy.filter {
            $0.isSelectable && $0.category == (kTISCategoryKeyboardInputSource as String)
        }.prefix(2).count == 2
    }

    private var instructions: String {
        switch state.step {
        case .addLayout:
            return "Add a second input source in Keyboard settings, then switch layouts to see your flag."
        case .trySwitch:
            return "Switch layouts with your usual shortcut. A flag will briefly appear at the bottom of your screen."
        case .success:
            return "Your flag stays in the menu bar. Click it to switch layouts or open Preferences."
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            Image(nsImage: NSImage(named: "AppIcon") ?? NSApp.applicationIconImage)
                .resizable().scaledToFit().frame(width: 84, height: 84)
                .accessibilityHidden(true)
            Text(state.step == .success ? "You’re all set!" : "Welcome to LanguageFlag")
                .font(.system(size: 24, weight: .bold))
                .padding(.top, 10)
                .accessibilityAddTraits(.isHeader)
            Text(instructions)
                .font(.system(size: 14)).foregroundStyle(.secondary)
                .multilineTextAlignment(.center).lineSpacing(3)
                .frame(height: 62)
            layoutCard.padding(.vertical, 12)
            LaunchAtLogin.Toggle("Launch at login")
                .toggleStyle(.checkbox)
                .padding(.vertical, 8)
            Divider().padding(.vertical, 14)
            actions
        }
        .padding(.horizontal, 30)
        .padding(.bottom, 22)
        .frame(width: 440)
        .fixedSize(horizontal: false, vertical: true)
        .onExitCommand(perform: dismiss)
        .onReceive(NotificationCenter.default.publisher(for: .keyboardLayoutChanged)) { notification in
            guard let layout = notification.object as? KeyboardLayoutNotification else { return }
            state.select(sourceID: layout.keyboardLayoutID, name: layout.keyboardLayout)
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            state.hasMultipleLayouts = Self.hasMultipleLayouts()
        }
        .onReceive(DistributedNotificationCenter.default().publisher(
            for: Notification.Name(kTISNotifyEnabledKeyboardInputSourcesChanged as String)
        )) { _ in
            state.hasMultipleLayouts = Self.hasMultipleLayouts()
        }
        .alert("Open Keyboard settings", isPresented: $settingsUnavailable) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Open Keyboard in System Settings or System Preferences and add an input source.")
        }
    }

    private var layoutCard: some View {
        HStack(spacing: 14) {
            Group {
                if let flag = LayoutImageContainer.shared.getImage(forID: state.sourceID, name: state.name) {
                    Image(nsImage: flag).resizable().scaledToFit()
                } else {
                    Image(systemName: "globe").font(.largeTitle)
                }
            }
            .frame(width: 52, height: 52)
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(state.step == .success ? "Layout switched" : "Current layout")
                    .foregroundStyle(.secondary)
                Text(state.name).font(.title3.weight(.semibold)).lineLimit(1).truncationMode(.middle)
            }
            Spacer()
            if state.step == .success {
                Image(systemName: "checkmark.circle.fill").font(.title).foregroundStyle(.green)
            } else {
                Image(systemName: "keyboard").font(.title2).foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 16)
        .frame(height: 76)
        .background(Color.accentColor.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
        .accessibilityElement(children: .combine)
    }

    private var actions: some View {
        HStack {
            if state.step == .addLayout {
                Button("Skip", action: dismiss)
                Spacer()
                Button("Open Keyboard Settings") {
                    guard
                        let url = URL(string: "x-apple.systempreferences:com.apple.preference.keyboard"),
                        NSWorkspace.shared.open(url)
                    else {
                        settingsUnavailable = true
                        return
                    }
                }
                .keyboardShortcut(.defaultAction)
            } else {
                if state.step == .success {
                    Button("Open Preferences…") {
                        dismiss()
                        openPreferences()
                    }
                } else {
                    Label("Find the flag in the menu bar", systemImage: "menubar.rectangle")
                        .font(.callout).foregroundStyle(.secondary)
                }
                Spacer()
                Button(state.step == .success ? "Done" : "Skip", action: dismiss)
                    .keyboardShortcut(.defaultAction)
            }
        }
        .controlSize(.large)
    }
}
