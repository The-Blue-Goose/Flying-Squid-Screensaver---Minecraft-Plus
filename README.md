# Glow Squids

**[Download for macOS](https://github.com/The-Blue-Goose/Flying-Squid-Screensaver---Minecraft-Plus/releases/latest/download/Glow.Squids.pkg)** · [Standalone ZIP](https://github.com/The-Blue-Goose/Flying-Squid-Screensaver---Minecraft-Plus/releases/latest/download/Glow.Squids.zip) · [Release notes](https://github.com/The-Blue-Goose/Flying-Squid-Screensaver---Minecraft-Plus/releases/latest)

Requires macOS 13 or newer on Apple Silicon or Intel. The v30.1 installer is unsigned and may require approval in System Settings.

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

## New in v30.1

Planet collisions now unfold more slowly. Choose **Bounce** for a gentle squeeze
and rebound, or **Explode** for a wave of heat followed by drifting fragments.
Use **Preview impact** to try either effect. **Explosion speed** starts at 60%.
Set it to 100% for the timing from v30.0.

## Squid movement and visibility

Turn on **Random directions** under **Direction** to let each squid pick its own
route across the screen. For a quiet sky, choose **Environment → Planets** and
check **Hide squids** at the bottom of the Planets tab. Both options start off.

[Watch random directions](https://github.com/The-Blue-Goose/Flying-Squid-Screensaver---Minecraft-Plus/releases/download/v30.0/Glow.Squids.Random.Directions.mp4) · [Preview the planets-only view](docs/images/planets-only.png)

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
- Planets adds slowly drifting pixel-art worlds, twinkling stars, optional
  collisions, and occasional meteors with fading trails.
- Optional Solid Color, Old Water, New Water, Deep, Raining, or Snowing environments, with one shared
  color and opacity control. Both water textures animate through 32 frames.
  The default is blue at 0% opacity, preserving the original black background.
- Water, Deep, Raining, and Snowing effects can draw in front of the squids. Deep adds tiny colored
  particles that fade in and out at random positions; adjust spacing, color, and
  opacity for quiet underwater motes or a brighter astral scene.
- Raining adds falling colored streaks. Snowing adds slower flakes with gentle
  sideways drift and small pixel-art crosses for the nearest flakes. Choose white
  for classic snow, or another color to suit the atmosphere.
- Deep, Raining, and Snowing use the Spacing slider for density: smaller spacing
  produces more particles, drops, or flakes. Larger spacing creates a quieter scene.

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
5. Open **Options** to customize the squids and choose an environment. Raise
   **Opacity** above 0% for water, particles, rain, or snow. Planets has its own
   sky and opacity controls.

The installer places the module in `/Library/Screen Savers`, making it
available to every user on the Mac.

By default, the build script signs the saver locally and creates an unsigned
installer. macOS may require approval in **System Settings → Privacy & Security**.
Check the release notes for Developer ID signing and notarization status.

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
| Random directions | Off | Each squid swims from a random edge to a point on the opposite edge. Both motion styles support this option. It temporarily overrides diagonal and invert settings. |
| Move diagonally | On | Adds vertical travel. Defaults to down-left, with both incoming edges used; inversion changes direction. |
| Invert left/right | Off | Reverses horizontal travel and sprite orientation. |
| Invert up/down | Off | Reverses vertical travel and sprite orientation. |
| Number of squids | 15 | Base population at 1920×1080. Scales with display area. |
| Maximum squid size | 8.5% | Controls the upper end of the depth/size range. |
| Speed | 80% | Adjusts Original cadence and Smooth travel speed. |
| Rainbow squid | On | Enables the special RGB squid encounter. |
| Rainbow chance | 1 in 1,000,000 | Applied only when rainbow squids are enabled. |
| Regular squid chance | 1 in 250 | Controls rare non-glowing squid passes. |
| Environment style | Solid Color | Choose a flat color, animated Old/New Water, Deep particles, Raining, Snowing, or Planets. |
| Water tile size | 32 pt | Adjust from 20–240 points: smaller tiles look denser, larger tiles look closer. Shared by both water styles, with live preview. |
| Particle spacing | 32 pt | Uses the tile-size slider in Deep, Raining, and Snowing modes. Smaller spacing creates more particles; larger spacing creates fewer. |
| Show in front of squids | Off | Place water, Deep particles, rain, or snow over the squids. Lower opacity makes the effect more transparent. |
| Color | Blue | Shared tint for solid color, water and particles. Choose white for classic snow. |
| Opacity | 0% | Controls the water/color intensity or particle brightness. Planets has independent controls. |

The live preview updates as you edit. Save applies the changes and Cancel discards
them. Restore Defaults loads the recommended values into the sheet before Save.
Contextual hints explain spacing and when 0% opacity hides an effect. Controls
that do not apply to the selected style are disabled.

Settings are stored per user through `ScreenSaverDefaults`. Upgrading preserves
saved choices. To try the new defaults, choose **Restore Defaults** before
selecting an environment, then click **Save**.

### Planets

![Two pixel-art planets breaking apart under a ringed planet](docs/images/planet-impact.png)

Watch the same encounter with [Bounce](https://github.com/The-Blue-Goose/Flying-Squid-Screensaver---Minecraft-Plus/releases/download/v30.1/Glow.Squids.Bounce.mp4) or [Explode](https://github.com/The-Blue-Goose/Flying-Squid-Screensaver---Minecraft-Plus/releases/download/v30.1/Glow.Squids.Explode.mp4). The planets meet about nine seconds into each clip.

Choose **Environment → Planets** to open the planet controls. Switch between
**Squids** and **Planets** to adjust either group while the preview runs.
Space always sits behind the squids. Its colors and opacity are separate from
the other environments, so the default black background stays available.

![Planets, stars, and motion controls](docs/images/planet-settings.png)

- **Drift together** moves all worlds slowly to the left. At 100% speed on a
  16∶9 screen, it takes about three minutes to travel one screen width.
- With **Random directions**, choose **Pass through**, **Bounce**, or **Explode**
  under **On collision**. The planets compress along the line of impact in Bounce
  mode. Smaller worlds deflect more strongly. Rings can pass through other planets.
  Click **Preview impact** to see either collision in the Options sheet.
- **Explosion speed** appears when you choose **Explode**. Adjust it from 25%
  to 150% to control the heat wave, breakup, and fade together. The default of
  60% gives the fragments about six seconds to disperse. You can change the
  speed during the preview without restarting the effect or changing planet drift.
- **Planet frequency** sets roughly 1 to 8 arrivals per five minutes, with a
  default of 3. Intervals vary. The saver limits the field to 12 worlds and
  can bring the next arrival forward when the sky empties. Pausing drift
  also pauses arrivals.
- **Average size** scales the mix of small and large planets from 60% to 140%.
  Each run generates new palettes, coastlines, storm locations, cloud bands,
  and ring angles. Ocean worlds keep their familiar blue-green tones.
- Planet opacity starts at 82%. Average size and drift speed start at 100%.
  Speed ranges from 0% to 300%.
- Pick a sky color and a star color. The default sky has 360 twinkling stars
  at 76% brightness. Set the star count anywhere from 0 to 1,600.
- **Hide squids** at the bottom of the Planets tab leaves just the space scene.
  It starts unchecked and keeps your squid settings intact. Squids remain
  visible in every other environment.
- **Occasional meteors** is off by default. When enabled, a small streak in
  the star color crosses shortly after activation, then roughly once a minute.

## Building from source

Install Xcode or the Xcode Command Line Tools, then run the following commands.

```bash
git clone https://github.com/The-Blue-Goose/Flying-Squid-Screensaver---Minecraft-Plus.git
cd Flying-Squid-Screensaver---Minecraft-Plus
./Scripts/build.sh
```

The build script produces:

- `build/Glow Squids.saver`
- `dist/Glow Squids.pkg` (all-users installer)
- `dist/Glow Squids.zip` (standalone bundle)

### Verification and upgrades

Version 30.1 preserves your saved settings, swim timing, and sprite frames. If you enabled
collisions in v29.2, the upgrade keeps **Bounce** selected. The previous planet
count supplies the initial frequency and the previous size becomes the average size.
The shorter Options window keeps the preview visible while editing. Count and
size changes preserve existing swimmers. Swim distances and sizes adapt when
a display rotates or changes resolution.

Run `./Scripts/verify.sh` to check the installer and ZIP against the built
bundle, including both architectures, signatures, assets, and installer metadata.
Run `./Scripts/test.sh` from a graphical macOS session for the playback and settings
checks. On Apple Silicon with Rosetta installed, use
`./Scripts/test.sh arm64 x86_64` for both architectures. Each run uses isolated
preferences and saves images and test binaries under `build/tests/`.

The installer refreshes the current user's Apple screen saver hosts that have
Glow Squids loaded. For standalone upgrades, quit System Settings before
replacing the saver. Restart the Mac if the old version remains in memory.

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
