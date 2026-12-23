import 'dart:convert';
import 'dart:typed_data';

import 'chart.dart';

/// Writes [chart] as an OXS file, which many cross stitch programs can open.
///
/// The format is described at https://www.ursasoftware.com/OXSFormat/. The
/// squares count from 0. The description doesn't say so, but files from other
/// programs show it.
Uint8List encodeOxs(
  Chart chart, {
  String software = 'Bizzilla',
  String softwareVersion = '',
  String author = '',
  String copyright = '',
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
    'author': author,
    'copyright': copyright,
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
      threads.map((t) => '${t.brand} ${t.code}').join(' + '),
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
  out.write(
    '</fullstitches>\n<partstitches/>\n<backstitches/>\n'
    '<ornaments_inc_knots_and_beads/>\n<commentboxes/>\n</chart>\n',
  );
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
