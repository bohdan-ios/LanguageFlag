# LanguageFlag on the Mac App Store

## macOS 1.6 (9)

[Submitted to App Review](https://appstoreconnect.apple.com/apps/6446067035/distribution/reviewsubmissions/details/9a34dd52-50a8-4c0e-9015-031a66915c08) on December 18, 2026, replacing 1.5 (2). App Store Connect showed **Waiting for Review** after submission. Release is manual after approval.

The universal archive includes a privacy manifest for local preferences (`CA92.1`) and elapsed time used for Caps Lock confirmation and animation timing (`35F9.1`). The app and login helper were checked for the five private API references reported for 1.5 (1). No references to `CABackdropLayer`, `CAFilter`, `_kCAFilterColorBrightness`, `_kCAFilterColorSaturate` or `_kCAFilterGaussianBlur` were found.

Xcode reported that the prebuilt LaunchAtLoginHelper was missing its dSYM. App Store Connect processed the build and accepted it for review. Crash reports for the helper may lack symbol names.

The four 2560 × 1600 RGB screenshots in `AppStore/Screenshots/en-US/` appear in this order in the store.

1. Desktop with the English (ABC) indicator
2. Custom Images with five example input sources
3. General with the Ukrainian indicator at the bottom center
4. Appearance with the French indicator in the center and Swing selected

## Store listing · English (U.S.)

| App Store Connect field | Suggested value |
| --- | --- |
| Platform | macOS |
| Name | LanguageFlag |
| Subtitle | Keyboard layout indicator |
| Category | Utilities |
| Bundle ID | `com.localmaster.languageflag` |
| SKU | `localmaster.languageflag` |
| Privacy Policy URL | https://bohdanios.com/languageflag/privacy/ |
| Support URL | https://bohdanios.com/languageflag/support/ |
| Marketing URL | https://languageflag.bohdanios.com/ |
| Keywords | keyboard,layout,input,source,switcher,flag,menu bar,caps lock,multilingual,typing,indicator |
| License agreement | Apple Standard EULA |

### Description

See which keyboard layout is active before you start typing. LanguageFlag shows a flag in the Mac menu bar and briefly displays an indicator when you switch input sources.

- Switch between your enabled keyboard layouts from the menu bar.
- Adjust the indicator’s position, opacity, animation and display time.
- Choose custom images to tell similar layouts apart.
- Turn on a sound for layout changes or a visual cue for Caps Lock.
- Start LanguageFlag at login if you want it available every time you use your Mac.

LanguageFlag works offline and requires no account. Your preferences and custom images stay on your Mac.

### App Review notes

LanguageFlag is a menu bar utility. On launch, look for the flag in the menu bar. There is no main window or Dock icon by default. No sign-in is required.

Enable two input sources in macOS Keyboard settings, such as U.S. and Ukrainian. Switch between them using the macOS input menu. The flag should change and a temporary indicator should appear. Click the flag and open Preferences to change the appearance or select a custom image. Privacy Policy and Support are in Preferences → About.

The Caps Lock indicator is off by default. To test it, enable “Show indicator on Caps Lock change” in Preferences → General and toggle Caps Lock. If Caps Lock switches input sources, hold the key to change the lock state. The app checks the macOS modifier state locally. It does not record typed text. Launch at login is optional.

## Checklist for future releases

1. Check [Apple Developer membership](https://developer.apple.com/account/) and any pending agreements. Confirm the existing bundle ID is available to the intended team. Reuse the existing App Store Connect record if there is one. Otherwise register the explicit ID and [create a macOS record](https://appstoreconnect.apple.com/apps).
2. Add the Apple Account in Xcode settings. On the LanguageFlag application target, choose the paid team under Signing & Capabilities and enable automatic signing. Check Release for any remaining explicit local signing identity overrides. Keep App Sandbox enabled. Use a separate Mac App Store distribution path from the GitHub and Homebrew ZIP workflow in DEPLOY.md.
3. Verify the version and build in the app Info.plist. Increment the build for subsequent uploads. Archive the LanguageFlag scheme in Release. Inspect the privacy report, sandbox entitlements and nested login helper. Use Organizer → Validate App, then Distribute App → App Store Connect → Upload.
4. Test the uploaded build on a clean Mac or via TestFlight. Check input switching, Caps Lock, custom images, launch at login, both About links and quitting. Confirm that the production build and dependencies transmit no user data before choosing “Data Not Collected” in App Privacy.
5. Add screenshots of the real app, for example a layout switch, Appearance and Custom Images. Complete the age rating, content rights, copyright, export compliance, pricing, territories and review contact details. Resolve trader status if distributing in the EU.
6. Choose the processed build, review release timing, then use Add for Review and Submit for Review. A Git tag triggers the separate GitHub release workflow and is unnecessary for App Store submission.

[App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/) · [Screenshot specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/) · [App Privacy](https://developer.apple.com/app-store/app-privacy-details/)
