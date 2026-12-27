import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart' show Rgb, ThreadBrand;

import '../l10n/texts.dart';
import '../project/session.dart';
import '../project/stitched_size.dart';
import '../project/storage.dart';
import '../widgets/fabric_color.dart';
import '../widgets/fabric_picker.dart';

/// Where a pattern starts without a photo.
typedef BlankCanvas = ({
  String title,
  StitchedSize size,
  ThreadBrand? brand,
  Rgb fabricColor,
});

/// Asks for the size and threads of an empty pattern. Returns null if the user
/// cancels.
Future<BlankCanvas?> chooseCanvas(BuildContext context, Storage storage) =>
    showDialog(context: context, builder: (_) => _CanvasDialog(storage));

class _CanvasDialog extends StatefulWidget {
  const _CanvasDialog(this.storage);

  final Storage storage;

  @override
  State<_CanvasDialog> createState() => _CanvasDialogState();
}

class _CanvasDialogState extends State<_CanvasDialog> {
  late Fabric? _fabric = Fabric.load(widget.storage);
  final _title = TextEditingController(text: texts.myPattern);
  final _width = TextEditingController(text: '100');
  final _height = TextEditingController(text: '100');
  ThreadBrand? _brand = ThreadBrand.dmc;
  Rgb _fabricColor = const Rgb(255, 255, 255);

  @override
  void dispose() {
    _title.dispose();
    _width.dispose();
    _height.dispose();
    super.dispose();
  }

  static int? _sideOf(TextEditingController field) => switch (int.tryParse(
    field.text,
  )) {
    final side? when side >= 1 && side <= ProjectSession.maxCanvasSide => side,
    _ => null,
  };

  StitchedSize? get _size => switch ((_sideOf(_width), _sideOf(_height))) {
    (final width?, final height?) => StitchedSize(width, height),
    _ => null,
  };

  void _accept(StitchedSize size) {
    unawaited(_fabric!.save(widget.storage));
    final title = _title.text.trim();
    Navigator.pop(context, (
      title: title.isEmpty ? texts.myPattern : title,
      size: size,
      brand: _brand,
      fabricColor: _fabricColor,
    ));
  }

  Widget _sideField(TextEditingController field, String label) => Expanded(
    child: TextField(
      controller: field,
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(4),
      ],
      decoration: InputDecoration(
        labelText: label,
        errorMaxLines: 3,
        errorText: _sideOf(field) == null
            ? texts.numberUpTo('${ProjectSession.maxCanvasSide}')
            : null,
      ),
      onChanged: (_) => setState(() {}),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final size = _size;
    final fabric = _fabric;
    return AlertDialog(
      title: Text(texts.blankCanvas),
      scrollable: true,
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            TextField(
              controller: _title,
              decoration: InputDecoration(labelText: texts.name),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                _sideField(_width, texts.widthInStitches),
                _sideField(_height, texts.heightInStitches),
              ],
            ),
            FabricPicker(
              fabric ?? Fabric.load(widget.storage),
              onChanged: (fabric) => setState(() => _fabric = fabric),
            ),
            FabricColorField(
              _fabricColor,
              onChanged: (color) => setState(() => _fabricColor = color),
            ),
            DropdownButtonFormField<ThreadBrand?>(
              initialValue: _brand,
              isExpanded: true,
              decoration: InputDecoration(labelText: texts.threads),
              items: [
                for (final brand in ThreadBrand.values)
                  DropdownMenuItem(value: brand, child: Text(brand.label)),
                DropdownMenuItem(child: Text(texts.anyThread)),
              ],
              onChanged: (brand) => _brand = brand,
            ),
            if (size != null && fabric != null)
              Text(texts.stitchesAndSize('$size', fabric.describe(size))),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(texts.cancel),
        ),
        FilledButton(
          onPressed: size == null || fabric == null
              ? null
              : () => _accept(size),
          child: Text(texts.start),
        ),
      ],
    );
  }
}
