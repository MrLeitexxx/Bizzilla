import 'dart:convert';
import 'dart:typed_data';

import 'package:bizzilla_format/bizzilla_format.dart';
import 'package:stitch_engine/stitch_engine.dart';
import 'package:test/test.dart';

/// A project with a 4 x 2 photo, squares of 2 pixels and the given history.
CstitchProject project(String history, {String version = '0.9.8.84'}) {
  final xml =
      '''
<cstitch version="$version"><color_count>2</color_count><color_compare>
<color_compare_image><index>1</index><hidden>false</hidden>
<creation_mode>Num Colors</creation_mode>
<color_list count="2">(255,0,0);(0,0,255)</color_list>
<square_window><square_window_image><index>1</index><hidden>false</hidden>
<parent_index>1</parent_index><creation_mode>median</creation_mode>
<square_dimension>2</square_dimension>$history
</square_window_image></square_window></color_compare_image></color_compare>
</cstitch>''';
  return CstitchProject.parse(
    Uint8List.fromList([...utf8.encode(xml), 10, 0, 0, 0, 1, 42]),
  );
}

final photo = RgbImage(
  4,
  2,
  Uint8List.fromList([
    for (var y = 0; y < 2; y++) ...[255, 0, 0, 255, 0, 0, 0, 0, 255, 0, 0, 255],
  ]),
);

RebuiltPattern rebuildAll(CstitchProject p) => rebuildCstitchPattern(
  p,
  photo,
  p.colorVersions.single,
  p.colorVersions.single.squareVersions.single,
);

PatternEditor rebuild(CstitchProject p) => rebuildAll(p).editor;

List<int> colors(PatternEditor e) => [
  for (var i = 0; i < 2; i++) e.pattern.colorOf(i)!.color.value,
];

void main() {
  test('rebuilds an unedited pattern', () {
    expect(colors(rebuild(project(''))), [0xff0000, 0x0000ff]);
  });

  test('replays every tool, and keeps undone steps for redo', () {
    final e = rebuild(
      project('''
<history><backward_history count="4">
<history_item><tool>change all</tool><tool_color>d(0,0,0)</tool_color>
<color_is_new>true</color_is_new><old_color>(255,0,0)</old_color>
<coordinate_list count="1">(0,0)</coordinate_list></history_item>
<history_item><tool>change one</tool><tool_color>v(1,2,3)</tool_color>
<color_is_new>true</color_is_new>
<pixel_list count="1">[(2,0).(0,0,255)]</pixel_list></history_item>
<history_item><tool>detail</tool>
<history_pixel_list count="2">{[(0,0).(0,0,0)]:(4,4,4):true};{[(1,0).(1,2,3)]:(5,5,5):true}</history_pixel_list>
<new_colors_type>v</new_colors_type></history_item>
<history_item><tool>rare colors</tool>
<color_change_list count="1">{(5,5,5):(4,4,4):(1,0)}</color_change_list>
<floss_list count="1">v(5,5,5)</floss_list></history_item>
</backward_history><forward_history count="2">
<history_item><tool>fill region</tool><tool_color>a(6,6,6)</tool_color>
<color_is_new>true</color_is_new><old_color>(4,4,4)</old_color>
<coordinate_list count="2">(0,0);(1,0)</coordinate_list></history_item>
<history_item><tool>change one</tool><tool_color>v(7,7,7)</tool_color>
<color_is_new>true</color_is_new>
<pixel_list count="1">[(0,0).(6,6,6)]</pixel_list></history_item>
</forward_history></history>'''),
    );
    expect(colors(e), [0x040404, 0x040404]);
    e.undo();
    expect(colors(e), [0x040404, 0x050505]);
    e.undo();
    expect(colors(e), [0x000000, 0x010203]);
    expect(e.pattern.colorOf(0)!.brand, ThreadBrand.dmc);
    e.undo();
    e.undo();
    expect(e.canUndo, isFalse);
    expect(colors(e), [0xff0000, 0x0000ff]);
    while (e.redo()) {}
    expect(colors(e), [0x070707, 0x060606]);
  });

  test('rebuilds patterns with the symbols the user chose', () {
    String edit(String color) =>
        '<backward_history count="1"><history_item>'
        '<tool>change all</tool><tool_color>v$color</tool_color>'
        '<coordinate_list count="1">(0,0)</coordinate_list>'
        '</history_item></backward_history>';
    final finished = rebuildAll(
      project('''
<history>${edit('(9,9,9)')}</history>
<pattern_window>
<pattern_window_image><index>1</index><square_history/></pattern_window_image>
<pattern_window_image><index>4</index>
<square_history>${edit('(1,1,1)')}</square_history>
<symbol_history><backward_history count="2">
<history_item>[(0,0,255),1,284]</history_item>
<history_item>[(1,1,1),0,35]</history_item></backward_history>
<forward_history count="1"><history_item>[(1,1,1),35,40]</history_item>
</forward_history></symbol_history></pattern_window_image>
</pattern_window>'''),
    ).finished;
    List<(int, String?)> look(Chart chart) =>
        [for (final c in chart.palette) (c.color, c.symbol?.id)]
          ..sort((a, b) => a.$1 - b.$1);

    // Red and blue are equally dark, so blue goes first. Its blank square
    // becomes a symbol that isn't used yet.
    final [first!, second!] = finished;
    expect(look(first), [
      (0x0000ff, StitchSymbol.all.first.id),
      (0xff0000, '25a1'),
    ]);
    expect(look(second), [(0x0000ff, '264b-ring'), (0x010101, '2606')]);
    expect(first.stage, ChartStage.pattern);
  });

  test('knows all symbols of Cstitch', () {
    expect(cstitchSymbolCount, 242);
    final known = [
      for (var i = 0; i < 2 * cstitchSymbolCount; i++)
        StitchSymbol.ofCstitch(i),
    ];
    expect(known.first, isNull);
    expect(known.skip(1), everyElement(isNotNull));
    expect(known.toSet(), hasLength(484));
    expect(StitchSymbol.ofCstitch(5000), isNull);
  });

  test('refuses edits outside the pattern', () {
    final p = project('''
<history><backward_history count="1"><history_item><tool>change all</tool>
<tool_color>d(0,0,0)</tool_color><old_color>(255,0,0)</old_color>
<coordinate_list count="1">(9,0)</coordinate_list></history_item>
</backward_history></history>''');
    expect(() => rebuild(p), throwsFormatException);
  });
}
