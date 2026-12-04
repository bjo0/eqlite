# Sending the game to somebody

`./scripts/make-app.sh --share` builds `dist/Counted.app` for both kinds of Mac (Intel and Apple
silicon) and zips it as `dist/Counted.zip`, about 176 MB, nearly all of it recordings. Send the zip
however suits a file that size (AirDrop, iCloud Drive link, a USB stick).

## What the other Mac needs

- macOS 13 (Ventura) or later. Every 2019 MacBook can run it: the 2019 Air goes up to macOS 14,
  the 13-inch Pro to 15, the 16-inch Pro to 26. Apple menu > About This Mac shows the version.
- If it is on something older (a 2019 machine shipped with 10.14 or 10.15), either update it or
  lower the game's minimum. Three calls stand in the way of macOS 12 (`bold` in `GuildView.swift`,
  `italic` in `SongStage.swift`, `keyboardShortcut` in `Saves.swift`); nothing has been tried
  lower than that on a real machine.

## Opening it the first time

The app is signed ad hoc, not by a registered Apple developer and not notarized, so macOS will
refuse it on the first double-click. After unzipping and dragging Counted to Applications:

- macOS 13 or 14: right-click (or Control-click) Counted, choose Open, then Open again.
- macOS 15 or later: double-click it once and dismiss the warning, then System Settings >
  Privacy & Security, scroll down to "Counted was blocked", click Open Anyway.
- Or, in Terminal, for any version: `xattr -dr com.apple.quarantine /Applications/Counted.app`

It only has to be done once. The lasting cure is an Apple Developer account (99 dollars a year),
which lets the script sign with a Developer ID and notarize; then it opens like any other app.

## Not yet checked

The Intel half has been compiled and never run: this Mac has no Rosetta, so the first run on an
Intel machine is the test.
