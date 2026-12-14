# manta-herdr

[herdr mobile](https://github.com/tuan3w/herdr-mobile) built for the Supernote
Manta (A5X2, Android 11 "Chauvet", e-ink), to sideload.

It is upstream pinned at a release tag, plus `patches/eink.patch`:

- **Paper only, greyscale.** The light palette is replaced with black on white,
  dark hairlines, and status as grey steps (the app already marks status by
  shape). The terminal's ANSI colours become near-black greys. The dark theme
  and dark terminal are off.
- **No motion.** Reduced motion is forced on; page fades are cut to zero.
- **No smooth text.** Streaming text shows in whole lumps by default (Settings
  can still turn it on), which means fewer partial e-ink refreshes.
- **Home by space, not by status.** Agents are listed under the herdr space
  (workspace) they run in. A space with an agent waiting goes first, then
  working, to review, idle; empty spaces last. Each space header has a `+`
  that opens a new tab in that space and starts Claude Code, Codex, omp, pi
  or a shell in it. (The top `+` still starts a chat session, which herdr-host
  puts in a new space of its own.) Spaces fold for the app run only.
- **Fix a machine from home.** When a machine will not connect, tapping its
  strip on home opens Machines, and its ⋯ offers Edit, Disable and Remove
  there and then. The Machines chip gets a chevron so it reads as a button.
- **No in-app updates.** Upstream APKs are signed with another key and would not
  install over this one. Update by rebuilding.
- App label: "herdr manta".

The version is kept at the upstream release (`TAG` in `build.sh`). Hosts
download `herdr-host` for the app's version from upstream's GitHub release, so
an app version with no upstream release would break agent sessions.

## Build

Needs Flutter 3.47.6 in `~/.cache/flutter-3.47.6` and the Android SDK in
`~/Android/Sdk`. `signing/` (git-ignored) holds the release keystore. Keep it:
an APK signed with a different key cannot update an installed one.

```bash
./build.sh            # -> dist/herdr-manta-<version>.apk
./build.sh install    # also adb install -r to the connected Supernote
```

To move to a newer upstream release: `TAG=v0.1.83 ./build.sh`. If the patch no
longer applies, fix it in `upstream/` and save it again with
`git -C upstream diff > patches/eink.patch`.

## Sideload

1. On the Manta: Settings > Security & Privacy > Sideloading on.
2. Connect it over USB and check that `adb devices` lists it.
3. `./build.sh install`, or `adb install -r dist/herdr-manta-*.apk`.

Then add your machines in the app as usual (SSH to each, herdr running).

## Try it on this PC first

`./dev.sh` boots the `manta` emulator (Android 11, no Google services,
1920x2560, greyscale display) and runs the patched app with hot reload.
`./dev.sh shot` saves a screenshot to `dist/shots/` (in colour: the greyscale
filter applies to the emulator window, not to screenshots). To test with real
agents, add this PC as a machine in the app at host `10.0.2.2` (the emulator's
address for its host), or at its LAN IP.

The emulator draws in software (`-gpu swiftshader_indirect`). With the host
GPU (NVIDIA under COSMIC/Wayland), minimising its window crashed the desktop
session. `GPU=host ./dev.sh` brings the host GPU back if you want to retry it.

The emulator shows layout, contrast and greys. It cannot show e-ink refresh,
ghosting or flicker; judge those on the Manta.
