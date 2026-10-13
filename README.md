# Glow Squids

![Flying glow squids on a black background](docs/images/screensaver-preview.png)

Glow Squids is a native macOS recreation of the glow-squid screensaver from
[Minecraft Plus!](https://plus.minecraft.net/). It is inspired by the classic
Flying Toasters screensaver from [After Dark](https://en.wikipedia.org/wiki/After_Dark_(software)).

Mojang released Minecraft Plus! for Windows on April 1, 2021. Its collection
of intentionally retro screensavers included Flying Squids: glow squids that
swim across a black screen at different sizes and depths. This project rebuilds
that one scene from the ground up as a configurable, offline macOS screen saver.
It does not shuffle through the other Minecraft Plus! scenes.

The screen saver is a Universal 2 binary and runs natively on both Apple
Silicon (`arm64`) and Intel (`x86_64`) Macs.

> This is an unofficial fan project. It is not associated with, approved by,
> or endorsed by Mojang Studios, Microsoft, Apple, or the creators of After
> Dark. Minecraft names, artwork, and related assets belong to their respective
> owners.

## Highlights

- Native Cocoa and ScreenSaver framework implementation; no browser, WebKit,
  WebAssembly, network connection, or Windows compatibility layer is required.
- Clean two-column Options sheet with a live preview driven by the actual
  screen-saver renderer; pending changes remain unsaved until you click Save.
- Universal 2 executable for Apple Silicon and 64-bit Intel Macs.
- Black background with depth-layered glow squids; larger foreground squids
  are always drawn in front of smaller background squids.
- Two movement styles:
  - **Original** reproduces the hold-then-stroke cadence of Minecraft Plus!.
  - **Smooth** provides continuous travel.
- Optional diagonal motion, horizontal inversion, and vertical inversion.
- Adjustable squid count, maximum squid size, and average speed.
- Randomized per-squid animation cadence and stroke distance, with travel
  distance loosely weighted by apparent depth.
- Rare regular squid encounters, configurable from the Options sheet.
- Optional ultra-rare rainbow squid with a full-body moving RGB wave, fixed
  white highlights, and a slower, more noticeable pass.
- Fully offline operation after installation.
- Optional Solid Color, Old Water, or New Water backgrounds, with one shared
  color and opacity control. Both water textures animate through 32 frames.
  The default is blue at 0% opacity, preserving the original black background.

![Rare rainbow squid with moving RGB lighting](docs/images/rainbow-squid.gif)

## Requirements

- macOS 13 Ventura or newer
- Apple Silicon or 64-bit Intel processor
- Administrator access when using the all-users installer

The project was developed and tested for current macOS releases, including the
macOS Golden Gate development environment. Both architecture slices are built
from the same Objective-C source.

## Installation

### Installer package — recommended

1. Download the latest `.pkg` from the
   [Releases page](https://github.com/The-Blue-Goose/Flying-Squid-Screensaver---Minecraft-Plus/releases/latest).
2. Open the package and complete the installation.
3. Open **System Settings → Wallpaper → Screen Saver**.
4. Select **Glow Squids** under the custom/other screen savers.
5. Open **Options** to customize movement, population, size, speed, and rare
   squid encounters.

The installer places the module in `/Library/Screen Savers`, making it
available to every user on the Mac.

Development packages are ad-hoc signed. Until an Apple Developer ID-notarized
release is published, macOS may require you to approve the installer or screen
saver in **System Settings → Privacy & Security**. A notarized release will be
identified explicitly on the Releases page.

### Standalone screen saver

The `.saver` bundle in the release backup ZIP can also be installed manually:

- Copy it to `~/Library/Screen Savers` for the current user.
- Copy it to `/Library/Screen Savers` with administrator privileges for all
  users.

The package is recommended because it reliably handles the all-users location
and administrator authorization.

## Options and defaults

![Screen saver options](docs/images/settings.png)

| Option | Default | Description |
| --- | --- | --- |
| Movement | Original | Chooses hold-then-stroke or continuous movement. |
| Move diagonally down-left | On | Allows entry from both the right and top edges. |
| Invert left/right | Off | Reverses horizontal travel and sprite orientation. |
| Invert up/down | Off | Reverses vertical travel and sprite orientation. |
| Number of squids | 7 | Base population at 1920×1080; scales with display area. |
| Maximum squid size | 9% | Controls the upper end of the depth/size range. |
| Speed | 70% | Adjusts Original cadence and Smooth travel speed. |
| Rainbow squid | Off | Enables the special RGB squid encounter. |
| Rainbow chance | 1 in 1,000,000 | Applied only when rainbow squids are enabled. |
| Regular squid chance | 1 in 250 | Controls rare non-glowing squid passes. |
| Background style | Solid Color | Choose a flat color or animated Old/New Water. |
| Background color | Blue | Shared tint for all three background styles. |
| Background opacity | 0% | Fade the background over black; does not fade the squids. |

Settings are stored per user through `ScreenSaverDefaults`.

## Building from source

Install Xcode or the Xcode Command Line Tools, then run:

```bash
git clone https://github.com/The-Blue-Goose/Flying-Squid-Screensaver---Minecraft-Plus.git
cd Flying-Squid-Screensaver---Minecraft-Plus
./Scripts/build.sh
```

The build script produces:

- `build/Glow Squids.saver`
- `dist/Glow Squids.pkg` (all-users installer)
- `dist/Glow Squids.zip` (standalone bundle)

The version appears near the bottom edge of the Options window. Version 28.2
uses the name Glow Squids throughout and retains the v28 preference identifier.
Version 28.3 adds animated water backgrounds using the supplied Old Water and
New Water texture strips; color and opacity persist when switching styles.
If an older version-named bundle remains installed, remove that older bundle
from `/Library/Screen Savers` to avoid duplicate entries.

Confirm the Universal 2 architectures with:

```bash
lipo -archs "build/Glow Squids.saver/Contents/MacOS/GlowSquidAllUsersV28"
```

The expected result is `x86_64 arm64`.

### Developer ID signing

To create a Developer ID-signed build, provide the exact Keychain identities:

```bash
APPLICATION_SIGNING_IDENTITY="Developer ID Application: Your Name (TEAMID)" \
INSTALLER_SIGNING_IDENTITY="Developer ID Installer: Your Name (TEAMID)" \
./Scripts/build.sh
```

After signing, submit and staple the installer using an existing `notarytool`
Keychain profile:

```bash
NOTARY_KEYCHAIN_PROFILE="your-profile" \
./Scripts/notarize.sh "dist/Glow Squids.pkg"
```

Apple's current process is documented in
[Signing Mac Software with Developer ID](https://developer.apple.com/developer-id/)
and
[Notarizing macOS Software Before Distribution](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution).

## Project structure

```text
Config/       Bundle and installer metadata
Resources/    Sprite atlases, icon, and preview thumbnail
Scripts/      Universal build, verification, and notarization helpers
Source/       Native ScreenSaverView implementation
Tests/        Runtime, settings, animation-frame, and rarity test hosts
docs/images/  README previews
```

The rare rainbow atlas is generated deterministically from the glow-squid
silhouette. `Scripts/build_rainbow_atlas.py` preserves the original alpha mask
and fixed white highlights while creating the 24 moving RGB phases.

## Background and acknowledgements

- [Minecraft Plus! interactive site](https://plus.minecraft.net/)
- [Mojang's original Minecraft Plus! announcement](https://www.minecraft.net/it-it/article/introducing-minecraft-plus)
- [Minecraft Usage Guidelines](https://www.minecraft.net/usage-guidelines)
- [Apple Screen Saver framework](https://developer.apple.com/documentation/screensaver)

Minecraft Plus! and its original assets were created by Mojang Studios. Flying
Toasters was created for After Dark by Berkeley Systems. This macOS port is an
independent recreation focused exclusively on the Flying Squids scene.

## Legal notice

This repository contains independently written macOS implementation code and
Minecraft-derived visual assets needed to reproduce the screen saver. No
ownership of Minecraft, Minecraft Plus!, their names, or their artwork is
claimed. Review the Minecraft Usage Guidelines before redistributing, modifying,
or commercially using the project or its assets.
