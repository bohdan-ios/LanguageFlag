import AppKit
import Testing
@testable import LanguageFlag

@Suite("Layout switch sounds")
struct SoundEffectTests {
    @Test("First launch and reset use Click 2, with sound off")
    func defaultSound() {
        let settings = UserPreferences(defaults: MockUserDefaults())
        #expect(settings.selectedSoundEffect == .click2)
        #expect(!settings.playSoundOnSwitch)
        settings.selectedSoundEffect = .blip
        settings.playSoundOnSwitch = true
        settings.resetToDefaults()
        #expect(settings.selectedSoundEffect == .click2)
        #expect(!settings.playSoundOnSwitch)
    }

    @Test("An unreadable preference falls back to Click 2")
    func invalidSound() {
        let defaults = MockUserDefaults()
        defaults.set(Data("unknown".utf8), forKey: "selectedSoundEffect")
        #expect(UserPreferences(defaults: defaults).selectedSoundEffect == .click2)
    }

    @Test("Every explicit choice survives relaunch", arguments: SoundEffect.allCases)
    func roundTrip(_ sound: SoundEffect) {
        let defaults = MockUserDefaults()
        let settings = UserPreferences(defaults: defaults)
        settings.selectedSoundEffect = sound
        #expect(UserPreferences(defaults: defaults).selectedSoundEffect == sound)
    }

    @Test("All sounds load with the playback API", arguments: SoundEffect.allCases)
    @MainActor
    func loadResource(_ effect: SoundEffect) throws {
        let url = try #require(Bundle.main.url(forResource: effect.rawValue, withExtension: "wav"))
        let sound = try #require(NSSound(contentsOf: url, byReference: false))
        #expect(sound.duration > 0)
    }
}
