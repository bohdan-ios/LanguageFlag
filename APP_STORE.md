# LanguageFlag on the Mac App Store

## macOS 1.5 (2)

Archived December 18, 2026 as a replacement for build 1, which App Review rejected automatically because the unused `MaterialView` dependency referenced private Core Animation APIs. Build 2 removes that dependency and has been checked for `CABackdropLayer`, `CAFilter`, `_kCAFilterColorBrightness`, `_kCAFilterColorSaturate` and `_kCAFilterGaussianBlur`; none are present in the app or its login helper.

The four 2560 × 1600 RGB screenshots in `AppStore/Screenshots/en-US/` use the native preferences views and a real desktop example with English and Ukrainian input sources. The General screenshot also shows the Ukrainian layout indicator.

The replacement archive is ready for validation and upload. The release remains configured for manual release after approval. [Open the previous review submission in App Store Connect](https://appstoreconnect.apple.com/apps/6446067035/distribution/reviewsubmissions/details/73263baf-b2b1-4c32-9f11-32b621652dd6).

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

The app observes input source changes and checks modifier state for Caps Lock. It does not record typed text. Launch at login is optional.

## Checklist for future releases

1. Check [Apple Developer membership](https://developer.apple.com/account/) and any pending agreements. Confirm the existing bundle ID is available to the intended team. Reuse the existing App Store Connect record if there is one. Otherwise register the explicit ID and [create a macOS record](https://appstoreconnect.apple.com/apps).
2. Add the Apple Account in Xcode settings. On the LanguageFlag application target, choose the paid team under Signing & Capabilities and enable automatic signing. Check Release for any remaining explicit local signing identity overrides. Keep App Sandbox enabled. Use a separate Mac App Store distribution path from the GitHub and Homebrew ZIP workflow in DEPLOY.md.
3. Verify the version and build in the app Info.plist. Increment the build for subsequent uploads. Archive the LanguageFlag scheme in Release. Inspect the privacy report, sandbox entitlements and nested login helper. Use Organizer → Validate App, then Distribute App → App Store Connect → Upload.
4. Test the uploaded build on a clean Mac or via TestFlight. Check input switching, Caps Lock, custom images, launch at login, both About links and quitting. Confirm that the production build and dependencies transmit no user data before choosing “Data Not Collected” in App Privacy.
5. Add screenshots of the real app, for example a layout switch, Appearance and Custom Images. Complete the age rating, content rights, copyright, export compliance, pricing, territories and review contact details. Resolve trader status if distributing in the EU.
6. Choose the processed build, review release timing, then use Add for Review and Submit for Review. A Git tag triggers the separate GitHub release workflow and is unnecessary for App Store submission.

[App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/) · [Screenshot specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/) · [App Privacy](https://developer.apple.com/app-store/app-privacy-details/)
