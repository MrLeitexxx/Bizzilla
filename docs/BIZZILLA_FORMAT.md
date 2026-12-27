# The `.bizzilla` file format

Version 1.0. For developers whose apps read or write Bizzilla projects.

If you use Dart, the `bizzilla_format` package does all of this for you. Its `BizzillaFile.decodeCharts` reads just the charts.

## Reading a pattern

A `.bizzilla` file is an ordinary ZIP file. To show a pattern for stitching:

1. Open `manifest.json`. Check that `format` is `"bizzilla"` and `version.major` is 1.
2. Choose a chart from `charts`. Prefer those with the stage `pattern`; the ones with `draft` are still being edited and may lack symbols.
3. Open the chart's `file`.

You don't need any other part of the file.

## Contents

| File | Contents | Needed to stitch |
|---|---|---|
| `manifest.json` | What kind of file this is, and a list of charts | Yes |
| `charts/<id>.json` | One finished grid of stitches each | Yes |
| `preview.png` | Small picture of the project. Optional | No |
| `project.json` | How the charts were made from the photo | No |
| `history/<id>.json` | Undo and redo steps of a chart. Optional | No |
| `source/original.*` | The photo that the versions are made from. If the user cropped or adjusted it, only the result is here. Otherwise it’s the original file, without its GPS location | No |

**Privacy:** projects from other apps, or from early test versions, may still hold the place where the photo was taken. Other details, such as the time, stay in the photo.

All JSON is UTF-8. Colours are written as `"#RRGGBB"`. IDs contain only letters, digits, `-` and `_`, and at most 64 of them.

## manifest.json

```json
{
  "format": "bizzilla",
  "version": { "major": 1, "minor": 3 },
  "id": "5d2c…",
  "title": "Fishing boat",
  "charts": [
    { "id": "0c5e…", "file": "charts/0c5e….json", "title": "Fishing boat",
      "stage": "pattern", "width": 6, "height": 2 }
  ]
}
```

The project's `id` never changes.

## Charts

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
      "symbol": { "id": "triangle", "path": "M0 10 L5 0 L10 10 Z" } },
    { "index": 2,
      "threads": [{ "brand": "DMC", "code": "307", "name": "Lemon", "strands": 2 }],
      "color": "#FDED54" }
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

| Field | Meaning |
|---|---|
| `revision` | Goes up by 1 each time a changed chart is saved. Use `id` and `revision` together to tell whether a chart has changed |
| `stage` | `draft` or `pattern` |
| `width`, `height` | In stitches. At most 33,554,432 stitches in total |
| `fabric` | What it is stitched on. `color` is the colour to show where there are no stitches. Bizzilla always wrote white before version 1.4 |
| `palette` | The colours in use. `index` counts 1, 2, 3… without gaps |
| `threads` | One thread, several for a blend, or none for a colour that isn't a known thread |
| `brand` | Such as `DMC`. Empty if a pattern from another program doesn't say |
| `code` | Text, not a number: DMC has `B5200` and `Ecru` |
| `symbol` | May be missing. `path` is SVG path data in a square of 10 by 10. New versions add symbols, so draw the `path` if you don't know the `id` |
| `fullStitches` | One list per row, from the top. Each pair is `[how many, which colour]`, from the left. Colour 0 is bare fabric. Every row adds up to `width` |
| `partStitches`, `backstitches` | Since 1.1, see below. Always empty in version 1.0 |
| `author`, `copyright` | Since 1.4, and only in patterns from an OXS file that names them. Keep them |
| `ornaments` | Since 1.4, see below. French knots and beads. Always empty in older versions |

In the example, the first row has four black stitches and two lemon ones. The second starts with one square of bare fabric.

### Part stitches and backstitches

Both are lists of groups, one for each colour. Every group has the same `color`, `threads` and `symbol` as an entry of the palette, but no `index`:

```json
"partStitches": [
  { "threads": [{ "brand": "DMC", "code": "310", "name": "Black", "strands": 2 }],
    "color": "#000000",
    "symbol": { "id": "triangle", "path": "M0 10 L5 0 L10 10 Z" },
    "stitches": [[0, 1, "tr bl"], [3, 1, "tl"]] }
],
"backstitches": [
  { "threads": [{ "brand": "DMC", "code": "310", "name": "Black", "strands": 2 }],
    "color": "#000000",
    "lines": [[0, 0, 1, 0], [1, 0, 2.5, 2]] }
]
```

- **A part stitch** is `[column, row, corners]`, counted from 0. The corners that it covers are `tl`, `tr`, `bl` and `br` (top or bottom, left or right). One corner is a quarter stitch, two opposite ones are a half stitch, and three are a three-quarter stitch.
- One square can have several part stitches, but each corner belongs to only one. The square is normally bare in `fullStitches`. If it isn't, draw the part stitches on top.
- **A line** is `[x1, y1, x2, y2]`, in squares from the top left corner of the chart. Fractions are allowed.
- Backstitches are usually made with one strand, whatever `strands` says. That number is for full stitches.
- **Match colours by `color` and `threads`.** A colour that is also in the palette has the symbol from there. A colour that is missing from the palette belongs to the chart all the same: version 1.0 removes colours without full stitches from the palette when it saves.

### French knots and beads

`ornaments` is a list of groups too, one for each colour, kind and size:

```json
"ornaments": [
  { "threads": [{ "brand": "DMC", "code": "310", "name": "Black", "strands": 2 }],
    "color": "#000000",
    "symbol": { "id": "triangle", "path": "M0 10 L5 0 L10 10 Z" },
    "kind": "knot",
    "points": [[3, 0.5], [4, 1]] }
]
```

- **`kind`** is `knot` for a French knot, or `bead`. Later versions can add others. If you don't know one, keep it as it is, and tell the user that the chart has something you can't show.
- **A point** is `[x, y]`, in squares from the top left corner of the chart, like the ends of lines. Fractions are allowed: `[0.5, 0.5]` is the middle of the first square. There is at most one ornament at a point.
- **`size`** is the size of a bead in millimetres, and missing if the pattern doesn't say.
- They go on top of everything else, and leave the stitches under them as they are.
- The colour of a bead can belong to a thread. It then says what the bead should look like.

## project.json

Lists the versions made along the way. Each colour version can lead to several square versions, and each of those to several patterns.

| Field | Meaning |
|---|---|
| `photo` | `file` in the ZIP, and the photo's original `name`. `width` and `height`: the size in pixels at which it is used, if large photos were reduced. `uncorrected`: true to ignore the photo's own rotation and colour profile, as Cstitch does |
| `blankCanvas` | Since 1.1, and missing if false. True if the project started without a photo, on a blank canvas or from an OXS file. The photo is then plain white, with one pixel for each stitch, and says nothing about the pattern |
| `colorVersions` | See below |
| `number` | Tells versions apart on screen |
| `brand` | `DMC`, `Anchor`, `Madeira`, `Cosmo`, or null for free colours. Versions before 1.5 only know the first two |
| `count` | Number of colours asked for, or null for all threads of the brand |
| `matching` | How the nearest colour is found: `classic` adds up the differences in red, green and blue; `natural` uses distance in OKLab |
| `picked` | Colours the user chose |
| `onlyMyThreads` | Since 1.5, and missing if false. True if only threads were used that the user had then. Only for information |
| `colors` | All colours the photo was matched with. If two are equally near, the first wins, so the order matters |
| `blends` | Since 1.5, and missing if there are none. Which of `colors` are blends of two threads: from the position in that list, counted from 0 and written as text, to the numbers of both threads, such as `{"12": ["310", "3799"]}`. Both are of `brand`, with one strand each |
| `hidden` | True if the user removed this version, but others depend on it |
| `squareVersions` | The square versions made from this colour version |
| `squareSize` | Width of one stitch, in pixels of the photo. Rounded down if `exact` |
| `exact` | Since 1.1, and missing if false. True if the stitches divide the whole photo evenly. Column *x* then starts at pixel *x* × photo width ÷ columns, rounded down, and rows work the same way. If false, pixels that don’t fill a whole square at the right and bottom are left out |
| `photoDetails` | Since 1.3, and missing if there were none. Which details of the photo were added when the pattern was made: `outlines` (backstitches) and `edges` (part stitches), each 0 for none, or 1 to 5 for how many. Only for information: the stitches themselves are in the chart |
| `photoSquares` | Since 1.5, and missing if the size of the pattern hasn't changed since it was made. `left` and `top` are where the first square of the photo now is, and can be negative if it was cut off. `columns` and `rows` are how many squares the photo was divided into, and `exact` replaces the field above. That one is only there for older versions, which divide the whole photo into the squares of the chart |
| `rule` | `median` or `mostCommon` |
| `chart` | ID of the chart that holds the user's edits |
| `patterns` | The patterns with symbols made from that chart, each with its own `number` and the ID of its `chart` |

## history/&lt;id&gt;.json

| Field | Meaning |
|---|---|
| `chartRevision` | The chart revision these steps belong to. **Ignore the whole history if the chart has another one** |
| `palette` | Every colour used at any time, including those no longer in the chart |
| `chartColors` | For each colour of the chart, its position in this palette, counted from 1 |
| `done` | Steps that can be undone, oldest first |
| `undone` | Steps that can be redone. The next one is last |

A step is `{ "type": "stitches", "runs": [[start, count, before, after]] }`. Squares are numbered along the rows from 0. `before` and `after` are positions in this palette, counted from 1, or 0 for bare fabric. If you meet another `type`, ignore the whole history.

Since 1.1, a step that also changes part stitches or lines has the type `details`. Besides `runs`, it has:

- `partStitches`: `[square, before, after]`, where `before` and `after` list the colours of the four corners in the order `tl`, `tr`, `bl`, `br`
- `backstitches`: `[[x1, y1, x2, y2], before, after]`

Since 1.4, a step that also changes French knots or beads has the type `ornaments`. It has the same fields as `details`, and `ornaments`: `[[x, y], before, after]`, where `before` and `after` are `[kind, colour]`, `[kind, colour, size]`, or `null` for none.

Since 1.5, a step that changes the size of the chart has the type `resize`. It has the same fields as `ornaments`, and `resize`: `[left, top, right, bottom]`, the number of columns and rows added on each side, or taken away if negative. The size changes after everything else in the step, which first removes what is cut off. Positions in every step are those from before that step, so read `done` from last to first, starting with the size of the chart.

## Writing files

- **Keep what you don't know.** Write unknown fields and files back unchanged. This is how newer versions stay compatible.
- **Raise `revision`** if you change a chart, and leave out its history unless you update that too.
- **Don't store stitching progress here.** Keep it in your own file, with the chart's `id` and `revision`.
- **Save safely:** write a new file next to the old one, then swap them.

## Versions

A higher `minor` only adds fields, files or step types, so older apps still work. A higher `major` means older apps can't read the file correctly: show a message and stop.

## Damaged and hostile files

Check everything you read, including sizes before you reserve memory. Bizzilla refuses files with wrong checksums, stitches outside the chart, unknown colours, unsafe IDs, or more than 1 GB of contents.
