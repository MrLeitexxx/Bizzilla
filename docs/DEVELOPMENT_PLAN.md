# Bizzilla: development plan

*A modern remake of [Cstitch](https://github.com/kleintom/Cstitch) by Tom Klein.*
Status: approved 23 December 2026. Phases 0 to 6 are done for Windows and Android. Still to test by hand: the phase 1 speed test on a real phone (an emulator passed, but it runs at the PC's speed) and opening a PDF in Pattern Keeper. Linux is on hold, and its build has not been tried yet.

## 1. The plan in brief

Bizzilla turns a photo into a cross stitch pattern on Windows, Android and Linux, and works fully offline.

- **Technology:** Flutter, with one codebase for all three platforms.
- **Flow:** the original four stages stay: colours → compare → edit → pattern.
- **Save file:** a new open `.bizzilla` format that stores the *finished* pattern, so the future tracker can read it directly.
- **Backup:** optional Google Drive backup. The app never needs it to work.
- **Other apps:** exports OXS files and PDFs that stitch trackers can read.
- **Licence:** GPL version 3 or later, the same as Cstitch, with credit to its author and contributors.

We build it in eight phases. The first usable version, photo to PDF on Windows and Android, arrives at the end of phase 5.

### Decisions

| Decision | Status |
|---|---|
| Name | **Bizzilla**, Maltese for lace |
| Backup | **Google Drive** |
| Open Cstitch `.xst` projects | **Yes.** Proven with your example (see [FILE_FORMATS.md](FILE_FORMATS.md)) |
| App ID | **`com.leitex.bizzilla`**, matching `com.leitex.foilfolio`. No web domain needed |
| Code and website | **GitHub**, with GitHub Pages for the website, as for foilfolio. The code stays in a local Git repository until the end, then goes on GitHub |
| Technology | **Flutter** |
| Android distribution | GitHub first, Google Play decided in phase 8 (section 9) |

## 2. What Cstitch does, and what we keep

### Flow

```
 1 COLOURS         2 COMPARE           3 EDIT              4 PATTERN
 Open photo   →    Side by side   →    Paint, fill,   →    Symbols, preview,
 Pick colours      Choose square       replace,            export PDF
                   size                detail
      ↑                 ↑                   ↑
      └── go back at any time; each attempt is kept as a new version ──┘
```

Each photo can have several colour versions, each of those several squared versions, and each of those several patterns. That branching is one of Cstitch's best ideas and we keep it.

### Feature checklist

This is the definition of "keeps all the functionality". Version 1.0 needs every row. **All rows are built since phase 7.** The keys differ from Cstitch where Windows has its own habits. The help lists them.

**Stage 1: colours**

| Feature | Detail |
|---|---|
| Five colour modes | Number of colours to DMC (default), to Anchor, or any colour; all DMC; all Anchor |
| Picked colours | Tap the photo to add a colour, remove one, or clear the list. Kept in addition to the generated ones |

**Stage 2: compare**

| Feature | Detail |
|---|---|
| Side-by-side view | Any two images, linked zoom and scroll, hide a side, movable divider |
| Squaring | Median (default) or most common colour. Square size 1–50 pixels |
| Size calculator | Finished size in inches or cm for common fabric counts, plus a custom count |
| Delete a version | The original photo can't be deleted |

**Stage 3: edit**

| Feature | Detail |
|---|---|
| Change colour | Replace a colour everywhere |
| Draw | Paint squares by dragging |
| Fill | Fill a connected area |
| Detail | Mark squares, then recolour them from the photo using a set number of colours |
| Replace rare colours | Threshold from 1 to 100 squares, with a tick box for each suggestion |
| Colour chooser | From this square in the photo, the pattern's colours, DMC, Anchor, any image, or a free colour |
| Thread restriction | Any, DMC only, or Anchor only |
| Undo and redo | Unlimited, and saved with the project |
| Grid | On/off and colour |

**Stage 4: pattern**

| Feature | Detail |
|---|---|
| Symbols | Assigned automatically, changeable, with undo and redo |
| Views | Switch between symbols and colours; mini-map for moving around |
| PDF | Title, pattern and photo credits, licence text, photo page, colour page, page map, thread list with counts, and numbered pattern pages |
| Readable by tracker apps | New: the same PDF works on paper and in apps such as Pattern Keeper, with symbols as real text |
| PDF options | Symbol size, coloured border, bold line spacing (5–99), automatic portrait/landscape |

**Throughout:** save and open projects, recent files, image export, image information, zoom options, keyboard shortcuts, quick help, full help, and translations (the original has Italian).

### Mouse actions on a touch screen

Cstitch relies on three mouse buttons. Desktop keeps them; touch gets an equivalent for each.

| Action | Mouse | Touch |
|---|---|---|
| Use the current tool | Left click or drag | One finger |
| Pick up a colour | Right click | Long press |
| Choose from the photo's colours in a square | Middle click | Long press the square, then tap the colour swatch |
| Unmark a detail square | Right drag | "Erase marks" switch |
| Zoom and move | Wheel, drag with the middle button | Two fingers |

On phones, the side-by-side view becomes a swipe or "hold to see original" view. Tablets keep it side by side.

### Weaknesses we fix

| In Cstitch | In Bizzilla |
|---|---|
| The save file holds the photo and steps, not the pattern. Loading re-runs all processing, and separate code is kept for old versions | The finished pattern is saved directly |
| Saving overwrites the project file in place, so a crash could damage it | Write to a temporary file, check it, then swap; plus autosave |
| Symbols come from whichever fonts are installed, so they can change between computers | Symbols are bundled with the app and stored in the file |
| Colour matching adds up red, green and blue differences | Kept as "Classic"; a "Natural" mode was added, based on how we see colour |
| 454 DMC colours, with none of the newer 01–35 range | Thread lists become data files that are easy to update |
| Shows stitch counts only | Adds an estimate of skeins needed, in the list of threads on screen |

## 3. Technology choice

| Option | Windows / Android / Linux | Strengths | Weaknesses here |
|---|---|---|---|
| **Flutter** (recommended) | All three | Draws its own canvas, so patterns look the same everywhere. Mature packages for everything we need. Already installed on this PC and used in your foilfolio project | Fewer desktop conventions built in |
| Compose Multiplatform | All three | Modern, strong on Android | New language and tools for you; fewer ready-made PDF options |
| Tauri 2 | All three | Small downloads, fast Rust engine | Uses each system's web view, so drawing can differ; needs Rust *and* web code |
| .NET (Avalonia or MAUI) | Avalonia covers all three; MAUI has no official Linux support | Good Windows tooling | Android is Avalonia's less-travelled path |
| Qt 6 | All three | Closest to the original | C++ again, with harder Android builds. Likely the kind of stack you want to leave |

**Why Flutter:** the heart of this app is a large grid that must zoom, scroll and paint smoothly, by mouse or finger. Flutter suits that well, and you already have the tools and experience.

### Can Flutter handle large images efficiently?

Yes. The work never runs in the screen code, and there are three levels of speed available:

1. **Background workers (isolates).** Dart compiles to native machine code, and workers can process parts of the photo at the same time. The screen stays responsive.
2. **The graphics chip** draws the pattern, so zooming and scrolling don't depend on processing speed.
3. **Native code (C++ or Rust)** can be called directly from Flutter if a step is still too slow. Only that step would change.

I measured a simple, single-worker test on this PC with your 1920×1080 Naruto photo and 404 thread colours:

| Step | Time |
|---|---|
| Open the photo | 0.3 s |
| Match every pixel to a thread | 1.4 s |
| Build the 480×270 pattern | 0.2 s |
| **Total** | **about 2 s** |

That is before any optimisation. Phones will be slower and I haven't measured one, so testing on your phone is part of phase 1. Memory is the other limit: a 48-megapixel photo needs roughly 150–200 MB once opened, so very large photos will be reduced first, with a notice.

### Packages

All are free, open source and GPL-compatible. I checked platforms, licences and recent releases on pub.dev on 23 December 2026. Every package supports all three platforms, except `google_sign_in`, which we use only on Android.

| Need | Package | Licence |
|---|---|---|
| App state | None: Flutter's own `ChangeNotifier` is enough | – |
| Read photos | Flutter's built-in decoder, with `image` for writing and pixel work | MIT |
| Create PDFs | `pdf` | Apache 2.0 |
| Print and preview | None: the PDF opens in the system's own viewer, which prints | – |
| Project file container | `archive` | MIT |
| OXS and `.xst` files | `xml` | MIT |
| Open and save dialogs | `file_picker` | MIT |
| App folders | `path_provider` | BSD-3 |
| Settings | None: a small JSON file | – |
| File checksums | `crypto` | BSD-3 |
| Google sign-in | `google_sign_in` on Android; browser sign-in with `url_launcher` on Windows and Linux | BSD-3 |
| Google Drive transfer | `http` | BSD-3 |
| Store sign-in securely | `win32` with Windows' own encryption. Android keeps it itself | BSD-3 |

Projects are ordinary files, so there's no database. Symbols will come from an open font such as Noto Sans Symbols 2 (SIL Open Font License).

## 4. Structure

```
Bizzilla/
├─ apps/bizzilla/            The Flutter app: screens, touch, dialogs
├─ packages/
│  ├─ stitch_engine/          Colour choice, matching, squaring, editing
│  └─ bizzilla_format/       Read/write .bizzilla, .oxs and .xst
├─ data/threads/              DMC and Anchor lists
├─ docs/                      This plan, file format, credits
└─ test_images/               Free-to-use pictures for testing
```

Rules that keep this healthy:

1. **The engine and format packages contain no screen code.** They can be tested quickly, and the tracker can reuse them.
2. **A pattern is a grid with one entry per stitch.** Cstitch edits a full-size image where one stitch may be 2,500 pixels. A grid is simpler and faster.
3. **Every edit is a small reversible command.** Undo, redo and saved history all use the same mechanism.
4. **Slow work runs in the background,** with progress and a cancel button.

`bizzilla_format` is written from scratch without Cstitch code. That leaves you free to choose its licence later, for example so other apps can adopt the format.

## 5. The save file

The complete description is in [BIZZILLA_FORMAT.md](BIZZILLA_FORMAT.md).

A `.bizzilla` file is a ZIP containing readable JSON and images.

```
my-project.bizzilla
├─ manifest.json          Format version, project ID, list of charts
├─ preview.png            Thumbnail
├─ charts/<id>.json       FINISHED PATTERN: all a tracker needs
├─ project.json           Versions, settings, how each image was made
├─ history/<id>.json      Undo and redo
└─ source/original.jpg    The original photo, unchanged
```

**A tracker reads only `manifest.json` and `charts/`.** It never needs the photo, the history or any image processing.

### Example chart

```json
{
  "id": "0c5e…",
  "revision": 7,
  "title": "Fishing boat",
  "stage": "pattern",
  "width": 6,
  "height": 2,
  "fabric": { "name": "Aida", "countPerInch": 14, "color": "#FFFFFF" },
  "palette": [
    { "index": 1,
      "threads": [{ "brand": "DMC", "code": "310", "name": "Black", "strands": 2 }],
      "color": "#000000",
      "symbol": { "id": "triangle-filled", "path": "M0 10 L5 0 L10 10 Z" } },
    { "index": 2,
      "threads": [{ "brand": "DMC", "code": "307", "name": "Lemon", "strands": 2 }],
      "color": "#FDED54",
      "symbol": { "id": "circle", "path": "…" } }
  ],
  "fullStitches": [
    [[4, 1], [2, 2]],
    [[1, 0], [5, 2]]
  ],
  "partStitches": [],
  "backstitches": [],
  "ornaments": []
}
```

Each row of `fullStitches` lists `[how many, which colour]`. The first row is four black stitches, then two lemon. `0` means bare fabric.

### Why it's built this way

- **Symbols travel with the file** as shapes, so they look the same on every device.
- **`threads` is a list,** so blended threads fit later without changing the format.
- **Part stitches, backstitches and ornaments are reserved now.** Bizzilla won't create them at first, but imported patterns can contain them.
- **Versions are explicit.** Apps ignore fields they don't know and keep them when saving. A file from a newer major version gives a clear message instead of a crash.
- **Files are treated as untrusted.** Size limits and checks stop a damaged or malicious file from crashing the app.

### Working with other programs

The full research is in [FILE_FORMATS.md](FILE_FORMATS.md). In short, version 1.0 exports:

| Export | Reaches |
|---|---|
| **OXS**, an open format by the makers of MacStitch and WinStitch | Most trackers and design programs that open pattern files, including Cross Stitch Saga, StitchHub, MacStitch and WinStitch |
| **PDF**, one file for both uses | Paper, plus Pattern Keeper, Markup R-XP and other PDF-based trackers |
| **PNG**, one pixel per stitch | Anything that accepts a picture |

Our colour numbering follows OXS, where 0 is the fabric, which keeps conversion simple. None of these holds the photo, versions or undo history, so they are for sharing, not a replacement for our own format.

## 6. Preparing for the tracker

The tracker is a separate project, but these choices are made now because they're expensive to change later:

- **Progress lives in the tracker's own file,** not in the design. It refers to a chart by ID and revision.
- **Editing a design won't lose progress.** The tracker can compare revisions and keep every stitch that didn't change.
- **One import path.** Every supported program's file is converted to the same chart structure, starting with `.bizzilla` and OXS. OXS can also mark stitches as completed, so progress can be exchanged.
- **Other formats later,** such as Pattern Maker (`.xsd`) and PCStitch (`.pat`). Their makers don't document them, but open source readers exist that we can learn from.

## 7. Google Drive backup

**Principle:** projects are always saved on the device first. Backup is optional, off by default, and never blocks work.

- **Same approach as foilfolio.** You already have a working design for Android and Windows, which we can adapt. Linux uses the same browser sign-in as Windows.
- **Limited access:** Bizzilla asks only for `drive.file`, which covers files it created itself. It can't see the rest of the user's Drive.
- **Visible folder:** backups go in a `Bizzilla` folder the user can see and manage.
- **What happens:** changed projects upload after saving, or when the connection returns. Backups are separate files. The last 10 of each project from each device are kept, and older ones go to Drive's bin.
- **Restore:** choose a project and version. It opens as a copy and never overwrites silently.
- **Two devices:** if both changed a project, both copies are kept. This is backup, not live syncing.
- **Privacy:** projects contain the original photo, and the app says so before backup is turned on.

**What you'll need to do in phase 6:** register Bizzilla as its own project in Google Cloud, following the same steps as foilfolio. That includes a home page and privacy policy, which GitHub Pages can host.

**Open source point:** the Google client values stay out of the public repository, as in foilfolio. Anyone building their own copy registers their own.

## 8. Phases

Each phase ends with something you can try. Size is relative effort.

| Phase | Size | What we build | Finished when |
|---|---|---|---|
| **0. Foundations** | S | Git repository, project structure, licence, credits, automated builds | An empty app builds for Windows, Android and Linux |
| **1. Engine** | L | Thread data, colour choice, matching, squaring, all editing operations, basic `.xst` reading | Your Naruto project rebuilds with the same threads and counts as Cstitch, and speed is acceptable on your phone |
| **2. Save file** | M | `.bizzilla` read/write, safe saving, autosave, OXS export, written format guide | Projects survive save and reopen unchanged; damaged files fail safely |
| **3. Colours and compare** | M | Stages 1 and 2, size calculator, zoom | You can turn a photo into a squared pattern on PC and phone |
| **4. Editor** | L | Stage 3: tools, colour chooser, undo, touch controls | Every stage 3 checklist row works by mouse and by touch |
| **5. Pattern and PDF** | L | Stage 4: symbols, mini-map, PDF, PNG | You can print a pattern and stitch from it, and Pattern Keeper opens the same PDF. **First usable version** |
| **6. Google Drive** | M | Sign-in, backup, versions, restore | Delete a project, restore it on another device, and it's identical |
| **7. Completeness** | M | Opening `.xst` projects with their full history, help, shortcuts, translations, accessibility | Every row in the section 2 checklist is ticked |
| **8. Release** | M | Installers, website text, beta testing, fixes | Version 1.0 is public |

The automated builds start once the project is on GitHub. Until then, checks and the Windows and Android builds run on the development PC. **Linux is on hold:** work focuses on Windows and Android for now. The code avoids anything that rules Linux out, but nothing is built or tested there until we pick it up again.

### After 1.0

Ideas to choose from once the original's features are complete:

- crop, rotate and adjust the photo before starting
- choose a finished size and let the app work out the square size
- start from a blank canvas
- selection, copy, mirror and text tools
- backstitch and part stitches
- remove isolated single stitches ("confetti")
- mark which threads you own
- the companion tracker

### Testing

- **Against the original:** run the same pictures through Cstitch, export its images, and compare them with ours stitch by stitch.
- **On every change:** engine, file format and undo tests. Once the project is on GitHub, these and the builds for all platforms run automatically.
- **By hand each phase:** one real project on your PC and phone.
- **In other apps:** open our OXS and PDF exports in at least Pattern Keeper and one OXS app before 1.0.
- **By a stitcher:** before 1.0, someone stitches a small pattern from the PDF.

## 9. Open source and publishing

- **Licence:** Cstitch's source says GPL "version 3, or (at your option) any later version". Bizzilla reuses its methods and thread data, so it uses the same licence. Anyone may use, change and share it, provided they pass on the same rights and the source.
- **Credits** in the README and About page: Tom Klein (author), Simon Norberg (thread list, colour selection by thread number, 1:1 squaring) and Michele Marino (Italian translation).
- **Not official:** we state clearly that Bizzilla is a separate project. A courtesy message to Tom Klein before release would be a nice gesture.
- **Threads:** DMC and Anchor don't publish official screen colours. We keep the original's notice that colours are approximate and that neither company endorses the app.
- **Android:** Google is introducing developer verification for apps installed outside the Play Store too. It began in four countries in September 2026, with wider rollout planned from 2027. The free account is limited to 20 devices; the full one costs $25. Check the current rules in phase 8.

## 10. Risks

| Risk | What we do |
|---|---|
| Processing is too slow on phones | Test in phase 1; reduce very large photos; native engine as a fallback |
| Large photos use too much memory | Limit working size on phones and explain it in the app |
| Results differ from Cstitch | Compare against real Cstitch output from phase 1 |
| `.xst` projects don't rebuild exactly | Your example matched on every stitch. Still to test with real files: edited projects, older versions and other colour modes. The app warns if the photo's colour count differs from the one stored |
| Some phone photo formats, such as HEIC, may not open | A HEIC photo opened on Android 17 and on one Windows 11 PC. Older Android versions and other PCs still need a test |
| Google changes its sign-in rules | Backup is separate from the rest of the app; saving a file by hand always works |
| The name: "Bizilla" (one z) appears in US trademark records for business-sale software. I found no cross stitch app called Bizzilla | Check trademarks and app stores before the first public release. Keep the name in one place in the code so it's easy to change |
| Test files with copyrighted artwork, such as the Naruto example, become public | `docs/examples/` is excluded from Git; the public repository uses free pictures |
| A shared project reveals where a photo was taken | The file holds the original photo, which can include its location. Say so before sharing or backing up, and offer to leave that out |
| The project grows too large | Nothing beyond the section 2 checklist before 1.0, unless listed under "Weaknesses we fix" |

## 11. Next step

1. Run the speed test on a real phone.
2. Open an exported OXS file in a few other programs.
3. ~~Open an exported PDF in Pattern Keeper.~~ Done on 23 December 2026: the Naruto pattern imports and looks good.
4. Have a native speaker read the Italian texts in `apps/bizzilla/lib/l10n/app_it.arb`.
5. Phase 8, release.

## Sources

- Cstitch source code, version 0.9.8, and its built-in documentation
- [OXS format specification](https://www.ursasoftware.com/OXSFormat/)
- [Google Drive permissions](https://developers.google.com/workspace/drive/api/guides/api-specific-auth) and foilfolio's Google setup guide
- [Android developer verification](https://support.google.com/android-developer-console/answer/16561738)
- [Bizilla trademark records](https://trademarks.justia.com/owners/bizilla-com-llc-1660733)
- Package details from [pub.dev](https://pub.dev)
