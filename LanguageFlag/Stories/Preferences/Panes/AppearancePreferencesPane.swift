import SwiftUI

struct AppearancePreferencesPane: View {

    @ObservedObject var preferences: UserPreferences
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        PreferenceSection(title: "Animation") {
            let motionHint = reduceMotion ? "Reduce Motion is on. The indicator uses a short fade." : nil
            PreferenceRow(title: "Effect", detail: motionHint) {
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
            let replayTitle = "Restart on layout change"
            let replayDetail = preferences.resetAnimationOnChange
                ? "Replay only if the current animation has finished."
                : "While visible, only the flag and name change."
            PreferenceRow(title: replayTitle, detail: replayDetail) {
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
