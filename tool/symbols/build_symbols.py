"""Builds the symbol font and the matching list in the stitch engine.

Needs Python with fonttools, and DejaVuSans.ttf 2.37 from
https://dejavu-fonts.github.io/. Run it from the main folder:

    python tool/symbols/build_symbols.py path/to/DejaVuSans.ttf

Only add symbols at the end of a group. Never remove or change one, because
saved projects refer to them by ID.
"""

import math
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

# The easiest to tell apart come first, since most patterns need only those.
# Characters that look like another one, such as O, I and l, are left out.
BASE = (
    "■●▲◆★♥+×▼○△□◇☆/\\♣♠◀▷▽=#%&"
    "◐◑◒◓◧◨◩◪▣▤▥▦▧▨✚✖↑↓←→↔↕↗↘⇐⇒⇑⇓"
    "∞ΣΩπ√∩∪⊂⊃∈∀∃≡≈≠∫∂♪♫☀☂☎✂✈✉☺☻☾♀♂⚓✿❄⌂⌘⚡☠☯✓✱✦❖?!@§¶"
    "ABCDEFGHJKLMNPQRSTUVWXYZ"
    "abdefghkmnpqrty23456789"
)
VARIANTS = ("disc", "ring", "corners")
# These would look too much like another symbol.
LEFT_OUT = {("●", "disc"), ("○", "disc"), ("☻", "disc")}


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


def draw(pen, glyphs, name, variant):
    size = {None: 0.8, "disc": 0.54, "ring": 0.54, "corners": 0.62}[variant]
    # Some characters are made of others, so take them apart first.
    shape = DecomposingRecordingPen(glyphs)
    glyphs[name].draw(shape)
    bounds = BoundsPen(None)
    shape.replay(bounds)
    left, bottom, right, top = bounds.bounds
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


def main(source_file):
    source = TTFont(source_file)
    cmap = source.getBestCmap()
    glyphs = source.getGlyphSet()
    assert len(set(BASE)) == len(BASE), "A character is listed twice"
    missing = [c for c in BASE if ord(c) not in cmap]
    assert not missing, f"Not in this font: {missing}"

    symbols = [(f"{ord(c):04x}", ord(c), c, None) for c in BASE]
    code = 0xE000  # The private area, as Unicode has no such characters.
    for variant in VARIANTS:
        for c in BASE:
            if (c, variant) in LEFT_OUT:
                continue
            symbols.append((f"{ord(c):04x}-{variant}", code, c, variant))
            code += 1

    outlines = {".notdef": TTGlyphPen(None).glyph(), "space": TTGlyphPen(None).glyph()}
    codes = {0x20: "space"}
    lines = []
    for id_, code, character, variant in symbols:
        name = f"uni{code:04X}"
        pen = TTGlyphPen(None)
        draw(pen, glyphs, cmap[ord(character)], variant)
        outlines[name] = pen.glyph()
        codes[code] = name
        svg = SVGPathPen(None, ntos=lambda n: f"{n:.2f}".rstrip("0").rstrip("."))
        flip = (10 / EM, 0, 0, -10 / EM, 0, 10)
        draw(TransformPen(svg, flip), glyphs, cmap[ord(character)], variant)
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
        out.write("\n".join(lines))
        out.write("\n];\n")
    print(len(symbols), "symbols,", len(BASE), "of them plain")


main(sys.argv[1])
