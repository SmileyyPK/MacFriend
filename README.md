<p align="center">
  <img src="assets/icon.svg" width="128" height="128" alt="MacFriend icon">
</p>

<h1 align="center">MacFriend</h1>

<p align="center">
  <b>Spark, a pixel-art dragon for your macOS and Windows desktop.</b><br>
  It strolls along the bottom of the screen, tells fun facts about the world, reminds you to drink water and take breaks, purrs when you pet it and falls asleep while you rest.
</p>

<p align="center">
  <a href="https://github.com/SmileyyPK/MacFriend/releases/latest"><img src="https://img.shields.io/github/v/release/SmileyyPK/MacFriend?label=release&color=ff2a3d" alt="Latest release"></a>
  <img src="https://img.shields.io/badge/macOS-14%2B-111?logo=apple" alt="macOS 14+">
  <img src="https://img.shields.io/badge/Windows-10%20%7C%2011-0078D6?logo=windows&logoColor=white" alt="Windows 10 and 11">
  <img src="https://img.shields.io/badge/Swift-5-F05138?logo=swift&logoColor=white" alt="Swift">
  <img src="https://img.shields.io/badge/Python-3.12-3776AB?logo=python&logoColor=white" alt="Python">
  <img src="https://img.shields.io/badge/Qt-PySide6-41CD52?logo=qt&logoColor=white" alt="PySide6">
  <img src="https://img.shields.io/badge/language-EN%20%7C%20PL-ff2a3d" alt="English and Polish">
  <img src="https://img.shields.io/badge/internet-not%20needed-2ea043" alt="Works offline">
  <a href="https://github.com/SmileyyPK/MacFriend/actions/workflows/tests.yml"><img src="https://github.com/SmileyyPK/MacFriend/actions/workflows/tests.yml/badge.svg" alt="Tests"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT license"></a>
</p>

<p align="center">
  <a href="https://smileyypk.github.io/"><b>smileyypk.github.io</b></a> · all my apps in one place
</p>

<p align="center">
  <img src="assets/dragons.png" width="660" alt="Four pixel-art dragons: Spark, Mint in a winter hat, Berry with a flower and Ash in glasses">
</p>

---

## In short

| What you do | How the dragon reacts |
|:---:|---|
| **nothing** | Strolls along the bottom of the screen and tells a **fun fact about the world** every few minutes. |
| **pet it with the cursor** | Purrs, with hearts floating above its head. |
| **double-click** | Hops happily with sparks and smoke rings. |
| **drag and let go** | Flies, bounces off the screen edges and lands softly. |
| **work for an hour** | Walks up to your cursor with a bubble: **💧 time for water** or **👀 screen break**. |
| **battery below 20%** | Yawns, slows down and asks for the charger. |
| **midnight strikes** | Puts on a nightcap and wears its pyjamas until morning. |
| **it's your birthday** | Party hat, confetti and birthday wishes. |

A small pixel-art dragon that lives at the bottom of your screen: above the Dock on a Mac and above the
taskbar on Windows. It walks around, tells a **fun fact about the world** in a speech bubble every few
minutes ("💡 Did you know…"), yawns, falls asleep when you're idle, purrs when petted and celebrates a
double-click. It reminds you to drink water and take a screen break, not with a system notification
but by walking up to your cursor with a bubble. You can change its look in the editor. It speaks
English by default, and Polish if you pick it in Settings. The app only has an icon in the menu bar (macOS)
or in the tray next to the clock (Windows) and works without the internet. The dragon itself tells you
when a new version is out.

## Table of contents

- [In short](#in-short)
- [Features](#-features)
- [Download](#-download)
- [How to use](#-how-to-use)
- [Settings](#-settings)
- [Your own fun facts](#-your-own-fun-facts)
- [Windows version](#-windows-version)
- [Troubleshooting](#troubleshooting)
- [Build from source](#build-from-source)
- [Architecture](#architecture)
- [Privacy and security](#privacy-and-security)
- [Sharing dragons](#sharing-dragons)
- [License](#license)

## ✨ Features

| | Feature | Description |
|---|---|---|
| 🎨 | **Pixel art** | The dragon is drawn at low resolution with hard pixels, a limited colour palette and an outline, and its animations are frame-by-frame like in old games. |
| 🚶 | **Walks along the bottom of the screen** | Walks left and right above the Dock or the taskbar, sometimes stops, sits down or looks around. |
| 💡 | **Fun facts** | 92 short fun facts about animals, space, nature, science, history and languages, in English and Polish. None repeats until all have been told. |
| 📝 | **Your own fun facts** | Add your own to `fun-facts.txt` (one per line). The dragon mixes them with the built-in ones or tells only yours. |
| 💧 | **Reminders** | To drink water (every 60 min by default) and take a screen break (every 50 min). The dragon walks up to your cursor with a bubble, no system notifications. Only the time you're actually working counts. |
| 🔋 | **Low battery** | Below 20% on battery the dragon gets tired: it yawns, slows down and asks for the charger. Once plugged in, it says thanks. |
| 🛌 | **Pyjamas at midnight** | At midnight it puts on a striped nightcap and wears it until morning. |
| 🎂 | **Birthday** | Enter your date, and on that day the dragon puts on a party hat, throws confetti and wishes you a happy birthday. |
| 🌍 | **English and Polish** | Interface, speech bubbles and fun facts in both languages. English by default; switch to Polish in Settings → **Language and system**. |
| 🖐️ | **Interactions** | Dragging, throwing, petting, chasing the cursor, sleeping and waking up. |
| 🪟 | **Sitting on windows** | Once enabled in Settings, it jumps onto the top edges of windows and "rides" along with them. |
| 🖌️ | **Appearance editor** | Colours, horns, wings, tail, accessories, presets, import and export. |
| ❄️ | **Seasons** | A scarf and hat (and snowflakes) in winter, a flower in spring, sunglasses in summer, a leaf in autumn. |
| 🌙 | **Night mode** | In the evening it yawns and sits more often, and once an evening it asks whether it's time for bed. |
| 🔔 | **Update notice** | At launch and once a day it checks GitHub for a new version. If there is one, the dragon says so in a bubble and the menu shows **Update to … now**: MacFriend downloads it, checks it, replaces itself and opens again. |
| 💻 | **macOS and Windows** | The same dragon, the same fun facts and the same editor. Dragon files work on both systems. |

## 📥 Download

Ready-made builds, no Python or Xcode required, are in
[Releases](https://github.com/SmileyyPK/MacFriend/releases/latest) and on
[smileyypk.github.io](https://smileyypk.github.io):

| System | File |
|---|---|
| macOS 14 Sonoma or later (Apple Silicon and Intel) | [MacFriend-macOS.zip](https://github.com/SmileyyPK/MacFriend/releases/latest/download/MacFriend-macOS.zip) |
| Windows 10 and 11 (64-bit) | [MacFriend-Windows.exe](https://github.com/SmileyyPK/MacFriend/releases/latest/download/MacFriend-Windows.exe) |

**macOS:** unzip, drag `MacFriend.app` to **Applications** and open it. The app isn't signed with a paid
Apple certificate, so the first time choose
**System Settings → Privacy & Security → Open Anyway**.

**Windows:** download `MacFriend-Windows.exe` and run it. It's a single file, no installer. If a blue
**"Windows protected your PC"** window appears, click **More info → Run anyway**.

## 🖐️ How to use

| What you do | How the dragon reacts |
|---|---|
| Do nothing | walks along the bottom of the screen and tells a fun fact every few minutes |
| Drag it with the mouse | kicks its legs; when released it falls with gravity and lands softly |
| Throw (drag and let go while moving) | flies and bounces off the screen edges |
| Slow cursor moves over the dragon | purrs, hearts float up |
| Double-click | happy hops with sparks and smoke rings |
| Quick circles with the cursor nearby | chases the cursor (max. 10 s, then it "gets tired" and sits down) |
| Click it while it sleeps | wakes up and yawns |
| No activity for X minutes | falls asleep ("z z z") and wakes up when you're back |

**Menu** (the flame icon 🔥 in the menu bar on a Mac or in the tray on Windows): **Show/Hide dragon**,
**Hide for 1 hour**, **Summon here** (the dragon appears next to the cursor),
**Tell a fun fact 💡**, **Appearance editor…**, **Settings…**, **Check for updates…** (or
**Download version …** when there is one), **Quit**.

Sitting on windows is off by default, so the dragon sticks to the bottom of the screen.
Turn it on in Settings → **Behaviour**.

## ⚙️ Settings

Flame menu → **Settings…** (on a Mac also **⌘,**). Changes are saved right away.

| Section | What you can set |
|---|---|
| **Movement** | walking speed, how often it moves, dragon size |
| **Sleep and night** | after how many idle minutes it falls asleep, night mode hours, pyjamas from midnight |
| **Behaviour** | sitting on windows, chasing the cursor |
| **Reminders** | water and screen break: on/off and every how many minutes (15–240) |
| **Events** | tired when the battery is low, your birthday |
| **Bubbles** | speech bubbles, frequency, fun facts, **My fun facts → Open file**, only my fun facts |
| **Seasons** | season automatic or fixed, seasonal extras |
| **Language and system** | **Language: English / Polski**, open at login, restore defaults |

**Language** is English until you choose Polski. The choice is saved with the other settings and applies
immediately: windows and the menu are rebuilt, and new bubbles use the new language. The language
of your operating system is not taken into account.

**Reminders** only count the time you touch the mouse or keyboard. After 5 minutes away from the
computer the break timer starts over (you've had your break). When the dragon sits on a window or the
cursor is on another display, it gives the reminder where it is.

**Pyjamas** are worn from midnight until night mode ends (6:00 by default). A 29 February birthday is
celebrated on 28 February in non-leap years. **Restore defaults** leaves the language and your birthday
untouched.

**Started from [SmileyyHub](https://github.com/SmileyyPK/SmileyyHub).** The hub passes `--language en|pl`
(saved like **Language** in Settings) and, for **Open full settings**, `--settings`: the dragon appears and the
Settings window opens right away. The same on macOS and Windows.

## 📝 Your own fun facts

Settings → **Bubbles** → **My fun facts** → **Open file**. The first time, the app creates the file with
short instructions and opens it in a text editor:

| System | File |
|---|---|
| macOS | `~/Library/Application Support/MacFriend/fun-facts.txt` |
| Windows | `%APPDATA%\MacFriend\fun-facts.txt` |

```text
# Lines starting with # are ignored.
My cat is called Pixel and is afraid of the vacuum cleaner.
Our first home computer had 4 MB of RAM.
```

One fun fact per line (up to 300 characters), UTF-8 encoding. Once you save the file, the dragon picks
up the changes by itself. Your fun facts go into the same "bag" as the built-in ones; the **Only my fun
facts** switch keeps just yours (if the file is empty, the dragon falls back to the built-in ones).

## 🪟 Windows version

The same app, written in Python with Qt (the [`windows/`](windows) folder). The dragon drawing uses
**exactly the same shapes and numbers** as the Swift version, rewritten with `QPainterPath`, and the pixel
art is made by the same algorithm. That's why the dragon looks identical on both systems.

| | macOS | Windows |
|---|---|---|
| Where it walks | above the Dock | above the taskbar |
| Menu icon | menu bar | tray next to the clock (double-click = **Summon here**) |
| Sitting on windows | `CGWindowList` | `EnumWindows` + frames from DWM |
| Idle time | `CGEventSource` | `GetLastInputInfo` |
| Battery | IOKit (`IOPSCopyPowerSourcesInfo`) | `GetSystemPowerStatus` |
| Language | English by default, Polish in Settings | English by default, Polish in Settings |
| "Reduce motion" | System Settings → Accessibility | Accessibility → Visual effects → **Animation effects** |
| Open at login | Login Items | `Run` key in the user's registry |
| Data | `UserDefaults` and `~/Library/Application Support/MacFriend` | `%APPDATA%\MacFriend` |

On both systems the dragon needs no permissions, and clicks outside its silhouette go to the programs
underneath. Only one copy of the program can run at a time.

## Troubleshooting

**The dragons have new names.** Version 1.8.0 renamed the built-in dragons: Iskra → **Spark**, Mięta → **Mint**,
Jagódka → **Berry**, Popiołek → **Ash**. A saved dragon with one of the old names gets the new one on first start,
and on the Mac the data folder moves from `Application Support/Iskra` to `Application Support/MacFriend`.
Your own names and presets stay as they are.

- **The dragon isn't visible:** check the flame menu → **Show dragon** or **Summon here**.
- **Reminders come too often or not at all:** Settings → **Reminders** → every how many minutes.
  The timer pauses when you're not using the computer, and there are no reminders while the dragon is
  hidden (Hide / Hide for 1 hour).
- **The dragon speaks the wrong language:** Settings → **Language and system** → Language.
- **Your own fun facts don't show up:** check that the lines don't start with `#` and that the file is
  saved as UTF-8. The counter next to **Open file** shows how many fun facts the dragon sees.
- **Too many or too few fun facts:** Settings → **Bubbles** → Frequency
  (Rarely / Sometimes / Often) or the **Tell fun facts about the world** switch.
  For a fun fact on demand use the menu: **Tell a fun fact 💡**.
- **Windows: no icon in the tray:** click the **^** arrow next to the clock. You can drag the icon onto
  the taskbar to keep it always visible.
- **Windows: the dragon doesn't chase the cursor:** **Animation effects** are turned off in Windows
  (Accessibility → Visual effects). The dragon then uses fewer animations, just like with "Reduce motion"
  on a Mac.
- **macOS: "resource fork, Finder information, or similar detritus not allowed"** when building:
  the project folder is in iCloud Drive (Desktop or Documents) and `-derivedDataPath` points inside the
  project. Use the default DerivedData or `./scripts/install.sh`, which builds in a temporary folder.
- **macOS: "xcodebuild: error: tool 'xcodebuild' requires Xcode":** run
  `sudo xcode-select -s /Applications/Xcode.app`.
- **macOS: a .app passed to someone as a file won't open:** it's signed locally (ad hoc).
  The easiest fix is for that person to download it from Releases or build it themselves.

## Build from source

### macOS

**Requirements:** macOS 14 (Sonoma) or later, **Xcode 15** or later (tested with Xcode 26.1).
No external dependencies or developer accounts.

```bash
git clone https://github.com/SmileyyPK/MacFriend.git
cd MacFriend
./scripts/install.sh
```

The script builds the Release version, copies `MacFriend.app` to **Applications** (or to
`~/Applications` without permission) and launches it.

**In Xcode:** open `MacFriend.xcodeproj`, pick the **MacFriend** scheme and press **⌘R**.

**From the terminal:**

```bash
xcodebuild -project MacFriend.xcodeproj -scheme MacFriend -configuration Release build
open ~/Library/Developer/Xcode/DerivedData/MacFriend-*/Build/Products/Release/MacFriend.app
```

`MacFriend.xcodeproj` was originally generated from `project.yml` with
[XcodeGen](https://github.com/yonaskolb/XcodeGen), but it is now maintained by hand: add new Swift files
directly to the project (don't regenerate it).

### Windows

**Requirements:** Python 3.12.

```powershell
cd windows
py -3.12 -m venv .venv
.venv\Scripts\activate
pip install -r requirements-dev.txt
python -m macfriend          # run
python -m pytest             # tests
pip install pyinstaller
python packaging\build.py    # dist\upload\MacFriend-Windows.exe
```

The tests (93) check: dragon geometry matching the Swift version, drawing every combination of horns,
tail and accessories, pixel art (only fully opaque or transparent pixels, limited colours, outline),
loading dragon files from a Mac, physics (bouncing, landing on the floor and on windows, parabolic
jumps), covered parts of windows, settings, night mode and seasons, the state machine (petting, sleep,
joy, chasing the cursor), reminders (counting only working time, walking up to the cursor), low battery,
pyjamas, birthdays (including 29 February), your own fun facts from a file, the editor and Settings, and
languages: English by default, switching to Polish and saving the choice, and that every text in the
Python and Swift code has both an English and a Polish version with the same placeholders. Building the
`.exe` ends with a test of the packaged program: it draws the dragon and checks the fonts.

### Releasing a new version

The [`release.yml`](.github/workflows/release.yml) workflow builds a universal Mac app
(Apple Silicon + Intel) and the Windows `.exe`, and publishes `MacFriend-macOS.zip`
and `MacFriend-Windows.exe` in Releases:

```bash
git tag v1.5.0
git push --tags
```

A manual run (**Actions → release → Run workflow**) only builds, without publishing.

### Uninstall

**macOS:** flame menu → **Quit**, delete `MacFriend.app` from Applications, and remove the settings and
the dragon's look with:

```bash
defaults delete pl.macfriend.Iskra
rm -rf ~/Library/Application\ Support/MacFriend
```

**Windows:** turn off open at login in Settings, then tray icon → **Quit**, delete
`MacFriend-Windows.exe` and the `%APPDATA%\MacFriend` folder (type it into the File Explorer address bar).

## Architecture

```
Iskra/                              // Mac version (Swift)
├── IskraApp.swift                  // @main, MenuBarExtra, Editor and Settings windows
├── AppModel.swift                  // shared state: settings, appearance, brain, window
├── Pet/
│   ├── PetWindowController.swift   // NSPanel, movement loop, mouse, hit-testing, sitting on windows
│   ├── PetBrain.swift              // state machine, weighted decisions, timers, bubbles
│   ├── PetPhysics.swift            // gravity, floor, walls, landing on windows
│   ├── PetRootView.swift           // SwiftUI above the dragon: bubble and particles
│   ├── FunFacts.swift              // EN/PL fun facts + your own from a file, drawn without repeats
│   ├── Reminders.swift             // reminder timers and event texts
│   └── WindowScanner.swift         // CGWindowList + coordinate conversion
├── Dragon/
│   ├── DragonAppearance.swift      // Codable model + presets + randomising
│   ├── AppearanceStore.swift       // saving the look and custom presets, import/export
│   ├── DragonView.swift            // the dragon in SwiftUI (editor, thumbnails)
│   ├── DragonPuppet.swift          // the desktop dragon: Core Animation layers
│   ├── PixelArt.swift              // turning the drawing into pixel art + editor preview
│   ├── Parts/                      // Body, Head, Eyes, Horns, Wings, Tail, Accessories + geometry
│   └── Effects/                    // sparks, smoke, hearts, snow, bubble, "z z z"
├── Editor/EditorView.swift
├── Settings/SettingsStore.swift, SettingsView.swift
└── Support/IdleMonitor.swift, Season.swift, Persistence.swift, UpdateChecker.swift (updates from GitHub),
            Localization.swift (language, tr("pl", "en")), PowerMonitor.swift (battery)

windows/                            // Windows version (Python + PySide6)
├── macfriend/
│   ├── app.py                      // startup, tray icon, menu, hiding and summoning
│   ├── pet.py                      // transparent window, movement loop, mouse, sitting on windows
│   ├── brain.py                    // the same state machine, weights and bubbles as PetBrain.swift
│   ├── physics.py                  // gravity, floor, walls, landing on windows
│   ├── drawing.py                  // all dragon parts (QPainterPath) and the smooth drawing
│   ├── pixel.py                    // pixel art (numpy) and the layered dragon with frame-by-frame animations
│   ├── effects.py                  // sparks, smoke, hearts, snow, pixel bubble
│   ├── appearance.py               // appearance model compatible with the Mac JSON, presets, randomising
│   ├── store.py                    // settings, appearance and presets in %APPDATA%\MacFriend
│   ├── system.py                   // WinAPI: windows, idle time, battery, animation effects, clicks, login item
│   ├── reminders.py                // reminder timers and event texts
│   ├── i18n.py                     // language: tr("pl", "en")
│   ├── editor.py, settings_window.py, theme.py
│   ├── updates.py                  // update check (GitHub Releases)
│   ├── selfupdate.py               // one-click update: verified download, swap after quitting, restart
│   └── funfacts.py                 // the same 92 fun facts (EN and PL) + your own from a file
├── tests/                          // pytest
└── packaging/                      // PyInstaller → MacFriend-Windows.exe
```

**Drawing.** Every part of the dragon is a path in a 100×100 design space. There are no image files.
The same code draws the dragon in the editor (smooth, with fluid animations) and on the desktop
(each part separately, at low resolution, as pixel art).

**Pixel art.** Each part is drawn on a canvas 52 pixels wide and "cleaned up": a pixel is either fully
opaque or transparent (alpha threshold), colours are limited to 8 levels per channel, and an outline
in a darkened neighbouring colour is added around the shape. Scaled up without smoothing, the pixels
stay sharp. Animations alternate two frames, and steps and leg offsets are rounded to whole pixels.

**Fun facts.** They are drawn "from a bag" (no repeats). Every few minutes the bubble loop picks a
fun fact (about 75%) or an ordinary phrase. How long a bubble stays depends on the text length (6–14 s).

**Window.** A transparent, borderless, always-on-top window only slightly larger than the dragon.
Clicks on transparent areas pass through to the program underneath until the cursor is over the
dragon's silhouette (an ellipse of the head and body). On a Mac that's `ignoresMouseEvents`, on Windows
the `WS_EX_TRANSPARENT` window style.

**Movement.** The dragon's position is the point between its feet. The 60 fps loop runs **only** while
walking, chasing, jumping and falling. The floor is the bottom edge of the screen's work area (above the
Dock or the taskbar). The dragon moves to the display the cursor is on.

**Sitting on windows.** The app reads only the rectangles of regular windows (on Windows: visible,
not minimised and not on another virtual desktop) and subtracts edge segments covered by windows higher
in the stack. It never reads window titles or contents. While sitting on a window, the dragon checks
every second that the window is still there. When the window moves, it checks more often and "rides"
along with it. When the window disappears or gets covered, the dragon falls.

**Behaviour.** State machine: `idle`, `walking`, `sitting`, `sittingOnWindow`, `chasingCursor`,
`sleepy`, `sleeping`, `held`, `falling`, `celebrating`, `petted`. Transitions are drawn with weights
(during the day from `idle`: 65% walking, 15% sitting, 8% jumping onto a window (when enabled), 5% yawning,
7% looking around; in the evening and on low battery more sitting and yawning). Every 5 s the dragon
checks user idle time, reminder timers, pyjamas and birthday, and every 30 s the battery.

**Reminders.** When a timer reaches its target and the dragon is resting or walking, it goes (1.8× faster)
to the floor next to the cursor, from its own side, turns to face it and shows the reminder for 9 s. If it's
being held, flying or chasing, it waits for a better moment.

**Languages.** Every text is written as a pair `tr("po polsku", "in English")`. The language comes only from
Settings (English when nothing is saved). Changing it rebuilds the windows and the menu at once, and new
bubbles are already in the new language.

## Privacy and security

- The only connection is the update check: a single request to `api.github.com` for the latest release,
  with none of your data. Without the internet the dragon works normally. You can turn off the automatic
  check with the environment variable `SMILEYY_NO_UPDATE_CHECK=1`.
- It needs no **Accessibility** or **Screen Recording** permissions (macOS) and no administrator rights (Windows).
- It doesn't read the titles or contents of other apps' windows, only their rectangles.
- Your birthday, battery level and own fun facts stay on your computer: none of it is sent anywhere.
  The battery state is read without any permissions.
- It respects the system's reduce-motion setting: continuous animations are turned off (blinking stays),
  it walks less often and doesn't chase the cursor.

## Sharing dragons

In the editor, **Export to file…** saves the dragon as a `.json` file, and **Import from file…** loads one
and adds it to your presets. The file format is the same on Mac and Windows, so a dragon made on one
system loads on the other. Imported values are clamped to safe ranges, and missing fields get default
values.

## License

[MIT](LICENSE): you may use, modify and distribute this code as long as you keep the copyright notice.

The [Space Grotesk](https://github.com/floriankarsten/space-grotesk) and
[JetBrains Mono](https://github.com/JetBrains/JetBrainsMono) fonts are licensed under the SIL Open Font
License (license files in `Iskra/Resources/Fonts` and `windows/macfriend/assets/fonts`).

---

<p align="center">Made by <a href="https://smileyypk.github.io">Smileyy</a> · more apps at <a href="https://smileyypk.github.io">smileyypk.github.io</a></p>
