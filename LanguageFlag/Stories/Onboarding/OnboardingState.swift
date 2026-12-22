import Foundation

struct OnboardingState {

    static let welcomeKey = "hasShownWelcome"

    enum Step {

        case addLayout, trySwitch, success
    }

    /// The old app wrote its window restoration preference on every launch.
    /// Check the app's persistent domain only, before writing that key again.
    static func shouldShow(in preferences: [String: Any], arguments: [String] = []) -> Bool {
        if arguments.contains("-showOnboarding") { return true }
        return preferences[welcomeKey] == nil && preferences["NSQuitAlwaysKeepsWindows"] == nil
    }

    private(set) var sourceID: String
    private(set) var name: String
    var hasMultipleLayouts: Bool
    private var switched = false

    init(sourceID: String, name: String, hasMultipleLayouts: Bool) {
        self.sourceID = sourceID
        self.name = name
        self.hasMultipleLayouts = hasMultipleLayouts
    }

    var step: Step {
        if switched { return .success }
        return hasMultipleLayouts ? .trySwitch : .addLayout
    }

    mutating func select(sourceID: String, name: String) {
        // macOS can repeat the initial source, even if the language didn't change.
        guard !sourceID.isEmpty || !name.isEmpty else { return }
        if self.sourceID.isEmpty || sourceID.isEmpty {
            switched = switched || (!self.name.isEmpty && !name.isEmpty && self.name != name)
        } else {
            switched = switched || self.sourceID != sourceID
        }
        self.sourceID = sourceID
        self.name = name
    }
}
