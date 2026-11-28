# WallMotion

A SwiftUI iOS app for importing, previewing, organizing, and exporting animated video wallpapers.

## Current features

- iOS 17+ SwiftUI app
- Discover catalog with Recommended / Trending / Newest sorting
- Search by title, category, and tags
- Import videos from the iPhone Photos library
- Save imported video files in the app's Documents folder
- Full-screen video playback in the wallpaper detail screen
- Save the original video to Photos and share it
- Personal imported-video library
- Optional public Supabase catalog read
- Local Card Studio with editable bank/card labels and six saved color themes
- PosterBoard tab for importing, locally storing, sharing, and inspecting ZIP-based `.tendies` packages with ZIPFoundation

## Build locally

Requirements: macOS, Xcode 15+, and XcodeGen.

```bash
brew install xcodegen
git clone https://github.com/kup3r/PosterBoard.git
cd PosterBoard
git checkout wallmotion/bootstrap
xcodegen generate
open WallMotion.xcodeproj
```

Or build for the simulator:

```bash
xcodebuild -project WallMotion.xcodeproj -scheme WallMotion \
  -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
```

## GitHub Actions

The workflow builds for iOS Simulator and physical iOS devices. It packages and validates an unsigned `WallMotion-unsigned.ipa` artifact for signing with KSign.

## Supabase

The optional public catalog uses `SUPABASE_URL` and `SUPABASE_ANON_KEY` Info.plist values. Never embed a service-role key in the iOS app. Run `supabase/schema.sql` in the Supabase SQL editor if using the remote catalog.

## Important iOS wallpaper limitation

WallMotion can play animated videos inside the app and save the original video to Photos. iOS does not provide a public API for a third-party app to set an arbitrary MP4 or GIF directly as a moving Lock Screen wallpaper. Saving an MP4 to Photos does not convert it into a Live Photo. To set motion on the Lock Screen, the media must already be a valid Live Photo and the installed iOS version must support Live Photo wallpapers. This project does not use private APIs or claim to bypass that restriction.

## Wallet card design limitation

Card Studio creates and stores a local visual concept only. It does not edit an existing Apple Pay payment card, change its artwork in Wallet, access card credentials, or affect payment behavior. Public PassKit APIs let apps work with Wallet passes, but provisioning payment cards requires issuer-authorized entitlements and issuer participation. Apple does not expose a public third-party API for replacing the artwork of an already-provisioned payment card. The editor deliberately avoids private Wallet files and payment-system modifications.

## Safe controls and rollback (0.2.0)

The Controls tab manages WallMotion's own preferences only. It can save a local snapshot, apply the app's preset, and restore the saved snapshot. Reset is confirmed and affects only WallMotion preferences.

On a standard iPhone running iOS 26.3 without jailbreak, third-party apps cannot use public APIs to modify MobileGestalt, spoof the device model or iOS version, change Dynamic Island system behavior, or enable/replace Apple Intelligence and Siri system features. Those controls are visibly locked rather than pretending to work. This project intentionally avoids private APIs, jailbreak exploits, and writes to protected system areas.

The rollback is scoped to WallMotion's four app preferences; it is not a device restore point and cannot undo changes made by other apps or iOS.

## System features catalog (0.3.0)

The Controls tab now includes a System Features catalog for:
- Always-On Display and AOD brightness
- 80% charge limit and Tap to Wake
- Boot sound and Collision SOS
- Stage Manager and Apple Pencil settings
- Action Button settings
- Reduce Motion / wallpaper parallax

Each item explains whether it is a native Settings option, depends on device hardware, or requires a protected system modification. The app does not display fake apply switches. For native settings, it provides manual navigation guidance; hardware-dependent features remain conditional.

### iOS 26.3 compatibility

The official Nugget README currently lists its MobileGestalt tweaks only through iOS 26.1 and explicitly says MobileGestalt and AI Enabler tweaks are unsupported on iOS 26.2+. It lists BookRestore support through iOS 26.1. Therefore this app does not attempt those restore-based modifications on iOS 26.3. See https://github.com/leminlimez/Nugget#readme.

The feature catalog is an information and safe-settings guide, not a restore exploit. It does not connect to a computer, alter protected system files, or promise device-wide rollback. WallMotion's backup and rollback remain limited to WallMotion preferences.


## PosterBoard package import

The PosterBoard tab accepts a local `.tendies` file, opens its ZIP archive without extracting untrusted paths, lists the archive entries, and stores the package in the app's Documents directory. The imported package can be shared or removed from inside WallMotion.

**This is package import and inspection only. It does not install a wallpaper into iOS.** Direct installation requires access to the protected PosterBoard container. Projects such as [Placard](https://github.com/frs0n/placard) use undocumented iOS behavior for that operation and explicitly warn that compatibility can change and system wallpaper data can be affected. WallMotion does not include that system-container access or claim successful installation. Test the import screen with a trusted `.tendies` file first; do not treat an archive-open success as proof that its descriptors are compatible with iOS 26.3.
