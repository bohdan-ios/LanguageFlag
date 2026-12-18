import SwiftUI

struct AboutPreferencesPane: View {
    private var version: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "—"
        let build = info?["CFBundleVersion"] as? String ?? "—"
        return "Version \(version) (\(build))"
    }

    var body: some View {
        VStack(spacing: 0) {
            OrbitingFlagIcon()
            Text("LanguageFlag").font(.largeTitle.bold()).padding(.top, 10)
            Text(version).foregroundStyle(.secondary).padding(.top, 4)
                .textSelection(.enabled)

            Text("See your keyboard layout every time you switch.")
                .padding(.top, 18)

            HStack(spacing: 20) {
                link("Website", "https://languageflag.bohdanios.com/")
                link("Support", "https://bohdanios.com/languageflag/support/")
                link("Privacy Policy", "https://bohdanios.com/languageflag/privacy/")
                link("Source Code", "https://github.com/bohdan-ios/LanguageFlag")
            }
            .padding(.top, 24)

            Text("© \(String(Calendar.current.component(.year, from: Date()))) Bohdan Bochkovskyi")
                .font(.callout)
                .foregroundStyle(.secondary)
                .padding(.top, 28)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private func link(_ title: String, _ url: String) -> some View {
        if let destination = URL(string: url) {
            Link(title, destination: destination)
        }
    }
}

private struct OrbitingFlagIcon: View {
    private static let flags = ["🇺🇸", "🇫🇷", "🇩🇪", "🇯🇵", "🇰🇷", "🇺🇦", "🇪🇸", "🇧🇷"]

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.controlActiveState) private var activeState
    @State private var hovering = false
    @State private var rotation = 0.0

    var body: some View {
        ZStack {
            orbit
            Button {
                withAnimation(.spring(response: 0.6, dampingFraction: 0.65)) {
                    rotation += 360
                }
            } label: {
                Image(nsImage: NSImage(named: "AppIcon") ?? NSApp.applicationIconImage)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 112, height: 112)
                    .shadow(color: .black.opacity(0.15), radius: 7, y: 4)
                    .rotation3DEffect(.degrees(reduceMotion ? 0 : rotation), axis: (x: 0, y: 1, z: 0))
                    .scaleEffect(hovering && !reduceMotion ? 1.08 : 1)
                    .background {
                        Circle()
                            .fill(Color.accentColor.opacity(hovering && !reduceMotion ? 0.25 : 0.12))
                            .blur(radius: 14)
                    }
                    .animation(reduceMotion ? nil : .spring(response: 0.4, dampingFraction: 0.7), value: hovering)
            }
            .buttonStyle(.plain)
            .onHover { hovering = $0 }
            .disabled(reduceMotion)
            .accessibilityLabel("Spin LanguageFlag icon")
            .accessibilityHidden(reduceMotion)
        }
        .frame(width: 200, height: 200)
    }

    private var orbit: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion || activeState == .inactive)) { timeline in
            let seconds = timeline.date.timeIntervalSinceReferenceDate
            let turns = reduceMotion ? 0 : seconds.truncatingRemainder(dividingBy: 30) / 30
            Canvas { context, size in
                let radius: CGFloat = 82
                context.opacity = 0.85
                for (index, flag) in Self.flags.enumerated() {
                    let angle = 2 * Double.pi * (turns + Double(index) / Double(Self.flags.count))
                    let point = CGPoint(x: size.width / 2 + radius * cos(angle),
                                        y: size.height / 2 + radius * sin(angle))
                    context.draw(Text(flag).font(.system(size: 20)), at: point)
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
