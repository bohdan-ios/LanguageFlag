# Shipping LanguageFlag

## Distribution channels

| Install | Update path |
| --- | --- |
| Website or GitHub `LanguageFlag.zip` | Sparkle reads the signed [stable feed](https://github.com/bohdan-ios/LanguageFlag/releases/latest/download/appcast.xml). Each entry points to a particular release's ZIP. |
| Homebrew `LanguageFlag-<version>.zip` | `brew upgrade --cask languageflag` |
| Mac App Store | The standard Xcode archive and App Store Connect. See [APP_STORE.md](APP_STORE.md). |

Only the direct package defines `DIRECT_DISTRIBUTION`. Its generated Info.plist and sandbox exceptions, Sparkle framework, XPC services and license are isolated from the other builds. A stock Xcode build has no updater. Users of direct downloads through 1.6 must install the first Sparkle-enabled version manually.

## Test the packages

On a Mac with Xcode selected, from the repository root run

```sh
python3 Distribution/package.py --test
```

This is the same check used by CI. It archives the Release scheme twice, checks signing and channel isolation, then signs a temporary feed and ZIP with an ephemeral key. Verification must fail after modifying each file. The temporary directory is removed on exit. No Developer ID, Keychain key, notarization or upload is needed.

## Prepare a stable release

1. Increase both `CFBundleShortVersionString` and the integer `CFBundleVersion` in `LanguageFlag/Supporting files/Info.plist`. Keep the target's marketing version in sync. Sparkle compares build numbers across versions. The first release after 1.6 (9) needs a build number greater than 9.
2. Commit and push the release commit, then check GitHub Actions. Use a Mac with Xcode, the team's Developer ID Application identity and private key, a stored notarytool Keychain profile, and GitHub CLI write access to `bohdan-ios/LanguageFlag`.
3. Run the following with your local identity and profile names.

```sh
security find-identity -v -p codesigning
export DEVELOPER_ID='Developer ID Application: Your Name (28VBPU4C4V)'
export NOTARY_PROFILE='your-notarytool-profile'
python3 Distribution/package.py --draft
```

The script builds a clean copy of HEAD. On the first release, Sparkle creates or reuses a signing key in the login Keychain under account `com.localmaster.languageflag`. Allow the Keychain prompt. Keep an encrypted backup of the key using [Sparkle's key management instructions](https://sparkle-project.org/documentation/). Do not commit or upload private keys. Later builds verify the previous feed before using this key. If verification fails, restore the original key.

The packager signs nested code, notarizes and staples both applications, then signs the **final** direct ZIP and appcast. It uploads all three files together as a GitHub draft. A bare tag push no longer publishes binaries.

4. Inspect the draft and its release notes. Confirm that both applications launch from Applications on a test Mac. Check the direct menu for **Check for Updates…** and General preferences for **Updates**. Homebrew and App Store builds must omit both. Keep only a single copy installed per test account.
5. Publish the draft as the latest stable GitHub release. Leave all three assets unchanged once published. On a Mac with the previous Sparkle-enabled build, use **Check for Updates…** and confirm the new version installs and relaunches. The first release with Sparkle can only check that it is up to date.
6. Check the Release workflow. It validates the published packages and updates `bohdan-ios/homebrew-languageflag` if `TAP_GITHUB_TOKEN` has write access to that tap. If no token is set, use the version and SHA-256 printed by the job to update the cask manually.

Do not promote a release without a signed `appcast.xml` to latest. The public feed follows GitHub's latest stable release. To correct a shipped update, publish a higher version and build number.
