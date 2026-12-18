import SwiftUI

struct AppearancePreferencesPane: View {
    @ObservedObject var preferences: UserPreferences

    var body: some View {
        PreferenceSection(title: "Animation") {
            PreferenceRow(title: "Effect") {
                Picker("Effect", selection: $preferences.animationStyle) {
                    effects("Basic", [.fade, .slide, .scale, .blur])
                    effects("Motion", [.flip, .bounce, .rotate, .swing, .elastic])
                    effects("Special", [.pixelate, .hologram, .energyPortal, .digitalMaterialize,
                                        .liquidRipple, .inkDiffusion, .vhsGlitch])
                }
                .pickerStyle(.menu)
                .frame(width: 185, alignment: .trailing)
                .accessibilityIdentifier("animationStylePicker")
            }
            Divider()
            valueSlider("Animation duration", id: "animation_duration",
                        value: $preferences.animationDuration, range: 0.1...1, step: 0.1)
            Divider()
            let isSwing = preferences.animationStyle == .swing
            let replayTitle = isSwing ? "Swing again after settling" : "Restart on layout change"
            PreferenceRow(title: replayTitle,
                          detail: isSwing ? "A new layout gives the visible flag a gentle swing." : "Replay even while the indicator is visible.") {
                Toggle(replayTitle, isOn: $preferences.resetAnimationOnChange)
                    .accessibilityIdentifier("reset_animation_toggle")
            }
        }

        PreferenceSection(title: "Visibility") {
            valueSlider("Time on screen", id: "display_duration",
                        value: $preferences.displayDuration, range: 0.5...5, step: 0.5)
            Divider()
            valueSlider("Opacity", id: "opacity", value: $preferences.opacity,
                        range: 0.5...1, step: 0.05, isPercent: true)
        }
    }

    private func effects(_ title: String, _ styles: [AnimationStyle]) -> some View {
        Section(header: Text(title)) {
            ForEach(styles, id: \.self) { style in
                Text(style.description).tag(style)
            }
        }
    }

    private func valueSlider(_ title: String, id: String, value: Binding<Double>,
                             range: ClosedRange<Double>, step: Double, isPercent: Bool = false) -> some View {
        let formatted = isPercent
            ? value.wrappedValue.formatted(.percent.precision(.fractionLength(0)))
            : value.wrappedValue.formatted(.number.precision(.fractionLength(1))) + " s"
        return VStack(spacing: 6) {
            HStack {
                Text(title)
                Spacer()
                Text(formatted)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier(id + "_value")
            }
            Slider(value: value, in: range, step: step)
                .accessibilityLabel(title)
                .accessibilityValue(formatted)
                .accessibilityIdentifier(id + "_slider")
        }
        .padding(.vertical, 12)
    }
}
