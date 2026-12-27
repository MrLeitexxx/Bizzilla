import 'dart:convert';
import 'dart:typed_data';

import 'chart.dart';
import 'details.dart';

/// Fields of [Chart.extra], for patterns that name their maker. Bizzilla only
/// keeps them, so that they aren't lost from a pattern by someone else.
const authorField = 'author', copyrightField = 'copyright';

/// Which side of a divided square is the three-quarter stitch: 1 or 2. This
/// isn't in the description, but other programs skip what they don't know.
const largeSide = 'threequarter';

/// Writes [chart] as an OXS file, which many cross stitch programs can open.
///
/// The format is described at https://www.ursasoftware.com/OXSFormat/. The
/// squares count from 0. The description doesn't say so, but files from other
/// programs show it.
Uint8List encodeOxs(
  Chart chart, {
  String software = 'Bizzilla',
  String softwareVersion = '',
}) {
  final out = StringBuffer('<?xml version="1.0" encoding="UTF-8"?>\n<chart>\n');
  void tag(String name, Map<String, Object> attributes) {
    out.write('<$name');
    attributes.forEach(
      (key, value) => out.write(' $key="${_escape('$value')}"'),
    );
    out.write('/>\n');
  }

  final fabric = chart.fabric;
  tag('format', {
    'comments01':
        'Open Cross Stitch format, see https://www.ursasoftware.com/OXSFormat/',
  });
  tag('properties', {
    'oxsversion': '1.0',
    'software': software,
    'software_version': softwareVersion,
    'chartheight': chart.height,
    'chartwidth': chart.width,
    'charttitle': chart.title,
    'author': chart.extra[authorField] ?? '',
    'copyright': chart.extra[copyrightField] ?? '',
    'instructions': '',
    'stitchesperinch': fabric.countPerInch,
    'stitchesperinch_y': fabric.countPerInch,
    'palettecount': chart.palette.length,
  });

  out.write('<palette>\n');
  void color(int index, String number, String name, int color, int strands) {
    final hex = _hex(color);
    tag('palette_item', {
      'index': index,
      'number': number,
      'name': name,
      'color': hex,
      'printcolor': hex,
      'blendcolor': 'nil',
      'comments': index == 0 ? fabric.name : '',
      'strands': strands,
      'symbol': index,
      'dashpattern': '',
      'bsstrands': 1,
      'bscolor': hex,
    });
  }

  color(0, 'cloth', 'cloth', fabric.color, 2);
  for (final (i, item) in chart.palette.indexed) {
    // OXS has no blends, so name every thread of one in the same line.
    final threads = item.threads;
    color(
      i + 1,
      threads.map((t) => t.number).join(' + '),
      threads.isEmpty
          ? '#${_hex(item.color)}'
          : threads.map((t) => t.name).where((n) => n.isNotEmpty).join(' + '),
      item.color,
      threads.isEmpty ? 2 : threads.fold(0, (sum, t) => sum + t.strands),
    );
  }
  out.write('</palette>\n<fullstitches>\n');
  for (var i = 0; i < chart.cells.length; i++) {
    final cell = chart.cells[i];
    if (cell == 0) continue;
    final x = i % chart.width, y = i ~/ chart.width;
    out.write('<stitch x="$x" y="$y" palindex="$cell"/>\n');
  }
  out.write('</fullstitches>\n');
  final quarters = <(int, PartStitch)>[];
  out.write('<partstitches>\n');
  for (final cell in chart.partStitches.keys.toList()..sort()) {
    final x = cell % chart.width, y = cell ~/ chart.width;
    void part(int left, int right, int direction, [int large = 1]) =>
        tag('partstitch', {
          'x': x,
          'y': y,
          'palindex1': left,
          'palindex2': right,
          'direction': direction,
          if (left != 0 && right != 0) largeSide: large,
        });
    final stitches = chart.partStitches[cell]!.stitches;
    final large = stitches.where((stitch) => stitch.isLarge).firstOrNull;
    if (large != null) {
      // The square is split along a diagonal, and names what is on the left
      // and on the right of that. A quarter stitch fills the other side.
      final other = stitches.where((s) => s != large).firstOrNull?.color ?? 0;
      final bare = [
        for (var i = 0; i < 4; i++)
          if (large.corners >> i & 1 == 0) i,
      ].single;
      final onLeft = bare == topRight || bare == bottomRight;
      final direction = bare == topRight || bare == bottomLeft ? 1 : 2;
      onLeft
          ? part(large.color, other, direction)
          : part(other, large.color, direction, 2);
      continue;
    }
    for (final stitch in stitches) {
      if (stitch.isHalf) {
        part(stitch.color, 0, stitch.corners == PartStitch.slash ? 3 : 4);
      } else if (stitch.isQuarter) {
        quarters.add((cell, stitch));
      }
    }
  }
  out.write('</partstitches>\n<backstitches>\n');
  for (final line
      in chart.backstitches.keys.toList()..sort(StitchLine.compare)) {
    tag('backstitch', {
      'x1': line.x1,
      'x2': line.x2,
      'y1': line.y1,
      'y2': line.y2,
      'palindex': chart.backstitches[line]!,
      'objecttype': 'backstitch',
      'sequence': 0,
    });
  }
  out.write('</backstitches>\n<ornaments_inc_knots_and_beads>\n');
  for (final (cell, stitch) in quarters) {
    // In the middle of its quarter.
    final corner = [
      topLeft,
      topRight,
      bottomLeft,
      bottomRight,
    ].firstWhere((i) => stitch.corners == 1 << i);
    tag('object', {
      'x1': cell % chart.width + (corner.isOdd ? 0.75 : 0.25),
      'y1': cell ~/ chart.width + (corner >= bottomLeft ? 0.75 : 0.25),
      'palindex': stitch.color,
      'objecttype': 'quarter',
    });
  }
  for (final point
      in chart.ornaments.keys.toList()..sort(StitchPoint.compare)) {
    final Ornament(:kind, :color, :size) = chart.ornaments[point]!;
    tag('object', {
      'x1': point.x,
      'y1': point.y,
      'palindex': color,
      'objecttype': size == null ? kind.name : '${kind.name}${size}mm',
    });
  }
  out.write('</ornaments_inc_knots_and_beads>\n<commentboxes/>\n</chart>\n');
  return utf8.encode('$out');
}

String _hex(int color) => color.toRadixString(16).padLeft(6, '0').toUpperCase();

/// Control characters aren't allowed in XML at all, so they become spaces.
String _escape(String text) => text
    .replaceAll(RegExp('[\u0000-\u001f\ufffe\uffff]'), ' ')
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');
