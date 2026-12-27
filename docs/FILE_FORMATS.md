# File formats: what other cross stitch programs use

Researched 23 December 2026. This guides what Bizzilla exports, and what the future tracker imports.

## The answer

**No single file opens everywhere, but two together reach almost every tracker we found:**

1. **OXS** (Open Cross Stitch): an open, documented format that most apps with file import can read.
2. **A PDF with real text symbols:** for the apps that read only PDFs, most importantly Pattern Keeper.

We build both for version 1.0.

## Which apps read what

"Yes" means at least one source says so. "?" means sources conflict. Blank means I found no claim, which isn't proof that it doesn't work.

### Progress trackers, and apps that include one

| App | Runs on | PDF | OXS | XSD | PAT | Covered by |
|---|---|---|---|---|---|---|
| Pattern Keeper | Android | Yes | | | | PDF |
| Markup R-XP | Android, iPhone, iPad | Yes | ? | | | PDF |
| Cross Stitch Saga | iPhone, iPad; Android availability unclear | No | Yes | Yes | Yes | OXS |
| StitchHub | iPhone, iPad | Yes | Yes | Yes | Yes | Both |
| MyCozyApp | iPhone, iPad | Yes | Yes | Yes | | Both |
| Crosstela | iPhone, iPad, Mac | Yes | Yes | Yes | Yes | Both |
| Stitchwork | iPhone, iPad, Mac | Yes | Yes | | | Both |
| Evenweave | iPhone, iPad, Mac | Yes | | | | PDF |
| MobiStitch | iPad | | Yes | | | OXS |
| Cross Stitch Paradise | Android | Through a converter | ? | Yes | | OXS, to be tested |
| Stitchmate | Browser, Windows, Mac | ? | Yes | Yes | Yes | OXS |
| Xstitchify | Browser | | Yes | Yes | Yes | OXS |
| Knytstudio | Browser | Yes | Yes | | | Both |
| StitchThis | Browser | Yes | Yes | | | Both |
| Crosserly | Browser | Yes | Yes | | | Both |

Stitchly is popular, but its tracker is reported to work only with its own patterns. I found no import information for X-Stitch Tracker or Magic Needle.

### Design programs

| Program | Runs on | Own format | Also opens |
|---|---|---|---|
| WinStitch / MacStitch | Windows, Mac | `.chart` | OXS, PAT (versions 4–7) |
| PCStitch | Windows | `.pat` | Nothing else reported |
| Pattern Maker (no longer sold) | Windows | `.xsd` | Nothing else reported |
| Cross Stitch Professional | Windows, Mac | `.xsp` | PAT (versions 5–7). OXS's author says it also supports OXS |
| KXStitch | Linux | `.kxs` | PAT |
| Embroiderly (open source) | Windows, Mac, Linux | `.embproj` | OXS, XSD |
| FlossCross | Browser | `.fcjson` | OXS |
| Stitch Fiddle | Browser | Online | OXS |

## What Bizzilla will support

| Format | Export | Import | When | Why |
|---|---|---|---|---|
| `.bizzilla` | Yes | Yes | 1.0 | Our full project |
| **OXS** | **Yes** | Yes | Export 1.0, import 1.4 | Widest reach of any pattern file. Can also mark stitches as done |
| **PDF** | **Yes** | No | 1.0 | One file for paper and for tracker apps. The only chart file Pattern Keeper mentions |
| PNG, one pixel per stitch | Yes | Yes | 1.0 | Works in anything that accepts a picture, though thread numbers are lost |
| `.xst` (Cstitch) | No | Yes | 1.0 | Your existing projects |
| PAT (PCStitch 7) | Maybe | For the tracker | After 1.0 | The layout is known from open source readers. Export mainly helps PCStitch owners |
| XSD (Pattern Maker) | No | For the tracker | After 1.0 | Open source readers exist, but I found no open source writer |
| XSP, SAGA, DIZE, CHART | No | No | – | I found no public documentation. Apps that read them generally also read OXS |

Exporting PAT and XSD adds little: apart from PCStitch, Pattern Maker, KXStitch and possibly Cross Stitch Paradise, programs that open them were also reported to open OXS.

## Making a PDF that Pattern Keeper can read

Pattern Keeper says it can't give strict rules for PDFs. This list combines its own export advice with a guide by Stitch Maker, a pattern maker whose PDFs are designed for it.

| Rule | Source |
|---|---|
| Symbols must be real text in an embedded TrueType font. Test: you can select a symbol in a PDF reader | Pattern Keeper |
| Thread list columns headed exactly **Number** and **Name** | Pattern Keeper |
| Thread numbers written like `DMC 310` | Shown in Pattern Keeper's example |
| A4 or Letter, portrait | Pattern Keeper |
| Fewer than 100 stitches across a page, ideally about 60 | Pattern Keeper |
| No small preview of the chart with a grid, as it can be mistaken for the chart | Pattern Keeper |
| Each thread on one line of the list | Stitch Maker |
| No more than 999 stitches per side | Stitch Maker |
| Full stitches only; backstitch and part stitches aren't supported | Pattern Keeper |
| The symbol font must state how tall its letters are (`CapHeight`). If not, only the lower half of each symbol shows in the thread list | Tested, 27 December 2026 |
| A blend is written `Blend DMC 310 + 3799`. Pattern Keeper then asks for both numbers. If the text starts with `DMC 310`, it silently shows only that thread. 16 ways to write or lay out a blend were tried, and none filled in both | Tested, 27 December 2026 |
| Part stitches count as stitches of their colour, and show as small symbols. French knots and beads show as black dots, and aren't counted | Tested, 27 December 2026 |

**Cstitch's own PDFs don't meet this.** It draws every symbol as a small picture, so an app can't read them as text. Its list also uses the headings Count, Code and Name. So we don't copy its PDF exactly. We make **one PDF that suits both paper and apps**:

| Part of Cstitch's PDF | In Bizzilla |
|---|---|
| Symbols drawn as pictures | Real text, which also prints more sharply |
| Automatic portrait or landscape | Portrait by default; landscape optional, with a warning |
| Any number of stitches per page | About 60 across by default; adjustable, with a warning at 100 or more |
| Headings Count, Code, Name | Symbol, Number, Name, Count |
| Colour picture with grid lines | Kept, without grid lines |
| Page map drawn as a grid | Kept if apps ignore it; otherwise written as text, such as "page 5: columns 61-120, rows 1-80" |
| Photo page, title, credits | Kept |
| Coloured border around symbols | Kept as an option, off by default |

If testing shows that something useful on paper confuses an app, it becomes an on/off option rather than a second style.

We must test the result in Pattern Keeper itself, on an Android phone, before calling it compatible.

## Writing OXS files

The OXS description doesn't say whether squares count from 0 or 1. We count from 0: in example files from two different programs, the margins only come out equal that way, and a third file starts at 0.

The export follows the published description, and other programs open it. Our tests read it back too.

If a square is divided along a diagonal, the description doesn't say which side is the three-quarter stitch. Bizzilla adds an attribute of its own, `threequarter`, with 1 for the left side (`palindex1`) or 2 for the right. Without it, the left side is the larger.

## Reading OXS files

Real files differ from the description in ways that the reader allows for:

- Numbers with a comma, such as `14,5`.
- Threads without the brand. Bizzilla compares the numbers and colours with its own lists to find the brand.
- The same thread twice in the list of colours, or colours that no stitch uses.
- No size, or no fabric in the list of colours.
- Text that isn't UTF-8.
- French knots and beads anywhere in a square, not only on corners and in the middle. Sizes such as `bead3mm` are kept. Two in the same place become one, and the user is told.

If squares count from 1, the last ones would be outside the pattern and nothing would be at 0. Then everything moves by one. We haven't seen such a file yet.

Files of more than 200 MB aren't opened. A full pattern of 2000 by 2000 stitches takes about 175 MB.

## Limits to warn about when exporting

- **Colours:** PCStitch 7 stores the colour in one byte, which allows about 254 colours. Your Naruto example uses 294.
- **Symbols:** every colour needs its own character in our symbol font. Cstitch gets extra symbols by adding circles and corner lines, so our font contains those combinations.
- **Thread names:** programs match threads by text such as `DMC 310`, so we must write brands and numbers in the usual form.
- **Lost information:** OXS and PDF don't hold the photo, versions or undo history. The export screen will say so.

## Opening Cstitch projects: tested with your example

I wrote a small throwaway test that opens `naruto.xst`, rebuilds the pattern, and compares it with the thread list in `naruto.pdf`.

| Attempt | Threads (Cstitch: 294) | Stitches on a different thread |
|---|---|---|
| Dart's own JPEG reader | 290 | at least 1,794 (1.4%) |
| Windows' JPEG reader | 294 | at least 435 (0.3%) |
| Windows' reader, with DMC colours in Cstitch's list order | **294** | **0: every thread count is identical** |

**Phase 1 check, with the real engine:** all 129,600 stitches have the right thread in the right place. The PDF shows a small picture for every stitch, so its chart could be compared square by square. Flutter's own decoder read the photo exactly as Cstitch did, on Windows and on an Android 17 emulator.

Edited projects, older versions and the other colour modes are tested only with small files made for that purpose, not with real projects.

What it teaches us:

1. **Read photos with the system's decoder.** Different JPEG readers vary by up to 4 levels of brightness per colour, which is enough to change threads.
2. **Ties matter.** When two threads match equally well, Cstitch takes the first in its list. The `.xst` file stores colours in a different order, so we must restore the original order.
3. **Cstitch projects can probably change by themselves.** Cstitch rebuilds from that stored order on opening, so reopening this project may move about 435 stitches. Bizzilla stores the finished pattern, so it doesn't have this problem.
4. **We can check ourselves.** An `.xst` stores the photo's number of colours (364,692 here). If ours differs, the photo was read differently, and the app warns the user.

### Symbols

An `.xst` stores only a number for each symbol. Cstitch counts through a list of 242 characters, then the same list with a circle, then with corners. Your example's PDF shows that order, and samples from every page of it match ours.

- Many of Cstitch's symbols are the same shape turned or mirrored. New Bizzilla patterns don't use those since version 1.2, but projects from Cstitch keep them, to match what was printed.
- Bizzilla gives a colour with Cstitch's blank symbol another one, because apps can't read blank squares.
- Cstitch drew the characters with whichever fonts the computer had. An old project made on another computer may have been printed with other symbols, so compare a few before continuing from paper.

## Confidence

- **Strong:** OXS structure (published specification), Pattern Keeper's advice (its own site), `.xst` (source code and your file).
- **Medium:** StitchHub, MyCozyApp, Markup R-XP and FlossCross (their own listings).
- **Weaker:** most other rows come from comparison pages, often written by a competitor. We should test the important ones with real exported files.

## Sources

- [OXS specification](https://www.ursasoftware.com/OXSFormat/)
- Pattern Keeper: [WinStitch export advice](https://help.patternkeeper.app/help/exporting-charts-from-winstitch-macstitch), [for designers](https://patternkeeper.app/for-designers/), [FAQ](https://patternkeeper.app/faq/)
- [Stitch Maker's Pattern Keeper guide](https://cross.stitch-maker.com/en/guides/pattern-keeper)
- App listings: [Cross Stitch Saga](https://apps.apple.com/us/app/cross-stitch-saga/id1440279996), [Markup R-XP](https://apps.apple.com/us/app/markup-r-xp/id1559524491), [StitchHub](https://apps.apple.com/us/app/stitchhub-cross-stitch/id1638915175), [MyCozyApp](https://apps.apple.com/app/id6739543638), [FlossCross](https://flosscross.com/)
- Comparisons: [Crosstela](https://crosstela.com/library/apps/), [Stitchmate](https://stitchmate.app/compare), [Knytstudio](https://www.knytstudio.com/blog/cross-stitch-progress-tracker-apps), [Crosserly](https://crosserly.com/blog/best-cross-stitch-apps), [xstitch-patterns.net](https://xstitch-patterns.net/blog/cross-stitch-saga-guide/), [Punto y Arte](https://puntodecruzyarte.com/en/blogs/noticias/cross-stitch-software-comparison), [StitchThis](https://stitchthis.io/blog/cross-stitch-pattern-format-conversion)
- Open source readers: [Embroiderly](https://github.com/embroidery-space/embroiderly) (GPL-3.0) and its [format notes](https://github.com/embroidery-space/xsp-specs) (MIT), [KXStitch](https://github.com/KDE/kxstitch), [StitchHaven](https://github.com/dannyelson82/stitchhaven) (GPL-3.0)
