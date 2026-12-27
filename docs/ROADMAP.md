# Roadmap: after 1.0

Phases 9–14 were requested on 24 December 2026 and released in version 1.1.0 a day later. Phases 16–27 were added on 27 December 2026: first the quick wins and opening OXS files, then the rest from least to most work. Phases 0–8 are in [DEVELOPMENT_PLAN.md](DEVELOPMENT_PLAN.md#8-phases).

☐ not started · ◐ in progress · ☑ done

| Phase | Feature | Size | Planned for |
|---|---|---|---|
| 9 | ☑ Crop, rotate and adjust the photo | Medium | 1.1 |
| 10 | ☑ Exact finished size | Medium | 1.1 |
| 11 | ☑ Remove confetti | Small to medium | 1.1 |
| 12 | ☑ Start from a blank canvas | Medium | 1.1 |
| 13 | ☑ Select, copy, mirror and text | Large | 1.1 |
| 14 | ☑ Backstitch and part stitches | Very large | 1.1 |
| 15 | ☑ Outlines and edges from the photo | Large | 1.3 |
| 16 | ☑ Highlight one colour | Small | 1.4 |
| 17 | ☑ Fabric colour | Small | 1.4 |
| 18 | ☑ Lines, rectangles and circles | Small to medium | 1.4 |
| 19 | ☑ Open OXS files | Medium | 1.4 |
| 20 | ☑ More thread brands | Medium | 1.5 |
| 21 | ☑ Symmetry while drawing | Small to medium | 1.5 |
| 22 | ☑ Change the canvas size | Medium | 1.5 |
| 23 | ☑ Use only my threads | Medium | 1.5 |
| 24 | ☑ Saved motifs and borders | Medium | 1.5 |
| 25 | ☑ More lettering | Medium | 1.5 |
| 26 | ☑ French knots and beads | Medium to large | 1.4 |
| 27 | ☑ Blended threads | Large | 1.5 |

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

Idea for later: lines from the middle of a square. French knots and beads came with phase 26.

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

## Phase 16: highlight one colour

☑ Released in version 1.4.0 on 27 December 2026.

A light bulb in the Edit and Pattern steps makes everything but one colour fade, so that it's easy to see where it is used.

- Shows full stitches, part stitches and backstitch of that colour.
- Only changes what is on the screen, not the pattern.
- The rest fades to white, or to dark grey if the colour itself is light.

## Phase 17: fabric colour

☑ Released in version 1.4.0 on 27 December 2026.

Choose the colour of the fabric, from usual ones or any other, and see the design on it.

- It is the same for all patterns of a project. The project format and the OXS export already had a place for it.
- Bare squares show the fabric in every view and in saved pictures. The chart in the PDF stays white, so that it is easy to read and doesn't waste ink.
- A photo's background becomes bare fabric with Replace and the eraser. The help explains it.

## Phase 18: lines, rectangles and circles

☑ Released in version 1.4.0 on 27 December 2026.

With Draw, choose a shape and drag from one end to the other. Rectangles, circles and ovals can be an outline or filled. Shift makes lines straight, and other shapes as wide as they are tall.

- The shape can be seen while dragging, and is one step to undo.
- Works with full stitches, and with the eraser. Straight backstitch lines can already be drawn.

## Phase 19: open OXS files

☑ Released in version 1.4.0 on 27 December 2026.

Open a project also opens `.oxs` files from other cross stitch programs, and starts a new project from them. The original file stays as it is.

- The project has no photo, so it works like a blank canvas: only the steps Edit and Pattern.
- Reads full and part stitches, backstitch, thread names and numbers, and the fabric. Unknown threads keep their name and colour.
- OXS doesn't store the drawings of symbols, so the pattern gets Bizzilla's own.
- Reads French knots and beads since phase 26.
- Says what it can't show, such as buttons, rather than leaving it out silently.
- Files come from strangers, so damaged and very large ones are refused with a clear message.
- Threads that Bizzilla knows get the colours of its own lists, because every program shows them a little differently.
- What Bizzilla exports opens again unchanged. Also tested with files from the programs of Ursa Software and DP Software, Embroiderly and two converters.
- The reader goes in `bizzilla_format`, so that the stitch tracker can use it too.

## Phase 20: more thread brands

☑ Released in version 1.5.0 on 27 December 2026.

DMC, Anchor, Madeira and Cosmo. The number of colours, the colour chooser and matching to the nearest thread work for every brand.

- DMC has the newer threads 01 to 35 too.
- Anchor has names, and better colours. About 50 colours from Cstitch were clearly wrong, so photos could get unsuitable threads.
- On the colours screen, a list of brands and a switch for all colours replace the list of five modes.
- Cstitch projects open with the lists of Cstitch, so they look as they did there.
- Where the lists come from: [data/threads/README.md](../data/threads/README.md).
- **Not added:** Sullivans and J&P Coats, because the only free list gives them the colours of similar DMC threads. No free list with colours was found for Weeks Dye Works, Gentle Art, Classic Colorworks or Mill Hill beads.

## Phase 21: symmetry while drawing

☑ Released in version 1.5.0 on 27 December 2026.

What you draw also appears mirrored left and right, top and bottom, or both. For ornaments, borders and snowflakes.

- The middle can lie on a line or on a row of squares, and shows on the pattern. A tap or a drag moves it.
- Also works for part stitches, which turn to the right corner, for backstitch, French knots and beads, for the shapes of phase 18, and for Fill and the eraser.
- Everything a stroke draws is one step to undo.
- It isn't saved in the file. Another pattern starts with its own middle.

## Phase 22: change the canvas size

☑ Released in version 1.5.0 on 27 December 2026.

Add or take away rows and columns on each side of a pattern, or trim the bare fabric around it. It's in the menu of the Edit step, beside the fabric colour.

- A preview shows the new edges, and what would be cut off is counted before you agree.
- It is one step to undo, also after saving and opening the project again.
- The photo stays behind the squares that were made from it, for Detail, picking colours and comparing. Squares that were added have none.
- Finished patterns keep their size until you update them, as with any other change.
- Version 1.4 opens such projects with every stitch, but without the steps to undo. Tested with the released version.

## Phase 23: use only my threads

☑ Released in version 1.5.0 on 27 December 2026.

Mark the threads you own, and make a pattern from only those.

- A list of your threads by brand, with a search, and the number of skeins if you want.
- In the Colours step: choose from all threads, or only your own. The Edit step then keeps to them too, and a list of colours can show only yours.
- In the Pattern step: a shopping list of what is missing. Ticking a thread there also marks it as yours.
- The list belongs to the device, not to a project. It can be saved and opened as a file, to move it to another device. That is a table with the columns brand, number, name and skeins (`.csv`), which spreadsheets can open and change too.
- From a few threads, the nearest colour is chosen, rather than one of a similar hue as in Cstitch. Otherwise red could become black.

## Phase 24: saved motifs and borders

☑ Released in version 1.5.0 on 27 December 2026.

Save a selected area as a motif, and place it in any project. A border repeats a motif around the edge.

- Builds on Select and Copy. What is placed floats until the user presses Place.
- A border goes around the whole pattern or a selected area. The user chooses the room between the motifs and at the edge, whether they turn along the sides, and whether there is one in each corner.
- Saved motifs belong to the device, not to a project. They can be saved and opened as OXS files, which other programs can use too.
- 9 motifs and 7 borders come with the app. They were drawn for Bizzilla. None are copied from other programs.
- Text and motifs are together in a menu called Insert, so that the controls on a phone keep their size.

## Phase 25: more lettering

☑ Released in version 1.5.0 on 27 December 2026.

- Text from the fonts on the device, turned into stitches, with capitals from 5 to 100 stitches tall. Phones have few fonts, so the user can add font files too. Those belong to the device, not to a project.
- The letters stand exactly between two rows, and the text moves by less than a stitch to where it's sharpest. A setting makes thin lines thicker, or thick ones thinner.
- The app says which characters a font doesn't have.
- Letters in backstitch, for small text, with French knots for the dots. Capitals are 5 squares tall. They were drawn for Bizzilla, and have the same characters as the stitch letters.
- The stitch letters stay, because fonts are hard to read below about 12 stitches.
- The last choice is remembered.

## Phase 26: French knots and beads

☑ Released in version 1.4.0 on 27 December 2026, before the phases above it because it was asked for.

Small round stitches for eyes, berries and other details, anywhere on the corners, edges or middle of squares.

- Two more kinds of stitch for the Draw tool. A tap puts one there, and a drag shows it until the finger lets go. The eraser takes both.
- They use the symbols of their colours: a knot in a ring, and a bead in a double one. On the pattern without symbols, a bead has a hole.
- The PDF has a list of its own with the number of each. On the chart they are drawings instead of text, so that tracker apps don't take them for full stitches.
- Undo, copying, mirroring, turning, highlighting and replacing colours take them into account.
- OXS files are read and written with them, also with the size of beads.
- Older versions open the project and keep them, but don't show them. Tested with version 1.3.1. Undo steps from before are lost if an older version saves the project.

A bead has a colour of the pattern, not a bead number. Lists of beads would need the same permission as those of phase 20. Beads from another program's file keep their number.

## Phase 27: blended threads

☑ Released in version 1.5.0 on 27 December 2026.

Stitch with one strand each of two colours, for shades that no single thread has.

- By hand, as a colour to choose while editing: any two threads of a brand.
- For a photo, up to 30 blends of the threads chosen for it, so there is nothing more to buy. None unless the user asks, because blends are more work to stitch.
- Follows "use only my threads", if that is on.
- Skeins, the shopping list, the PDF and OXS count both threads. OXS has no field for a second thread that every program reads, so both numbers are in one line.
- Older versions open patterns with blends, and keep them.
- Pattern Keeper can't read both numbers of a blend from a PDF. It asks for them, because the PDF writes blends in a way that it doesn't take for a single thread. Tested in the app itself.

## Not planned yet

- Show the backup to Google Drive again. It is finished, but hidden since version 1.3.1 (26 December 2026, [GOOGLE_SETUP.md](GOOGLE_SETUP.md))
- The companion stitch tracker, a separate app ([section 6](DEVELOPMENT_PLAN.md#6-preparing-for-the-tracker))
- Import of PCStitch and Pattern Maker files, mainly for the tracker ([FILE_FORMATS.md](FILE_FORMATS.md))
- Linux: the code builds there, but nobody has tested it
