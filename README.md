# manta-herdr

[herdr mobile](https://github.com/tuan3w/herdr-mobile), adapted for the
**Supernote Manta** e-ink tablet (A5X2, Android 11), to sideload.

herdr mobile shows the coding agents (Claude Code, Codex, omp, pi) running in
[herdr](https://herdr.dev) on your machines, tells you when one needs you, and
lets you answer. On a phone it is tuned for colour, motion and a thumb. This
fork makes it work on a paper-like screen and a pen: black on white, no
animation, far fewer screen refreshes, and messages you can handwrite.

> Unofficial. Not affiliated with Ratta (Supernote), herdr, or the herdr
> mobile project. Tested on one Manta; use at your own risk.

## How this repo works

It holds no copy of the app. `build.sh` clones upstream herdr mobile at a
pinned release tag into `upstream/`, applies `patches/eink.patch`, and builds a
signed APK into `dist/`. Everything this fork changes is in that one patch.
Most changes in the code carry a `manta-herdr:` or `e-ink fork:` comment that
says why.

```
build.sh            clone upstream at $TAG, apply the patch, build the APK
dev.sh              run the patched app on a Manta-like emulator, hot reload
patches/eink.patch  all of this fork's changes, against upstream $TAG
```

The app version stays at the upstream release (`TAG` in `build.sh`, now
`v0.1.82`).

## What is different from upstream

**For the screen**

- **Paper only, greyscale.** Black on white with dark hairlines. Status shows
  as grey steps (upstream already marks status by shape as well as colour).
  The terminal's ANSI colours become near-black greys. There is no dark theme,
  and Settings no longer offers one.
- **No motion.** Reduced motion is forced on and page fades are cut to zero.
  The text cursor does not blink, because each blink is a panel refresh.
- **Fewer refreshes while agents work.**
  - Streaming chat text is gathered for a second before it shows. A question,
    a stop or a finished turn still shows at once.
  - Timers count by the minute (`<1m`, `2m`), not by the second.
  - The terminal is read at most once a second while output streams, and every
    10 s when it is idle.
  - Battery gain not measured.
- **Only words in chats** (on by default; Settings › Look). A chat shows your
  messages, the agent's text and stops. A tool call shows only while it waits
  for you; the work log, thinking, commands and the changed-files card are
  hidden.

**For the pen**

- **Write a message by hand.** A pen button beside the paperclip opens a
  writing box above the message field. **Send** sends the writing at once,
  with anything typed or attached; **Attach** adds it to the draft so you can
  add words first. It can go full screen, and it has an eraser (the pen's
  eraser end works), undo and redo, and Clear.
  - The page goes out as a picture cropped to the ink, with the line "I have
    a graphic tablet connected and sent you a hand-written message." The agent
    reads your handwriting.
  - Under the pen the ink is drawn by the Supernote firmware, as in its notes
    app (`SupernoteInk.kt`, through the `service_myservice` binder that the
    Supernote community has documented). Ink drawn by Flutter trailed the pen
    by one e-ink refresh per pen sample. Latency not measured.
  - Palm rejection: once the pen has touched the page, a resting hand draws
    nothing.

**For working with agents**

- **Home is grouped by herdr space.** Agents are listed under the space they
  run in, and each space is named after its folder as on the desktop. A space
  with an agent waiting comes first, and a space on an offline machine comes
  after every space you can act on. Each space header has a `+` that starts
  Claude Code, Codex, omp, pi or a shell in a new tab there. When more than
  one agent waits, tapping "N need you" at the top answers them one by one.
- **End a session from where it is open.** The ⋯ menu of a chat or a terminal
  has **End session**, which asks first. Upstream only had it on a long press
  in the machine view.
- **Edit documents on your computer.** A text or Markdown file opened in Files
  has **Edit**: a plain page of text with Save (Ctrl+S on a Bluetooth
  keyboard). A folder has **New document**.
  - A save never overwrites someone else's: if an agent saved the file after
    you opened it, you choose whose version to keep.
  - Leaving with unsaved changes asks first.
  - Files up to 512 KB, UTF-8 only. Windows line endings are kept.
- **Recent files.** The machine view lists the last five files you opened on
  that machine, for quick access.
- **Fix a machine from home.** When a machine won't connect, tapping its strip
  leads to Edit, Disable or Remove.

**Fixes for things upstream missed**

- **Claude Code 2.1.347's question dialog** (the `Ask · …` header and the
  `Next` row) is now read. Before, Accept did nothing. This is tested on
  captured screens and was checked on a live Claude Code.
- **herdr-core's `\r\n` line endings** hid every question and prompt from the
  app's readers.
- **A picture sent to an agent in a terminal** goes inside the message as a
  `@/path` mention. Before, it arrived a minute late, or twice.

**Removed**

- **Voice:** the Manta has no microphone.
- **In-app updates:** upstream APKs are signed with a different key and would
  not install over this one. Update by rebuilding.

### The helper on your computer

Editing files needs a write call that upstream's `herdr-host` helper does not
have. So `build.sh` builds the helper from the same upstream checkout, with
the patch's `fs.write` added, as a static Linux x86_64 binary (version
`<release>-manta.1`).

The app carries it. The first time it connects to a machine, it installs the
helper over SSH beside upstream's, without replacing it, and checks it by
SHA-256. Nothing is downloaded.

**macOS and ARM Linux machines get no helper yet.** On them, editing and
anything else that needs the helper is unavailable.

## Requirements

- **To build:**
  - Linux. Other systems are untested.
  - Flutter 3.47.x. By default it is expected in `~/.cache/flutter-3.47.6`; set
    `FLUTTER_BIN` to the `bin/` of another install.
  - The Android SDK (`ANDROID_HOME`, default `~/Android/Sdk`).
  - JDK 17 (`JAVA_HOME`, default `~/.cache/jdk-17`).
  - Rust through rustup, with the musl target:
    `rustup target add x86_64-unknown-linux-musl`.
- **On the computers you supervise:** [herdr](https://herdr.dev) running, and
  SSH access, as for upstream herdr mobile.

## Build

1. **Make a signing key, once.** Back it up: an APK signed with another key
   cannot update one that is already installed.

   ```bash
   mkdir -p signing
   keytool -genkeypair -v -keystore signing/manta.jks -alias manta \
     -keyalg RSA -keysize 4096 -validity 10000
   ```

   Then write `signing/key.properties`:

   ```properties
   storeFile=/absolute/path/to/manta-herdr/signing/manta.jks
   storePassword=...
   keyAlias=manta
   keyPassword=...
   ```

   `signing/`, `upstream/` and `dist/` are git-ignored.

2. **Build:**

   ```bash
   ./build.sh            # -> dist/herdr-manta-<version>.apk
   ./build.sh install    # also adb install -r to the connected Manta
   ```

## Install on the Manta

1. On the Manta, open Settings › Security & Privacy and turn Sideloading on.
2. Connect it over USB and check that `adb devices` lists it.
3. Run `./build.sh install`, or `adb install -r dist/herdr-manta-*.apk`.
4. In the app, add your machines as in upstream herdr mobile.

## Try it on an emulator first

`./dev.sh` boots an Android emulator called `manta` and runs the patched app
with hot reload. It sets the emulator's display to greyscale. The AVD needs
creating once: Android 11 (API 30) with no Google services, 1920x2560 at
density 320.

```bash
sdkmanager "system-images;android-30;default;x86_64"
avdmanager create avd -n manta -k "system-images;android-30;default;x86_64"
# then in ~/.android/avd/manta.avd/config.ini:
#   hw.lcd.width=1920  hw.lcd.height=2560  hw.lcd.density=320  hw.keyboard=yes
```

- **Screenshots:** `./dev.sh shot` saves one to `dist/shots/`.
- **Testing with real agents:** add your PC in the app as host `10.0.2.2`.
- **Software GL by default** (`GPU=host ./dev.sh` uses the GPU). With the host
  GPU, minimising the emulator window once crashed a Wayland desktop session.
- **What it can't show:** e-ink refresh, ghosting and flicker. Judge those on
  the device.

## Changing the code

Edit in `upstream/` (after one `./build.sh`), run upstream's tests
(`cd upstream/app && flutter analyze && flutter test`), then save the patch:

```bash
git -C upstream add -N app && git -C upstream diff > patches/eink.patch
```

`add -N` brings new files into the diff. Don't run `git stash` in `upstream/`:
it mishandles those new files.

**Moving to a newer upstream release:** run `TAG=v0.1.83 ./build.sh`. If the
patch no longer applies, fix the conflicts in `upstream/` and save it again.

**Tests:** upstream's whole suite runs with the patch applied, and passes.
Where the fork changes a behaviour on purpose, the test checks the fork's
behaviour, with a `manta-herdr:` comment. A test whose whole point is
something the fork removed (an animation, the dark theme, home's status
sections) is skipped with its reason from `app/test/support/eink.dart`.

## License

GPL-3.0, the same as herdr mobile, which this patch modifies. See
[LICENSE](LICENSE).

## Credits

- [herdr mobile](https://github.com/tuan3w/herdr-mobile), by tuan3w and
  contributors, does all the real work.
- [herdr](https://herdr.dev) is the terminal multiplexer it talks to.
- The Supernote community's reverse engineering of the pen-ink binder made
  the firmware ink possible.
