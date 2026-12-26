# Roadmap: after 1.0

Requested 24 December 2026, and released in version 1.1.0 on 25 December 2026. Mostly ordered from least to most involved. Phases 0–8 are in [DEVELOPMENT_PLAN.md](DEVELOPMENT_PLAN.md#8-phases).

☐ not started · ◐ in progress · ☑ done

| Phase | Feature | Size | Planned for |
|---|---|---|---|
| 9 | ☑ Crop, rotate and adjust the photo | Medium | 1.1 |
| 10 | ☑ Exact finished size | Medium | 1.1 |
| 11 | ☑ Remove confetti | Small to medium | 1.1 |
| 12 | ☑ Start from a blank canvas | Medium | 1.1 |
| 13 | ☑ Select, copy, mirror and text | Large | 1.1 |
| 14 | ☑ Backstitch and part stitches | Very large | 1.1 |

**For every phase**

- Projects from older versions still open. If version 1.0 can't show something in a new project, it says so or leaves it out, but never loses or damages it.
- Every change to a pattern can be undone, also after saving and opening the project again.
- It works with a mouse, with fingers, on a small phone, with large text, in English and Italian, and without internet.
- The built-in help, the website and the format description are updated.

## Phase 9: crop, rotate and adjust the photo

A button in the Colours step opens a screen for the photo: turn, straighten, crop (freely or to a common frame shape), brightness, contrast and colour strength.

- The project stores the adjusted photo. Version 1.0 can therefore open it, and what was cut off isn't in a project that someone shares.
- Until the project is closed, adjusting starts again from the original photo, so repeated changes don't reduce the quality.
- Versions and patterns belong to one photo. If there are any, adjusting starts a new project and leaves the old one as it is.

Steps:

- ☑ The calculations, in `stitch_engine`, with tests
- ☑ The screen
- ☑ Help, tests on small screens and with large text
- ☑ Try it on a real phone

## Phase 10: exact finished size

The size calculator in the Compare step already works out a square size, but only in whole pixels. A photo 800 pixels wide can become 114 or 133 stitches wide, not 120. The smaller the photo, the larger the steps, so this matters more after cropping.

The dialog behind the ruler button now takes the number of stitches, or a size on the chosen fabric.

- The stitches divide the whole photo evenly, so some take one pixel more than others.
- A new field, `exact`, says so. `squareSize` stays a whole number, rounded down, so 1.0 opens the project and never reads outside the photo. There, the Detail tool doesn't work on such a pattern.
- There can't be more stitches than pixels.

## Phase 11: remove confetti

A button in the Edit step finds single stitches, or groups of up to 10, that have no neighbour of the same colour. They get the colour around them that is most like their own. The screen shows the result and how many stitches change, before anything happens.

- Stitches that touch at a corner belong together, so thin slanted lines stay.
- Groups that differ strongly from everything around them stay too, such as the light in an eye. The user can switch that off.

## Phase 12: start from a blank canvas

A button on the start screen asks for a name, a size, the fabric and the threads, and opens an empty pattern in the Edit step. Colours and Compare don't appear, and neither does anything else that needs a photo.

- The project holds a plain white picture with one pixel for each stitch as its photo, so 1.0 opens it like any other. The field `blankCanvas` tells later versions to leave out the photo. Version 1.0 keeps that field.
- An eraser, for Draw, Fill and Replace, leaves bare fabric. Bare squares have a dot in the Edit step, to tell them from white stitches.

## Phase 13: select, copy, mirror and text

A new tool in the Edit step selects a rectangle. Its stitches can be moved, copied, mirrored, turned or taken out. Text is written in simple stitch letters, 7 stitches tall or a multiple of that, including Maltese ones such as ħ, ġ and ż.

- What is moved, pasted or written floats above the pattern until the user presses Place. That is one step to undo. Choosing another tool, going to another step or saving also places it, so that nothing gets lost.
- Bare squares in a copy leave what is under them as it is.
- What was copied can be pasted into another project, until the app closes.
- With an area selected, Remove single stitches changes only that area.

## Phase 14: backstitch and part stitches

- ☑ The Draw tool makes full, three-quarter, half and quarter stitches, and backstitch from corner to corner. The eraser takes out the same
- ☑ A square can hold several colours, such as three quarters of one and a quarter of another
- ☑ Undo, copying, mirroring, turning, replacing colours and rare colours take them into account
- ☑ In every view, in the enlarged picture, in the thread list with skeins, in OXS and in the PDF, which has a separate list for backstitch
- ☑ Projects still open in version 1.0. It doesn't show these stitches, but keeps them
- ☐ Try the PDF in Pattern Keeper again. It only knows full stitches

Ideas for later: lines from the middle of a square, beads and knots.

## Version 1.2: symbols that can't be mistaken

Asked for and released on 25 December 2026, because many symbols were another one turned.

- ☑ 115 different shapes, and the same ones on a disc, in a circle or with corners for patterns with more colours
- ☑ A test compares every two shapes, turned in steps of 15° and mirrored
- ☑ Existing patterns, and those from Cstitch, keep their symbols, in case someone is already stitching. Versions 1.0 and 1.1 open new patterns, but show other symbols for the ones they don't know

## Phase 15: outlines and edges from the photo

☑ Released in version 1.3.0 on 25 December 2026.

A button in the Compare step shows the next pattern with details that full stitches can't show. Each has a switch and a slider from fewer to more, and the result can be compared with the photo and with full stitches only. Patterns made without that button stay as they were.

- Thin dark lines become backstitch. They are taken out of the photo before the squares get their colours, so that they aren't stitched twice. It works best for drawings, cartoons and logos, with squares of 5 pixels or more. Small squares are enlarged before looking, so that thin curved lines can be followed. Lines wider than about half a square stay full stitches, unless the user asks for more.
- Squares on a slanted edge become a three-quarter and a quarter stitch, if that is clearly better and both colours go on beside the square.
- Half stitches are left out, because nothing in a photo shows where someone would want them. So are outlines that aren't in the photo.
- Steps: ☑ calculations with tests, ☑ screen, ☑ help in the app, ☑ try it with real pictures, ☑ website

## Not planned yet

- Show the backup to Google Drive again. It is finished, but hidden since version 1.3.1 (26 December 2026, [GOOGLE_SETUP.md](GOOGLE_SETUP.md))
- Mark which threads you own
- The companion stitch tracker, a separate app ([section 6](DEVELOPMENT_PLAN.md#6-preparing-for-the-tracker))
- Import of PCStitch and Pattern Maker files, mainly for the tracker ([FILE_FORMATS.md](FILE_FORMATS.md))
- Linux: the code builds there, but nobody has tested it
