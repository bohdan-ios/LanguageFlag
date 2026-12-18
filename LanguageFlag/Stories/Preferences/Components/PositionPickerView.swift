import SwiftUI

struct PositionPickerView: View {
    @ObservedObject var preferences: UserPreferences
    let layout: CustomImagesViewModel.LayoutEntry?
    let replay: Int

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let scale = size.width / 960
            let screen = CGRect(x: 0, y: 0, width: 960, height: size.height / max(scale, 0.01))
            let calculator = WindowPositionCalculator()
            let frame = calculator.calculateWindowFrame(in: screen, position: preferences.displayPosition,
                                                        size: preferences.windowSize)
            let direction = calculator.slideDirection(for: frame, in: screen)
            let distance = calculator.maxSlideDistance(for: direction, windowFrame: frame, screenRect: screen)
            ZStack {
                PreviewWallpaper()
                if let layout {
                    IndicatorPreview(
                        layout: layout, scale: scale, size: preferences.windowSize,
                        position: preferences.displayPosition, direction: direction, distance: distance * scale,
                        style: preferences.animationStyle, duration: preferences.animationDuration,
                        timeOnScreen: preferences.displayDuration,
                        restartOnLayoutChange: preferences.resetAnimationOnChange,
                        replay: replay, reduceMotion: reduceMotion
                    )
                    .frame(width: frame.width * scale, height: frame.height * scale)
                    .opacity(preferences.opacity)
                    .shadow(color: .black.opacity(0.22), radius: 5, y: 2)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                    .position(x: frame.midX * scale, y: size.height - frame.midY * scale)
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.18), value: preferences.displayPosition)
                }
                ForEach(Array(DisplayPosition.allCases.enumerated()), id: \.element) { index, position in
                    PositionButton(position: position, selected: position == preferences.displayPosition) {
                        select(position)
                    }
                    .frame(width: size.width / 3, height: size.height / 3)
                    .position(x: (CGFloat(index % 3) + 0.5) * size.width / 3,
                              y: (CGFloat(index / 3) + 0.5) * size.height / 3)
                }
            }
            .simultaneousGesture(DragGesture(minimumDistance: 4).onChanged { drag in
                guard size.width > 0, size.height > 0 else { return }
                let col = min(2, max(0, Int(drag.location.x * 3 / size.width)))
                let row = min(2, max(0, Int(drag.location.y * 3 / size.height)))
                select(DisplayPosition.allCases[row * 3 + col])
            })
        }
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(.primary.opacity(0.1))
                .allowsHitTesting(false)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Indicator position")
        .accessibilityValue(preferences.displayPosition.description)
    }

    private func select(_ position: DisplayPosition) {
        if preferences.displayPosition != position { preferences.displayPosition = position }
    }
}

/// A small, static desktop backdrop. Its curves stay proportional when the window resizes.
private struct PreviewWallpaper: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .linearGradient(
                Gradient(colors: [Color(red: 0.33, green: 0.55, blue: 0.9),
                                  Color(red: 0.49, green: 0.81, blue: 0.91),
                                  Color(red: 0.97, green: 0.83, blue: 0.78)]),
                startPoint: .zero, endPoint: CGPoint(x: w * 0.82, y: h * 0.62)))
            func ridge(_ left: CGFloat, _ right: CGFloat, _ curve: CGFloat, _ colors: [Color]) {
                var path = Path()
                path.move(to: CGPoint(x: 0, y: h * left))
                path.addCurve(to: CGPoint(x: w, y: h * right),
                              control1: CGPoint(x: w * 0.42, y: h * (left + curve)),
                              control2: CGPoint(x: w * 0.61, y: h * (right - curve)))
                path.addLine(to: CGPoint(x: w, y: h))
                path.addLine(to: CGPoint(x: 0, y: h))
                path.closeSubpath()
                context.fill(path, with: .linearGradient(Gradient(colors: colors),
                                                        startPoint: CGPoint(x: 0, y: h * left),
                                                        endPoint: CGPoint(x: w, y: h * right)))
            }
            ridge(0.38, 0.64, 0.08, [Color(red: 0.27, green: 0.48, blue: 0.84),
                                     Color(red: 0.69, green: 0.67, blue: 0.92)])
            ridge(0.82, 0.37, -0.04, [Color(red: 0.23, green: 0.68, blue: 0.87),
                                      Color(red: 0.19, green: 0.35, blue: 0.75)])
            ridge(0.63, 0.94, 0.04, [Color(red: 0.08, green: 0.26, blue: 0.56),
                                     Color(red: 0.22, green: 0.52, blue: 0.8)])
            ridge(1, 0.72, -0.16, [Color(red: 0.18, green: 0.41, blue: 0.74),
                                    Color(red: 0.12, green: 0.18, blue: 0.46)])
        }
        .brightness(scheme == .dark ? -0.14 : 0)
        .accessibilityHidden(true)
    }
}
