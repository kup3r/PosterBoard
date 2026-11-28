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

The workflow builds for iOS Simulator and uploads a simulator app artifact. It does not produce an installable iPhone IPA.

## Supabase

The optional public catalog uses `SUPABASE_URL` and `SUPABASE_ANON_KEY` Info.plist values. Never embed a service-role key in the iOS app. Run `supabase/schema.sql` in the Supabase SQL editor if using the remote catalog.

## Important iOS wallpaper limitation

WallMotion can play animated videos inside the app and save the original video to Photos. iOS does not provide a public API for a third-party app to set an arbitrary MP4 or GIF directly as a moving Lock Screen wallpaper. Saving an MP4 to Photos does not convert it into a Live Photo. To set motion on the Lock Screen, the media must already be a valid Live Photo and the installed iOS version must support Live Photo wallpapers. This project does not use private APIs or claim to bypass that restriction.
