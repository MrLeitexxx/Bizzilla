"""Builds the symbol font and the matching list in the stitch engine.

Needs Python with fonttools, and the folder with DejaVuSans.ttf and
DejaVuMathTeXGyre.ttf from version 2.37 of https://dejavu-fonts.github.io/.
Run it from the main folder:

    python tool/symbols/build_symbols.py path/to/ttf

Saved projects refer to symbols by ID, so none may ever disappear or change. To
stop offering one, move it from BASE to RETIRED. To add one to BASE, make sure
that it isn't another one turned or mirrored: a test in the stitch engine
compares them all.
"""

import math
import os
import sys

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.boundsPen import BoundsPen
from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools.pens.reverseContourPen import ReverseContourPen
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont

FONT_FILE = "apps/bizzilla/assets/fonts/BizzillaSymbols.ttf"
LIST_FILE = "packages/stitch_engine/lib/src/symbol_data.dart"
EM = 2048

# The easiest to tell apart come first, since most patterns need only those. No
# two may look alike, not even if one is turned or mirrored: patterns are also
# read sideways, and in poor light.
BASE = (
    "■●▲★♥✚□○△☆☾⧓◐◩▤"
    "◎♡✠✦✶❖✿❄✱♜♞♛⚄∴"
    "⚙⚓☂☎✂✈✉☺☀☁♪♫⌂⌘⚡☠☯☢☮✓✎⏏⚑⚒"
    "⇧↔↩↻⇆∞Ωπ√∫≡≈≠#%&?!@§¶€£"
    "ABDEGHKLMNPQRSTXY246at"
    "♀♅ΘΦΨξЖЮДא⚜⚛⚖☕♨☞❦"
)
# Offered until version 1.1. Only patterns that already have them use them.
RETIRED = (
    "▣▦♣♠↑Σ◆+×▼◇/\\◀▷▽=◑◒◓◧◨◪▥▧▨✖↓←→↕↗↘⇐⇒⇑⇓"
    "∩∪⊂⊃∈∀∃∂☻♂CFJUVWZbdefghkmnpqry35789"
)
VARIANTS = ("disc", "ring", "corners")
# These would look too much like another symbol.
LEFT_OUT = {
    ("●", "disc"), ("○", "disc"), ("☻", "disc"), ("○", "ring"),
}
# Those of them that were offered until version 1.1.
RETIRED_VARIANTS = {("○", "ring")}

# Cstitch's own characters, in the order in which it numbers them. The first
# is a blank square. Those that aren't in BASE are only used in patterns from
# Cstitch projects, since some look too much alike.
CSTITCH = (
    " □▲△▶▷▼▽◀◁◠◡◢◣◤◥◧◨◩◪◫⬒⬓⬔⬕◰◱◲◳◸◹◺◿╋★☆☊☋☍♈♉♊♋♎⚯⟂⟈⟉⟒⟚∀∂∃∄∈∉∋∌∏∑∓∠∢∥∫∬∿≎≚≣≦≧≪≫≶"
    "⊄⊅⊐⊖⊢⊣⊥⊻⊼⊽⊿⋀⋂⋈⋉⋊⋋⋌⌘↯⇐⇑⇒⇓⇔⇕⇖⇗⇘⇙⨁⨂⨅⨆⨠⩌⩍⩞⩠⩢⩣⩱⩲⫏⫙⧉⧍⧎⧑⧒⧓⧔⧕⧖⧗⧰⧱ↀ‼⁇⁈⁉⁋⅂⅃⅄"
    "⬖⬗⬘⬙ƟƩ!#%&()*0123456789=?@ABCDEFGHIJKLMNOPQRSTUVWXYZ"
    "abcdefghijklmnopqrstuvwxyz{|}➀➁➂➃➄➅➆➇➈➊➋➌➍➎➏➐➑➒●■"
)


def box(x1, y1, x2, y2):
    return [(x1, y1), (x1, y2), (x2, y2), (x2, y1)]


def outline(points, inner):
    """A shape with a hole, which is drawn the other way round."""
    return [points, inner[::-1]]


DIAMOND = [(2, 5), (5, 8), (8, 5), (5, 2)]
BARS = [box(3, 9.4, 7, 10), box(4.7, 7.5, 5.3, 10),
        box(3, 0, 7, 0.6), box(4.7, 0, 5.3, 2.5)]
DOUBLE_ABOVE = [box(0, 11, 10, 12), box(0, 13, 10, 14)]
DOUBLE_BELOW = [box(0, -2, 10, -1), box(0, -4, 10, -3)]
EQUALS = [box(0, 0, 10, 1), box(0, 2.5, 10, 3.5)]

# Characters that DejaVu doesn't have, made of others and of simple shapes.
# Each other character is given with the box it fills and how far it's turned.
COMPOSED = {
    "⟈": ([("\\", (0, 0, 4, 10), 0), ("⊂", (4, 1.5, 11, 8.5), 0)], []),
    "⟉": ([("⊃", (0, 1.5, 7, 8.5), 0), ("/", (7, 0, 11, 10), 0)], []),
    "⟒": ([("∈", (0, 0, 10, 9), 1)], []),
    "⫙": ([("∈", (0, 0, 10, 9), 3)], []),
    "⨠": ([(">", (0, 0, 6, 10), 0), (">", (4, 0, 10, 10), 0)], []),
    "⩌": ([("∪", (0, 0, 9, 9), 0)], [box(0, 10.5, 9, 11.5)]),
    "⩍": ([("∩", (0, 0, 9, 9), 0)], [box(0, 10.5, 9, 11.5)]),
    "⩞": ([("∧", (0, 0, 10, 9.5), 0)], DOUBLE_ABOVE),
    "⩠": ([("∧", (0, 0, 10, 9.5), 0)], DOUBLE_BELOW),
    "⩢": ([("∨", (0, 0, 10, 9.5), 0)], DOUBLE_ABOVE),
    "⩣": ([("∨", (0, 0, 10, 9.5), 0)], DOUBLE_BELOW),
    "⩱": ([("+", (1.5, -8, 8.5, -1), 0)], EQUALS),
    "⩲": ([("+", (1.5, 4.5, 8.5, 11.5), 0)], EQUALS),
    "⫏": ([("⊂", (0, 0, 9, 9), 0)], [box(8.5, 0, 9.5, 9)]),
    "⧉": ([], [
        *outline(box(0, 3, 7, 10), box(0.8, 3.8, 6.2, 9.2)),
        *outline(box(3, 0, 10, 7), box(3.8, 0.8, 9.2, 6.2)),
    ]),
    "⧍": ([("△", (1, 0, 9, 9), 0)], [box(0, 0, 10, 0.7)]),
    "⧖": ([], [
        *outline([(0, 0), (5, 5.3), (10, 0)], [(2, 0.8), (5, 4), (8, 0.8)]),
        *outline([(0, 10), (10, 10), (5, 4.7)], [(2, 9.2), (8, 9.2), (5, 6)]),
    ]),
    "⧗": ([], [[(0, 0), (5, 5.3), (10, 0)], [(0, 10), (10, 10), (5, 4.7)]]),
    "⧰": ([], [
        *outline(DIAMOND, [(3.1, 5), (5, 6.9), (6.9, 5), (5, 3.1)]), *BARS,
    ]),
    "⧱": ([], [DIAMOND, *BARS]),
}


def circle(pen, radius, reverse=False):
    """A circle around the middle, in 16 curves."""
    steps = 16
    middle = EM / 2

    def at(i, r):
        angle = -2 * math.pi * i / steps * (-1 if reverse else 1)
        return (middle + r * math.cos(angle), middle + r * math.sin(angle))

    outside = radius / math.cos(math.pi / steps)
    pen.moveTo(at(0, radius))
    for i in range(steps):
        pen.qCurveTo(at(i + 0.5, outside), at(i + 1, radius))
    pen.closePath()


def polygon(pen, *points):
    pen.moveTo(points[0])
    for point in points[1:]:
        pen.lineTo(point)
    pen.closePath()


class Shapes:
    """Draws characters of the fonts in [folder], or composes them."""

    def __init__(self, folder):
        fonts = [
            TTFont(os.path.join(folder, name))
            for name in ("DejaVuSans.ttf", "DejaVuMathTeXGyre.ttf")
        ]
        self.fonts = [(font.getBestCmap(), font.getGlyphSet()) for font in fonts]

    def draw(self, character, pen):
        if character == " ":
            return
        for cmap, glyphs in self.fonts:
            if ord(character) in cmap:
                glyphs[cmap[ord(character)]].draw(pen)
                return
        parts, polygons = COMPOSED[character]
        for part, (x1, y1, x2, y2), turns in parts:
            shape = self.recorded(part)
            for _ in range(turns):
                turned = DecomposingRecordingPen(None)
                shape.replay(TransformPen(turned, (0, 1, -1, 0, 0, 0)))
                shape = turned
            left, bottom, right, top = bounds_of(shape)
            x, y = (x2 - x1) / (right - left), (y2 - y1) / (top - bottom)
            shape.replay(
                TransformPen(pen, (x, 0, 0, y, x1 - x * left, y1 - y * bottom))
            )
        for points in polygons:
            polygon(pen, *points)

    def recorded(self, character):
        # Some characters are made of others, so take them apart first.
        glyphs = next(
            (glyphs for cmap, glyphs in self.fonts if ord(character) in cmap), None
        )
        shape = DecomposingRecordingPen(glyphs)
        self.draw(character, shape)
        return shape


def bounds_of(shape):
    bounds = BoundsPen(None)
    shape.replay(bounds)
    return bounds.bounds


def draw(pen, shapes, character, variant):
    size = {None: 0.8, "disc": 0.54, "ring": 0.54, "corners": 0.62}[variant]
    shape = shapes.recorded(character)
    left, bottom, right, top = bounds_of(shape) or (0, 0, 1, 1)
    scale = EM * size / max(right - left, top - bottom)
    move = (
        scale, 0, 0, scale,
        EM / 2 - scale * (left + right) / 2,
        EM / 2 - scale * (bottom + top) / 2,
    )
    if variant == "disc":
        circle(pen, EM * 0.46)
        # Drawn the other way round, a shape becomes a hole.
        shape.replay(TransformPen(ReverseContourPen(pen), move))
        return
    if variant == "ring":
        circle(pen, EM * 0.46)
        circle(pen, EM * 0.41, reverse=True)
    if variant == "corners":
        side, edge = EM * 0.3, EM * 0.04
        far = EM - edge
        polygon(pen, (edge, far), (edge + side, far), (edge, far - side))
        polygon(pen, (far, edge), (far - side, edge), (far, edge + side))
    shape.replay(TransformPen(pen, move))


def main(folder):
    shapes = Shapes(folder)
    for characters in (BASE + RETIRED, CSTITCH):
        assert len(set(characters)) == len(characters), "A character is listed twice"

    symbols = [(f"{ord(c):04x}", ord(c), c, None) for c in BASE]
    code = 0xE000  # The private area, as Unicode has no such characters.
    for variant in VARIANTS:
        for c in BASE:
            if (c, variant) in LEFT_OUT:
                continue
            symbols.append((f"{ord(c):04x}-{variant}", code, c, variant))
            code += 1
    own = len(symbols)
    symbols += [(f"{ord(c):04x}", ord(c), c, None) for c in RETIRED]
    for variant in VARIANTS:
        for c in BASE + RETIRED:
            retired = c in RETIRED and (c, variant) not in LEFT_OUT
            if retired or (c, variant) in RETIRED_VARIANTS:
                symbols.append((f"{ord(c):04x}-{variant}", code, c, variant))
                code += 1
    known = {id_ for id_, *_ in symbols}
    for variant in (None, "ring"):
        for c in CSTITCH:
            id_ = f"{ord(c):04x}" + (f"-{variant}" if variant else "")
            if id_ in known or (c, variant) == (" ", None):
                continue
            symbols.append((id_, code if variant else ord(c), c, variant))
            code += 1 if variant else 0

    outlines = {".notdef": TTGlyphPen(None).glyph(), "space": TTGlyphPen(None).glyph()}
    codes = {0x20: "space"}
    lines = []
    for id_, code, character, variant in symbols:
        name = f"uni{code:04X}"
        pen = TTGlyphPen(None)
        draw(pen, shapes, character, variant)
        outlines[name] = pen.glyph()
        codes[code] = name
        svg = SVGPathPen(None, ntos=lambda n: f"{n:.2f}".rstrip("0").rstrip("."))
        flip = (10 / EM, 0, 0, -10 / EM, 0, 10)
        draw(TransformPen(svg, flip), shapes, character, variant)
        lines.append(f"  ('{id_}', 0x{code:04x}, '{svg.getCommands()}'),")

    names = list(outlines)
    font = FontBuilder(EM, isTTF=True)
    font.setupGlyphOrder(names)
    font.setupCharacterMap(codes)
    font.setupGlyf(outlines)
    # Every symbol is as wide and as high as one square of the chart.
    table = font.font["glyf"]
    font.setupHorizontalMetrics(
        {n: (EM, getattr(table[n], "xMin", 0) or 0) for n in names}
    )
    font.setupHorizontalHeader(ascent=EM, descent=0)
    font.setupOS2(
        sTypoAscender=EM, sTypoDescender=0, sTypoLineGap=0,
        usWinAscent=EM, usWinDescent=0, fsType=0,
    )
    font.setupPost(isFixedPitch=1)
    font.setupNameTable({
        "familyName": "Bizzilla Symbols",
        "styleName": "Regular",
        "uniqueFontIdentifier": "Bizzilla Symbols 1",
        "fullName": "Bizzilla Symbols",
        "psName": "BizzillaSymbols",
        "version": "Version 1.000",
        "copyright": "Based on DejaVu Sans. "
        "Copyright (c) 2003 by Bitstream, Inc. All Rights Reserved. "
        "Copyright (c) 2006 by Tavmjong Bah. All Rights Reserved. "
        "DejaVu changes are in public domain.",
        "licenseDescription": "See DEJAVU_LICENSE.txt.",
    })
    # The same input must always give the same file.
    font.font["head"].created = font.font["head"].modified = 0
    font.font.recalcTimestamp = False
    font.save(FONT_FILE)

    with open(LIST_FILE, "w", encoding="utf-8", newline="\n") as out:
        out.write(
            "// Generated by tool/symbols/build_symbols.py. Don't edit it.\n\n"
            "// dart format off\n"
            "/// The ID, the character in the symbol font, and the outline as SVG path\n"
            "/// data in a square of 10 by 10.\n"
            "const symbolData = <(String, int, String)>[\n"
        )
        out.write("\n".join(lines[:own]))
        out.write(
            "\n];\n\n"
            "/// More symbols, only for patterns that have them already: those from\n"
            "/// Cstitch projects, and from before version 1.2.\n"
            "const olderSymbolData = <(String, int, String)>[\n"
        )
        out.write("\n".join(lines[own:]))
        out.write(
            "\n];\n\n"
            "/// The IDs of the symbols that Cstitch has, in its own order. After these\n"
            "/// come the same ones with a circle, and then with two corners.\n"
            "const cstitchSymbols = [\n"
        )
        ids = [f"'{ord(c):04x}'," for c in CSTITCH]
        out.writelines(
            "  " + " ".join(ids[i : i + 8]) + "\n" for i in range(0, len(ids), 8)
        )
        out.write("];\n")
    print(own, "symbols, and", len(symbols) - own, "for older projects")


main(sys.argv[1])
