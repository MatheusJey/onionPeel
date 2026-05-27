<p align="center">
  <img src="assets/onionpeel-logo.svg" alt="OnionPeel logo" width="128" />
</p>

<h1 align="center">OnionPeel</h1>
<p align="center">Lightweight macOS menu-bar utility for saving and restoring multi-display window layouts.</p>

<p align="center">
  <img src="https://img.shields.io/badge/platform-macOS%2013%2B-black?style=flat-square" alt="macOS" />
  <img src="https://img.shields.io/badge/swift-6.2-orange?style=flat-square" alt="Swift" />
  <img src="https://img.shields.io/badge/status-MVP-blue?style=flat-square" alt="Status" />
</p>

<p align="center">
  <img src="assets/preview.png" alt="OnionPeel preview" width="860" />
</p>

## Motivation

You know the drill. Your Mac is connected to an external monitor, everything is perfectly arranged: editor on the left, browser on the right, Slack somewhere you can ignore.

Then you go to a meeting. Unplug. Come back. Plug the monitor in again.

And macOS decides it is time to be creative. Windows are everywhere, except where you want them.

OnionPeel exists for exactly this moment: save the layout once, hit restore, and stop playing the daily mini-game of "find and move every window back".

<p align="center">
  <img src="assets/live-preview.gif" alt="OnionPeel live preview" width="860" />
</p>

## For Developers (Build From Source)

Requirements:

- macOS 13+
- Xcode 16+ or Swift 6.2

```bash
swift run OnionPeel
```

Run tests:

```bash
swift test
```

## Step-by-Step Preview Install

1. Build the preview DMG:

   ```bash
   ./scripts/package_release.sh --dmg-only
   ```

2. Open the generated DMG:

   ```bash
   open dist/OnionPeel-[version]-macos.dmg
   ```

3. Drag `OnionPeel.app` into `Applications`.

4. Open the app from Finder.

   The current preview build is unsigned. If macOS blocks it:

   1. Open `Applications`.
   2. Right-click `OnionPeel.app`.
   3. Click `Open`.
   4. Confirm `Open` again.

5. Allow Accessibility permission.

   Open:

   ```text
   System Settings > Privacy & Security > Accessibility
   ```

   Then enable `OnionPeel`.

6. Restart OnionPeel after granting permission.

   Quit OnionPeel from the menu-bar menu, then open it again from `Applications`.

7. Verify it works.

   1. Connect at least two displays.
   2. Arrange your windows.
   3. Click the OnionPeel menu-bar icon.
   4. Click `Save Layout`.
   5. Move a window somewhere else.
   6. Click `Restore Layout`.

   The window should move back to the saved position.

Current distribution mode:

- Source code is fully open-source on GitHub.
- Release builds are currently unsigned preview builds for early testers.
- Signed and notarized releases are planned once the project reaches enough adoption.

## Accessibility Permission

Enable OnionPeel in:

- System Settings > Privacy & Security > Accessibility

Without this permission, save/restore will not work.

## Basic Usage

1. Connect at least two displays.
2. Arrange your windows.
3. Click Save Layout.
4. Reconnect displays and click Restore Layout.
