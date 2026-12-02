# Om Player for iOS

SwiftUI port of the Om Player Android app. Same library, repeat counts (∞, 1, 3, 11, 21, 54, 108),
sleep timer with a 15-second fade, volume, "My Audio" imports and credits. Plays in the background
and from the lock screen / Control Center.

## Build

```sh
brew install xcodegen          # once
xcodegen generate
open OmPlayer.xcodeproj        # pick your team under Signing & Capabilities, then Run
```

The bundled media in `OmPlayer/Media` is already checked in. `sync_media.sh` refreshes it from the
Android project and expects this repo to sit in that project's root as `ios/` (it reads `../app`).
Re-run it whenever audio or images change on the Android side.
The app icon is a Liquid Glass icon (`OmPlayer/AppIcon.icon`; open it in Icon Composer to tweak it).
`tools/make_icon.swift OmPlayer/AppIcon.icon/Assets` regenerates its layers from the Android launcher artwork.
