#!/usr/bin/env python3
"""Build separate Homebrew and self-updating downloads on macOS."""
import argparse
import base64
import hashlib
import json
import os
from pathlib import Path
import plistlib
import re
import subprocess
import tempfile
import xml.etree.ElementTree as ET
from email.utils import formatdate

REPO = "bohdan-ios/LanguageFlag"
RELEASES = f"https://github.com/{REPO}/releases"
FEED = f"{RELEASES}/latest/download/appcast.xml"
BUNDLE = "com.localmaster.languageflag"
INFO = Path("LanguageFlag/Supporting files/Info.plist")
ENTITLEMENTS = Path("LanguageFlag/LanguageFlag.entitlements")
SPARKLE = "2.11.0"
SHA256 = "34940e60a4f8a0b1c3bcbb8a6ecc15a0708b55d0b667e9a3bfc732df354bb89e"
NS = "{http://www.andymatuschak.org/xml-namespaces/sparkle}"


def run(*args, capture=False, stdin=None):
    result = subprocess.run(args, check=True, text=True, input=stdin,
                            stdout=subprocess.PIPE if capture else None)
    if capture:
        return result.stdout.strip()


def require(condition, message):
    if not condition:
        raise SystemExit(message)


def fetch_sparkle(work):
    archive = work / "sparkle.tar.xz"
    run("curl", "-qfsSL", "--retry", "3", "--proto", "=https", "-o", archive,
        f"https://github.com/sparkle-project/Sparkle/releases/download/{SPARKLE}/Sparkle-{SPARKLE}.tar.xz")
    require(hashlib.sha256(archive.read_bytes()).hexdigest() == SHA256, "Unexpected Sparkle checksum")
    sdk = work / "sparkle"
    sdk.mkdir()
    run("tar", "-xf", archive, "-C", sdk)
    return sdk


def signing_keys(sdk, test, previous):
    if test:
        # Ephemeral, in memory only. Test packages are never uploaded.
        keys = run("swift", "-e", """
            import CryptoKit
            import Foundation
            let key = Curve25519.Signing.PrivateKey()
            print(key.rawRepresentation.base64EncodedString())
            print(key.publicKey.rawRepresentation.base64EncodedString())
        """, capture=True)
        private, public = keys.splitlines()
        return public, ["--ed-key-file", "-"], private + "\n"

    account = ["--account", BUNDLE]
    if previous is None:
        run(sdk / "bin/generate_keys", *account)
    public = run(sdk / "bin/generate_keys", *account, "-p", capture=True)
    if previous:
        # Refuse an accidental key change, e.g. when packaging from a different Mac.
        run(sdk / "bin/sign_update", *account, "--verify", previous)
    return public, account, None


def direct_settings(work, public):
    require(len(base64.b64decode(public, validate=True)) == 32, "Invalid Sparkle public key")
    info = plistlib.loads(INFO.read_bytes())
    info.update(SUFeedURL=FEED, SUPublicEDKey=public, SURequireSignedFeed=True,
                SUSignedFeedFailureExpirationInterval=0, SURequireFeedBundleIdentifier=True,
                SUVerifyUpdateBeforeExtraction=True, SUEnableInstallerLauncherService=True,
                SUEnableDownloaderService=True, SUEnableSystemProfiling=False,
                SUScheduledCheckInterval=86400, SUAutomaticallyUpdate=True)
    entitlements = plistlib.loads(ENTITLEMENTS.read_bytes())
    entitlements["com.apple.security.temporary-exception.mach-lookup.global-name"] = [
        f"{BUNDLE}-spks", f"{BUNDLE}-spki"
    ]
    (work / "Info.plist").write_bytes(plistlib.dumps(info))
    (work / "Direct.entitlements").write_bytes(plistlib.dumps(entitlements))
    # The pinned binary distribution may have empty ad-hoc entitlements.
    # Match Sparkle's Downloader/Downloader.entitlements explicitly.
    (work / "Downloader.entitlements").write_bytes(plistlib.dumps({
        "com.apple.security.app-sandbox": True,
        "com.apple.security.network.client": True,
    }))


def archive_app(work, sdk=None):
    channel = "direct" if sdk else "brew"
    archive = work / f"{channel}.xcarchive"
    settings = []
    if sdk:
        settings = [
            "SWIFT_ACTIVE_COMPILATION_CONDITIONS=$(inherited) DIRECT_DISTRIBUTION",
            f'FRAMEWORK_SEARCH_PATHS=$(inherited) "{sdk}"',
            f"LF_INFO_PLIST={work / 'Info.plist'}",
            f"LF_ENTITLEMENTS={work / 'Direct.entitlements'}",
        ]
    run("xcodebuild", "-quiet", "-project", "LanguageFlag.xcodeproj", "-scheme", "LanguageFlag",
        "-configuration", "Release", "-destination", "generic/platform=macOS",
        "-derivedDataPath", work / "derived", "-archivePath", archive, "archive",
        "CODE_SIGN_IDENTITY=-", "CODE_SIGN_STYLE=Manual", *settings)
    return archive / "Products/Applications/LanguageFlag.app"


def sign_app(app, identity, entitlements, sdk=None):
    contents = app / "Contents"
    codesign = ["codesign", "--force", "--sign", identity, "--options", "runtime"]
    if identity != "-":
        codesign.append("--timestamp")
    preserve = "--preserve-metadata=entitlements"
    run(*codesign, preserve, contents / "Library/LoginItems/LaunchAtLoginHelper.app")
    if sdk:
        framework = contents / "Frameworks/Sparkle.framework"
        run("ditto", sdk / "Sparkle.framework", framework)
        run("ditto", sdk / "LICENSE", contents / "Resources/Sparkle-LICENSE.txt")
        binaries = framework / "Versions/B"
        run(*codesign, binaries / "XPCServices/Installer.xpc")
        run(*codesign, "--entitlements", entitlements.with_name("Downloader.entitlements"),
            binaries / "XPCServices/Downloader.xpc")
        run(*codesign, binaries / "Autoupdate")
        run(*codesign, binaries / "Updater.app")
        run(*codesign, framework)
    run(*codesign, "--entitlements", entitlements, app)
    run("codesign", "--verify", "--deep", "--strict", app)
    if identity != "-":
        run("codesign", "--verify", "-R", 'anchor apple generic and certificate leaf[subject.OU] = "28VBPU4C4V" '
            'and certificate leaf[field.1.2.840.113635.100.6.1.13] exists', app)


def pack(app, path, profile):
    if profile:
        submission = path.with_suffix(".notary.zip")
        run("ditto", "-c", "-k", "--keepParent", app, submission)
        run("xcrun", "notarytool", "submit", submission, "--keychain-profile", profile, "--wait")
        run("xcrun", "stapler", "staple", app)
        run("xcrun", "stapler", "validate", app)
        run("spctl", "--assess", "--type", "execute", app)
    run("ditto", "-c", "-k", "--keepParent", app, path)


def create_feed(sdk, keys, info, download):
    public, args, stdin = keys
    require(info["SUPublicEDKey"] == public and info["SUFeedURL"] == FEED, "Wrong update channel")
    version = info["CFBundleShortVersionString"]
    signer = sdk / "bin/sign_update"
    signature = run(signer, *args, "-p", download, capture=True, stdin=stdin)
    ET.register_namespace("sparkle", NS[1:-1])
    rss = ET.Element("rss", version="2.0")
    channel = ET.SubElement(rss, "channel")
    ET.SubElement(channel, "title").text = "LanguageFlag"
    ET.SubElement(channel, NS + "bundleIdentifier").text = BUNDLE
    item = ET.SubElement(channel, "item")
    ET.SubElement(item, "title").text = f"LanguageFlag {version}"
    ET.SubElement(item, "pubDate").text = formatdate(usegmt=True)
    ET.SubElement(item, NS + "version").text = info["CFBundleVersion"]
    ET.SubElement(item, NS + "shortVersionString").text = version
    ET.SubElement(item, NS + "minimumSystemVersion").text = info["LSMinimumSystemVersion"]
    ET.SubElement(item, "enclosure", {
        "url": f"{RELEASES}/download/v{version}/{download.name}",
        "length": str(download.stat().st_size), "type": "application/octet-stream",
        NS + "edSignature": signature
    })
    feed = download.with_name("appcast.xml")
    ET.ElementTree(rss).write(feed, encoding="utf-8", xml_declaration=True)
    run(signer, *args, feed, stdin=stdin)
    run(signer, *args, "--verify", feed, stdin=stdin)
    enclosure = ET.parse(feed).find("channel/item/enclosure")
    run(signer, *args, "--verify", download, enclosure.get(NS + "edSignature"), stdin=stdin)
    return feed


def test_signatures(sdk, keys, feed, download):
    _, args, stdin = keys
    xml = feed.read_bytes()
    archive_signature = ET.fromstring(xml).find("channel/item/enclosure").get(NS + "edSignature")
    changed = re.sub(rb"(<sparkle:version>)\d+", rb"\g<1>999999", xml)
    require(changed != xml, "Missing appcast version")
    feed.write_bytes(changed)
    with download.open("ab") as stream:
        stream.write(b"corrupted")
    for inputs in [[feed], [download, archive_signature]]:
        result = subprocess.run([sdk / "bin/sign_update", *args, "--verify", *inputs],
                                input=stdin, text=True, capture_output=True)
        require(result.returncode != 0, f"Accepted a modified {inputs[0].name}")


def version_tuple(version):
    require(re.fullmatch(r"[0-9]+(?:\.[0-9]+){0,2}", version), f"Invalid version {version}")
    return tuple(map(int, (version.split(".") + ["0", "0"])[:3]))


def previous_feed(work, version, build):
    latest = json.loads(run("gh", "release", "view", "-R", REPO, "--json", "tagName", capture=True))
    tag = latest["tagName"]
    require(tag.startswith("v") and version_tuple(version) > version_tuple(tag[1:]),
            "Increase the marketing version before creating a new release.")
    if tag == "v1.6":  # Last release before Sparkle
        require(int(build) > 9, "Increase CFBundleVersion past 9.")
        return None
    run("gh", "release", "download", tag, "-R", REPO, "-p", "appcast.xml", "-D", work)
    previous = work / "appcast.xml"
    old_build = ET.parse(previous).findtext(f"channel/item/{NS}version")
    require(int(build) > int(old_build), f"Increase CFBundleVersion past {old_build}.")
    return previous


def check_app(app, direct, version, build):
    contents = app / "Contents"
    info = plistlib.loads((contents / "Info.plist").read_bytes())
    require(info["CFBundleIdentifier"] == BUNDLE and info["CFBundleShortVersionString"] == version
            and info["CFBundleVersion"] == build, "Unexpected bundle ID or version")
    linked = run("otool", "-L", contents / "MacOS/LanguageFlag", capture=True)
    require(("Sparkle.framework" in linked) == direct and
            (contents / "Frameworks/Sparkle.framework").exists() == direct and
            ("SUFeedURL" in info) == direct, "Incorrect updater configuration")
    signed = plistlib.loads(run("codesign", "-d", "--entitlements", "-", "--xml", app, capture=True).encode())
    require(signed["com.apple.security.app-sandbox"] and
            ("com.apple.security.temporary-exception.mach-lookup.global-name" in signed) == direct,
            "Incorrect sandbox entitlements")
    return info


def package(work, draft):
    info = plistlib.loads(INFO.read_bytes())
    version, build = info["CFBundleShortVersionString"], info["CFBundleVersion"]
    version_tuple(version)
    identity, profile, previous = "-", None, None
    if draft:
        identity = os.environ.get("DEVELOPER_ID", "")
        profile = os.environ.get("NOTARY_PROFILE")
        require(identity.startswith("Developer ID Application: ") and profile,
                "Set DEVELOPER_ID and NOTARY_PROFILE first. See DEPLOY.md.")
        previous = previous_feed(work, version, build)

    sdk = fetch_sparkle(work)
    keys = signing_keys(sdk, not draft, previous)
    direct_settings(work, keys[0])
    brew = work / f"LanguageFlag-{version}.zip"
    download = work / "LanguageFlag.zip"
    for channel, output in [(None, brew), (sdk, download)]:
        app = archive_app(work, channel)
        sign_app(app, identity, work / "Direct.entitlements" if channel else ENTITLEMENTS, channel)
        built = check_app(app, channel is not None, version, build)
        pack(app, output, profile)
        if channel:
            feed = create_feed(sdk, keys, built, download)

    if draft:
        commit = run("git", "rev-parse", "HEAD", capture=True)
        run("gh", "release", "create", f"v{version}", "-R", REPO, "--draft", "--target", commit,
            "--generate-notes", "--title", f"LanguageFlag {version}", download, brew, feed)
    else:
        test_signatures(sdk, keys, feed, download)
        print("Checked both channels, signed feed and direct download. No files uploaded.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--test", action="store_true", help="Use ephemeral keys and skip publishing")
    mode.add_argument("--draft", action="store_true", help="Notarize and upload a GitHub draft")
    options = parser.parse_args()
    os.chdir(Path(__file__).resolve().parents[1])
    with tempfile.TemporaryDirectory(prefix="languageflag-") as tmp:
        root = Path(tmp)
        if options.draft:
            # Ship exactly the pushed commit, excluding all local and untracked edits.
            run("git", "clone", "--quiet", "--no-local", ".", root / "src")
            os.chdir(root / "src")
        package(root, options.draft)
