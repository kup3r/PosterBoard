# WallMotion

SwiftUI starter for an animated-wallpaper discovery app.

## What's included

- iOS 17+ SwiftUI app scaffold
- Discover catalog with Recommended / Trending / Newest sorting
- Search by wallpaper title, category, and tags
- Video import from Photos and system share/export
- Basic Supabase REST read integration with sample-data fallback
- Supabase SQL schema and a GitHub Actions simulator build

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

You can also build from Terminal:

```bash
xcodebuild -project WallMotion.xcodeproj -scheme WallMotion \
  -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
```

## GitHub Actions

The workflow at `.github/workflows/ios.yml` runs a simulator build on pushes to `main` and `wallmotion/**`, pull requests, and manual dispatch. It uploads the simulator app as an Actions artifact. This is not a signed device IPA.

## Supabase setup

1. Create a Supabase project.
2. Open the SQL Editor and run `supabase/schema.sql`.
3. Add `SUPABASE_URL` and `SUPABASE_ANON_KEY` to the app's Info.plist build settings before enabling the remote feed.
4. Keep the anon key subject to Supabase RLS; never put a service-role key in the iOS app.

The current starter has read-only catalog access. Authentication, media upload, publishing, moderation, likes, ratings, and comments are not implemented yet.

## iOS wallpaper limitations

iOS does not expose a public API that lets a normal third-party app silently install arbitrary MP4/GIF files as system wallpapers. WallMotion currently imports, previews (placeholder UI), and exports media using system facilities. It does not use private APIs or write into another app's private container. A future PosterBoard integration must be separately validated against the target iOS versions and the relevant project's license and security model.
