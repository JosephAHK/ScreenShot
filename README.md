<div align="center">

<img src="docs/hero.png" alt="ScreenShot: press F4, drag, mark it up, press Enter" width="100%">

# ScreenShot

**A region screenshot in one keystroke and one drag.**<br>
Press **F4**, drag a box, add an arrow if you like, press **Enter**.<br>
The image is on your clipboard **and** saved as a PNG. Nothing leaves your machine.

[![Download](https://img.shields.io/badge/Download-latest%20release-f2542d?style=for-the-badge&logo=github&logoColor=white)](https://github.com/JosephAHK/ScreenShot/releases/latest)

![macOS 14+](https://img.shields.io/badge/macOS-14%2B-111?logo=apple)
![Windows 10 | 11](https://img.shields.io/badge/Windows-10%20%7C%2011-0078D4?logo=windows&logoColor=white)
![Swift](https://img.shields.io/badge/Swift-SwiftUI%20%2B%20AppKit-FA7343?logo=swift&logoColor=white)
![C#](https://img.shields.io/badge/C%23-.NET%2010%20WinForms-512BD4?logo=dotnet&logoColor=white)
![OCR](https://img.shields.io/badge/OCR-on--device-2ea44f)
![License: MIT](https://img.shields.io/badge/license-MIT-2ea44f)

</div>

---

## Contents

- [Why ScreenShot](#why-screenshot)
- [Install](#install)
- [Using it](#using-it)
- [How it works](#how-it-works)
- [A tour](#a-tour)
- [Keyboard and menu reference](#keyboard-and-menu-reference)
- [macOS and Windows differences](#macos-and-windows-differences)
- [Build from source](#build-from-source)
- [Project layout](#project-layout)
- [Privacy](#privacy)
- [Troubleshooting](#troubleshooting)
- [Roadmap](#roadmap)
- [Credits and license](#credits-and-license)

---

## Why ScreenShot

Built-in screenshot tools make you choose: copy it, *or* save it, *or* open an editor to mark it up.
ScreenShot does all three in a single pass, with no editor window, so the whole thing takes about two seconds.

| | Built-in tools | **ScreenShot** |
|---|---|---|
| Copy **and** save in one go | pick one (or a thumbnail to click) | **Both, every time.** PNG on the clipboard plus a file in `ScreenShot Captures` |
| Mark it up | open a separate editor | **Right on the selection:** arrow, rectangle, focus dim, censor |
| Hide something sensitive | blur or pixelate, sometimes reversible | **Censor** paints solid black pixels into the image; nothing to un-blur |
| Grab the text instead | a separate app or Live Text | **Copy text (OCR)** from the same toolbar, on-device |
| Catch a hover state or open menu | built-in timer, then find the file | **5-second timer** with the live screen visible and clickable |
| Find it later | wherever it went | **Recent captures** grid one click away in the menu bar / tray |
| Same tool on both OSes | no | **Yes.** Native Swift app on macOS, native C# app on Windows, same keys |

## Install

Grab the latest build from **[Releases](https://github.com/JosephAHK/ScreenShot/releases/latest)**.

> [!NOTE]
> The current release, `v1.0.0`, was built just before the **Censor (X)** tool landed. To get Censor today,
> [build from source](#build-from-source); it will be in the next release.

### macOS 14 Sonoma or newer (Apple Silicon and Intel)

1. **Download** `ScreenShot-macOS-*.zip`, unzip it and move **ScreenShot.app** into **Applications**.
2. **Open it the first time.** The app is ad-hoc signed and not notarized (see [Roadmap](#roadmap)), so macOS will refuse a plain double-click.
   Right-click ScreenShot in Applications › **Open** › **Open**, or run:
   ```bash
   xattr -cr /Applications/ScreenShot.app
   ```
3. **Allow Screen Recording.** ScreenShot asks on launch. Enable it under System Settings › Privacy & Security › **Screen Recording**.
   If you press F4 before it's granted, an alert offers to open that pane for you.

ScreenShot lives in the menu bar (the **camera viewfinder** icon) and has no Dock icon.

### Windows 10 or 11 (x64)

1. **Download** `ScreenShot-Windows-x64-*.zip`, unzip it and run `ScreenShot.exe`. It's a single self-contained file: no installer, no .NET to install.
2. **SmartScreen** may warn because the exe is unsigned: **More info** › **Run anyway**.
3. Right-click the tray icon › **Launch at Login** to start it with Windows.

Only one copy runs at a time; launching it again does nothing.

## Using it

| Do this | What happens |
|---|---|
| Press **F4** (or **⌃P** / **⌘P** on Mac, **Ctrl+P** / **PrtSc** on Windows) | Every display dims and a crosshair appears |
| **Drag** a box | The box stays bright, with a live `W × H` badge. The toolbar appears under it |
| Pick a tool (**A**, **R**, **F**, **X**) and drag inside the box | Draws an arrow, a rectangle, a focus dim or a censor block |
| Press **Enter** (or **⌘C** / **Ctrl+C**) | The marked-up image goes to the clipboard and is saved as a PNG. You hear a short sound |
| Click the **text** button on the toolbar | The text in the box (with censored parts removed) goes to the clipboard instead of the image |
| Click the **timer** button | A 5-second countdown with the live screen visible, then it captures |
| Click **outside** the box | Starts a new selection (a drag smaller than 20 × 20 restores the previous one) |
| Press **Esc**, or the hotkey again | Cancel. Nothing is copied or saved |

Captures are saved to `Desktop/ScreenShot Captures/Screenshot YYYY-MM-DD at HH.MM.SS.png`.
The overlay closes by itself after 30 seconds without input, and if you plug in or rearrange displays.

> [!TIP]
> ⌃P / ⌘P (Mac) and Ctrl+P (Windows) are registered as global hotkeys, so while ScreenShot is running they
> start a capture instead of printing in other apps. F4 alone is enough if you'd rather keep Print.

## How it works

```mermaid
flowchart LR
    H["Global hotkey<br/>Carbon RegisterEventHotKey<br/>Win32 RegisterHotKey"] --> O["Overlay per display<br/>dimmed 55%, crosshair"]
    O -->|drag| S["Selection<br/>W × H badge + toolbar"]
    S -->|A / R / F / X| A["Annotations<br/>kept as vectors"]
    A --> S
    S -->|Enter / ⌘C| C["Capture pixels<br/>1:1 physical pixels"]
    S -->|timer| T["5 s countdown<br/>live screen, click-through"] --> C
    C --> K["Compositor<br/>focus dims → censor → strokes"]
    K --> P["Clipboard<br/>PNG + TIFF / DIB"]
    K --> F["PNG file<br/>ScreenShot Captures"]
    S -->|Copy text| R["Censor pass"] --> V["OCR<br/>Vision / Windows.Media.Ocr"] --> X["Clipboard<br/>plain text"]
    F --> G["Recent captures grid"]
```

1. **Hotkeys without hooks.** Both apps use the OS's own hotkey registration (Carbon `RegisterEventHotKey` on macOS, `RegisterHotKey` on Windows),
   not a keyboard hook, so there's no Accessibility or admin permission and no keystroke watching. Esc is only registered globally while a countdown runs.
2. **One overlay per display.** A borderless, top-most window covers every screen, and a selection lives on one display at a time.
   On macOS a drag in progress is mirrored onto the other displays; on Windows, starting a selection on one monitor clears the others.
3. **Annotations stay editable until you commit.** Arrows, rectangles, focus dims and censor blocks are kept as shapes in point coordinates.
   With the Select tool (V) you can move them (they stay inside the box), drag their handles, delete them, or undo the last one.
4. **Pixel-exact capture.** On macOS, ScreenCaptureKit captures just the selection at the display's native resolution (`captureResolution = .best`),
   with the rectangle snapped to the physical pixel grid so nothing is resampled. The cursor isn't included. On Windows, the process is
   Per-Monitor-V2 DPI aware and copies physical pixels with GDI `BitBlt`, 1:1.
5. **The compositor burns everything in, in a fixed order.** Focus dims first (48% black outside the focus box), then censor blocks
   (opaque black, non-antialiased, rounded outward to whole pixels so no edge pixel leaks), then the red strokes on top. The same order runs on both platforms.
6. **Delivery.** The result goes on the clipboard as PNG plus TIFF (macOS) or PNG plus DIB (Windows), so it pastes into almost anything,
   and is written as a PNG to the captures folder. On Windows, two captures in the same second get ` (2)`, ` (3)` suffixes.
7. **OCR never sees what you censored.** For **Copy text**, censor blocks are painted into the pixels *before* recognition. On macOS, if that pass fails,
   OCR is skipped entirely rather than reading the unredacted image. macOS uses Vision's accurate recognizer and merges duplicate observations line by line.
   Windows uses `Windows.Media.Ocr` with your installed languages, upscaling small captures 2× first because it reads small UI text better that way.

## A tour

<table>
<tr>
<td width="40%" valign="top">

**Press F4.** Every display dims and a hint appears. On Mac the screen underneath stays live; on Windows it's frozen at the moment you pressed
(see [differences](#macos-and-windows-differences)).

</td>
<td><img src="docs/overlay-hint.png" alt="The overlay before a selection, with the drag-to-select hint"></td>
</tr>
<tr>
<td valign="top">

**Drag, then mark it up.** The selection stays bright with its size in points. Here the card number is censored, the toggle is boxed and an arrow points at the button.

</td>
<td><img src="docs/overlay.png" alt="A selection with a censor block, a rectangle, an arrow and the toolbar"></td>
</tr>
<tr>
<td valign="top">

**The toolbar.** Left group: Select (V), Arrow (A), Rectangle (R), Focus dim (F), Censor (X), Undo. Right group: Copy, Timed capture, Copy text.
Click a tool again to turn it off; hover any button for its name and shortcut.

</td>
<td><img src="docs/toolbar.png" alt="The annotation toolbar with the arrow tool selected"></td>
</tr>
<tr>
<td valign="top">

**Four tools, burned in.** Each of these is the real output of the app's compositor for the same selection.

</td>
<td><img src="docs/tools.png" alt="Arrow, rectangle, focus dim and censor applied to the same capture"></td>
</tr>
<tr>
<td valign="top">

**What lands on the clipboard and on disk.** Exactly the selection, at full Retina resolution, with every annotation flattened in.

</td>
<td><img src="docs/output.png" alt="The saved PNG with censor, rectangle and arrow"></td>
</tr>
<tr>
<td valign="top">

**Timed capture.** A 5-second countdown under the selection. The overlay lets clicks through so you can open a menu or hover something;
Esc cancels and brings the toolbar back.

</td>
<td><img src="docs/overlay-countdown.png" alt="The countdown badge under the selection"></td>
</tr>
<tr>
<td valign="top">

**Copy text (OCR).** The selection's text, line by line, as plain text on the clipboard. This is the app's real OCR output for the dialog on the left.

</td>
<td><img src="docs/ocr.png" alt="A dialog and the text recognized from it"></td>
</tr>
<tr>
<td valign="top">

**Recent captures.** Click the menu-bar or tray icon. Newest first in a 3-column grid. Hover a thumbnail to copy or delete it,
double-click to open it, drag it out into a chat or an email as a file, or right-click for Open / Copy / Reveal / Delete.

</td>
<td><img src="docs/popover.png" alt="The recent captures grid"></td>
</tr>
<tr>
<td valign="top">

**Before the first capture**, the grid tells you which hotkeys are active.

</td>
<td><img src="docs/popover-empty.png" alt="The empty recent captures popover"></td>
</tr>
</table>

<sub>The images are rendered from the app's own views and compositor with made-up demo content by `tools/render-docs.sh`, not taken from a real screen. They show the macOS app; the Windows app draws the same overlay, toolbar and grid with its own controls.</sub>

## Keyboard and menu reference

**In the overlay**

| Key | macOS | Windows |
|---|---|---|
| Start a capture | **F4**, **⌃P**, **⌘P** | **F4**, **Ctrl+P**, **PrtSc** |
| Copy + save | **Enter** / **⌘C** | **Enter** / **Ctrl+C** |
| Select / move / resize annotations | **V** | **V** |
| Arrow · Rectangle · Focus dim · Censor | **A** · **R** · **F** · **X** | **A** · **R** · **F** · **X** |
| Undo the last annotation | **⌘Z** | **Ctrl+Z** |
| Delete the selected annotation (Select tool) | **Delete** | **Delete** / **Backspace** |
| Cancel the countdown, or the whole capture | **Esc** | **Esc** |

Each hotkey is registered separately, so if another app already owns one, the others still work.
On Windows, the tray tooltip and menu show which ones were registered (PrtSc is often taken by Windows itself).

**Menu-bar / tray icon**

| Click | What you get |
|---|---|
| Left-click | The recent captures grid, with **Capture** and **Open Folder** buttons |
| Right-click (or Control-click on Mac) | **Capture Region**, **Open Captures Folder**, **Launch at Login** (toggle), **Quit ScreenShot** |

**Fixed behavior** (there's no settings window yet; see [Roadmap](#roadmap))

| What | Value |
|---|---|
| Save folder | `Desktop/ScreenShot Captures` (created on first run) |
| File name | `Screenshot YYYY-MM-DD at HH.MM.SS.png` |
| Annotation color | red, 6 pt rectangle stroke, 7 pt arrow shaft |
| Focus dim | 48% black outside the focus box |
| Overlay dim | 55% black outside the selection |
| Smallest selection | 20 × 20 points |
| Countdown | 5 seconds |
| Overlay timeout | 30 seconds without input |

## macOS and Windows differences

Both apps share the same keys, tools, order of compositing, file names and folder. A few things differ by platform:

| | macOS | Windows |
|---|---|---|
| Built with | Swift, SwiftUI + AppKit | C#, .NET 10 WinForms |
| What the overlay shows | The **live** screen, dimmed; pixels are captured when you press Enter | A **frozen** frame of every monitor, taken the moment you press the hotkey; Enter copies those pixels |
| Capture API | ScreenCaptureKit, Display P3 | GDI `BitBlt`, Per-Monitor-V2 DPI aware |
| Timed capture | Grabs the live screen after the countdown | Swaps the frozen overlay for a click-through layer, then grabs the live screen |
| Permission | Screen Recording | none |
| Deleting from the grid | **Deletes the file immediately** (not to the Trash) | Sends the file to the **Recycle Bin** |
| Same-second captures | the newer file replaces the older one | ` (2)`, ` (3)` suffixes |
| Copying a thumbnail | image | image, plus the file itself for pasting into Explorer |
| OCR | Vision (`VNRecognizeTextRequest`, accurate) | `Windows.Media.Ocr`, your installed OCR languages |
| Log | System log (`NSLog`); a detailed debug log only with `SCREENSHOT_DEBUG=1` | `%LOCALAPPDATA%\ScreenShot\screenshot.log`, capped at 512 KB |

## Build from source

### macOS

Needs macOS 14+ and the Command Line Tools (`xcode-select --install`). Xcode itself isn't required.

```bash
git clone https://github.com/JosephAHK/ScreenShot && cd ScreenShot
./install.sh            # build, install to /Applications (or ~/Applications), launch
./build.sh              # just build: build/ScreenShot.app
UNIVERSAL=1 ./build.sh  # arm64 + x86_64
swift build             # also works, for a quick compile check
```

`build.sh` compiles the sources with `swiftc` and ad-hoc signs the bundle as `com.screenshot.app`.
`install.sh` also runs `tccutil reset ScreenCapture com.screenshot.app` so macOS doesn't hold on to a grant for the previous build's signature.
That means **macOS asks for Screen Recording again after every reinstall**; allow it once.

```bash
tools/render-docs.sh    # regenerate docs/*.png from the real views with demo content

# OCR regression tests (renders text, runs it through OCRService, checks dedupe)
mkdir -p .build/ocrtest
swiftc -parse-as-library -framework AppKit -framework Vision \
  tools/test-ocr.swift ScreenShot/OCRService.swift ScreenShot/DebugLog.swift -o .build/ocrtest/test-ocr
.build/ocrtest/test-ocr
```

### Windows

```powershell
powershell -ExecutionPolicy Bypass -File windows\install.ps1
```

This publishes a single self-contained `ScreenShot.exe` into `%LOCALAPPDATA%\Programs\ScreenShot`, adds a Start Menu shortcut,
turns on launch at login and starts it with a "ScreenShot is running" notification. If no .NET SDK is found it installs one
for your user first (`dotnet-install.ps1`, LTS channel). No admin rights needed.

### Releases

Push a tag such as `v1.1.0`, or run the **Release** workflow by hand with a tag name. GitHub Actions builds the universal
macOS app (`macos-latest`) and the Windows exe (`windows-latest`, .NET 10) and attaches both zips to a GitHub Release.

## Project layout

```
ScreenShot/
├── ScreenShot/                    macOS app (Swift Package target)
│   ├── ScreenShotApp.swift        entry point: permission check, wiring
│   ├── HotkeyManager.swift        F4 / ⌃P / ⌘P, and Esc during countdowns (Carbon)
│   ├── SelectionOverlayController.swift
│   │                              overlay windows, selection, annotations, toolbar,
│   │                              compositor, copy / timed copy / copy text
│   ├── ScreenCapture.swift        ScreenCaptureKit region capture, permission flow
│   ├── OCRService.swift           Vision OCR + line-band dedupe
│   ├── CapturesStore.swift        captures folder: list, save, delete
│   ├── StatusBarController.swift  menu-bar icon, menu, recent captures grid, launch at login
│   ├── DebugLog.swift             opt-in JSON debug log (SCREENSHOT_DEBUG=1)
│   ├── Info.plist · AppIcon.icns
├── windows/
│   ├── install.ps1                build + install for the current user
│   └── src/                       C# WinForms app: TrayApp, HotkeyManager, OverlayController,
│                                  OverlayForm, Annotations, LayeredWindow, FlyoutForm,
│                                  ScreenCapture, OcrService, CapturesStore, Icons, Sounds, Native
├── tools/
│   ├── make-icon.swift            draws the app icon iconset
│   ├── test-ocr.swift             OCR tests
│   ├── render-docs.sh             README images
│   └── render-docs/               the offscreen renderer
├── docs/                          README images
├── build.sh · install.sh · Package.swift
└── .github/workflows/release.yml
```

## Privacy

- **Nothing is uploaded.** Neither app makes a network request. Captures go to your clipboard and your Desktop folder, and OCR runs on-device.
- **No keystroke watching.** Hotkeys are registered with the OS, not captured with a keyboard hook. macOS needs Screen Recording (and may ask once for
  access to the Desktop folder, where captures are saved); Windows needs no permissions.
- **Censor is real redaction.** The pixels under a censor block are replaced with black in the saved PNG and on the clipboard, and the block is applied before OCR.
  Focus dim is **not** redaction: it only darkens, and the content underneath stays readable.
- **Logs.** On macOS, ScreenShot writes short status lines to the system log (`NSLog`), including file paths and, after **Copy text**, the recognized text.
  A more detailed JSON debug log at `~/Library/Logs/ScreenShot/debug.log` is written only when you launch with `SCREENSHOT_DEBUG=1`.
  On Windows, `%LOCALAPPDATA%\ScreenShot\screenshot.log` records events, file paths and character counts, not recognized text.
- **Your captures are plain files.** Delete them from the grid or the folder whenever you like.

## Troubleshooting

| Symptom | Fix |
|---|---|
| macOS says the app is damaged or from an unidentified developer | `xattr -cr /Applications/ScreenShot.app`, or right-click › Open (it's ad-hoc signed, not notarized) |
| "Screen Recording permission required" though it's switched on | Remove ScreenShot from System Settings › Privacy & Security › Screen Recording, add it again and relaunch. Each rebuild has a new signature |
| Asked for Screen Recording again after reinstalling | Expected: `install.sh` resets the grant so the new build gets a clean prompt |
| "ScreenShot can't save to its captures folder" | macOS: allow Desktop access in Privacy & Security › Files and Folders. The image is still on the clipboard |
| F4 does nothing | On many Mac keyboards F4 is a media key; press **fn+F4**, use ⌃P / ⌘P, or turn on *Use F1, F2, etc. keys as standard function keys*. Another app may also own F4 |
| ⌘P / Ctrl+P no longer prints | ScreenShot registers it as a capture hotkey. Quit ScreenShot to print, or use the app's File › Print menu |
| PrtSc doesn't start ScreenShot on Windows | Windows' own Snipping Tool shortcut owns it. Turn off *Use the Print screen key to open screen capture* in Settings › Accessibility › Keyboard, then restart ScreenShot |
| Copy text beeps and copies nothing | No text was found in the selection. On Windows, make sure an OCR-capable language is installed (Settings › Time & Language › Language) |
| SmartScreen blocks the exe | More info › Run anyway (the exe isn't code-signed yet) |
| The overlay vanished on its own | It closes after 30 s without input, or when displays change. Press the hotkey again |

## Roadmap

The end state is a capture tool you never think about: instant, exact, private, and as good at *explaining* something as it is at grabbing it.

**Capture**
- [ ] Window capture: hover a window and click to grab it, with or without its shadow
- [ ] Full-screen and all-displays capture with one key
- [ ] Selections that span displays, stitched at each display's native scale
- [ ] Scrolling capture of long pages and chats, stitched automatically
- [ ] Freeze the screen on macOS too (optional), so menus and tooltips can't move away
- [ ] Repeat the last region with one key; adjust a committed selection by its edges and corners
- [ ] Magnifier loupe and pixel-snapping guides while dragging
- [ ] Screen recording to MP4 and GIF, with clicks and keystrokes shown

**Annotate**
- [ ] Colors, stroke widths and a text tool
- [ ] Highlighter, freehand pen, numbered step markers and callouts
- [ ] Blur and pixelate as alternatives to solid censor, clearly labelled as non-redacting
- [ ] Auto-censor: detect emails, card numbers, tokens and faces, and propose censor blocks for one-key approval
- [ ] Redo, and re-open a saved capture with its annotations still editable

**Output**
- [ ] A settings window: save folder, file name pattern, format (PNG, JPEG, HEIC, WebP), clipboard-only or file-only, sounds
- [ ] Unique file names for same-second captures on macOS, and delete-to-Trash from the grid
- [ ] Optional retina downscale for sharing
- [ ] Search the recent captures grid by the text inside them (local OCR index)
- [ ] Pin a capture as a floating, always-on-top reference window
- [ ] Share targets: drag-and-drop already works; add one-click upload to a self-hosted endpoint, off by default

**Platform**
- [ ] Rebindable hotkeys, with conflicts reported in the UI
- [ ] Developer ID signing and notarization on macOS, a signed Windows exe, auto-updates
- [ ] Homebrew cask, winget and Scoop packages
- [ ] A command-line and URL-scheme interface (`screenshot://capture?region=…`) for scripts and Shortcuts
- [ ] Linux (Wayland portal + X11) port with the same keys and tools
- [ ] Localization, VoiceOver / Narrator labels on every control, and a high-contrast annotation palette

## Credits and license

ScreenShot is MIT licensed (see [LICENSE](LICENSE)).

It stands on the platform's own frameworks: ScreenCaptureKit, Vision, SwiftUI and AppKit on macOS,
and WinForms, GDI and `Windows.Media.Ocr` on Windows. Icons are SF Symbols on macOS and hand-drawn GDI+ glyphs on Windows.
The app icon is drawn by `tools/make-icon.swift`.

<div align="center"><br><img src="docs/icon.png" width="96" alt=""><br><sub>For people who explain things with screenshots.</sub></div>
