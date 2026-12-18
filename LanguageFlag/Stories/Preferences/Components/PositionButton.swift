import SwiftUI

struct PositionButton: View {
    let position: DisplayPosition
    let selected: Bool
    let action: () -> Void

    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            Circle()
                .fill(.white.opacity(hovering ? 1 : 0.82))
                .frame(width: 8, height: 8)
                .shadow(color: .black.opacity(0.25), radius: 2, y: 1)
                .overlay(Circle().stroke(.white.opacity(hovering ? 0.9 : 0.38)).padding(-4))
                .scaleEffect(hovering ? 1.25 : 1)
                .opacity(selected ? 0 : 1)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .help(position.description)
        .accessibilityLabel(position.description)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier("position_\(position.rawValue)")
    }
}
