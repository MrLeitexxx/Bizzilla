import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

import '../l10n/texts.dart';
import '../widgets/crop_view.dart';
import '../widgets/photo_view.dart' show ControlsBelow, isLowScreen;

/// Lets the user turn, crop and recolour a photo. Returns null if they cancel.
Future<PhotoAdjustment?> showAdjustScreen(
  BuildContext context,
  ui.Image picture,
  PhotoAdjustment adjustment,
) => Navigator.push(
  context,
  MaterialPageRoute<PhotoAdjustment>(
    fullscreenDialog: true,
    builder: (_) => AdjustScreen(picture, adjustment),
  ),
);

/// The shapes that frames are sold in, upright and sideways.
const _shapes = [(1, 1), (4, 5), (5, 4), (5, 7), (7, 5), (2, 3), (3, 2)];

class AdjustScreen extends StatefulWidget {
  const AdjustScreen(this.picture, this.adjustment, {super.key});

  final ui.Image picture;
  final PhotoAdjustment adjustment;

  @override
  State<AdjustScreen> createState() => _AdjustScreenState();
}

class _AdjustScreenState extends State<AdjustScreen> {
  late PhotoAdjustment _adjustment = widget.adjustment;

  /// Width and height, or null for any shape.
  (int, int)? _shape;

  double? get _ratio => switch (_shape) {
    (final width, final height) => width / height,
    null => null,
  };

  ({int width, int height}) get _frame =>
      _adjustment.turnedSize(widget.picture.width, widget.picture.height);

  void _set(PhotoAdjustment adjustment) =>
      setState(() => _adjustment = adjustment);

  void _turn(PhotoAdjustment turned) => setState(() {
    _adjustment = turned;
    if (_shape case (final width, final height)) _shape = (height, width);
  });

  void _setShape((int, int)? shape) => setState(() {
    _shape = shape;
    final ratio = _ratio;
    if (ratio == null) return;
    final frame = Size(_frame.width.toDouble(), _frame.height.toDouble());
    final crop = _adjustment.crop;
    final area = Rect.fromLTRB(
      crop.left * frame.width,
      crop.top * frame.height,
      crop.right * frame.width,
      crop.bottom * frame.height,
    );
    _adjustment = _adjustment.copyWith(
      crop: cropFrom(cropWithRatio(area, frame, ratio), frame),
    );
  });

  void _reset() => setState(() {
    _shape = null;
    _adjustment = const PhotoAdjustment();
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(texts.adjustPhoto),
      actions: [
        IconButton(
          icon: const Icon(Icons.undo),
          tooltip: texts.startOver,
          onPressed: _adjustment.isNone ? null : _reset,
        ),
        Padding(
          padding: const EdgeInsetsDirectional.only(end: 12),
          child: FilledButton(
            onPressed: () => Navigator.pop(context, _adjustment),
            child: Text(texts.done),
          ),
        ),
      ],
    ),
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final photo = CropView(
            picture: widget.picture,
            adjustment: _adjustment,
            ratio: _ratio,
            onCrop: (crop) => _set(_adjustment.copyWith(crop: crop)),
            label: texts.yourPhoto,
          );
          if (constraints.maxWidth >= 720 || isLowScreen(context)) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: isLowScreen(context) ? 300 : 340,
                  child: SingleChildScrollView(child: _controls(context)),
                ),
                Expanded(child: photo),
              ],
            );
          }
          return Column(
            children: [
              Expanded(child: photo),
              ControlsBelow(
                available: constraints.maxHeight,
                child: _controls(context),
              ),
            ],
          );
        },
      ),
    ),
  );

  Widget _controls(BuildContext context) {
    final size = _adjustment.cropOf(
      widget.picture.width,
      widget.picture.height,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.rotate_left),
                tooltip: texts.turnLeft,
                onPressed: () => _turn(_adjustment.turnedLeft()),
              ),
              IconButton(
                icon: const Icon(Icons.rotate_right),
                tooltip: texts.turnRight,
                onPressed: () => _turn(_adjustment.turnedRight()),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<(int, int)?>(
                  // Turning the photo changes the shape too.
                  key: ValueKey(_shape),
                  initialValue: _shape,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: texts.cropShape),
                  items: [
                    DropdownMenuItem(child: Text(texts.anyShape)),
                    for (final (width, height) in _shapes)
                      DropdownMenuItem(
                        value: (width, height),
                        child: Text(
                          width == height
                              ? texts.squareShape
                              : '$width : $height',
                        ),
                      ),
                  ],
                  onChanged: _setShape,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            texts.infoSize(size.width, size.height),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          _slider(
            texts.straighten,
            _adjustment.degrees,
            (value) => _adjustment.copyWith(degrees: value),
            limit: PhotoAdjustment.maxDegrees,
            divisions: 60,
            describe: (value) =>
                '${value > 0 ? '+' : ''}'
                '${value.toStringAsFixed(1).replaceFirst('.', texts.decimalPoint)}°',
          ),
          _slider(
            texts.brightness,
            _adjustment.brightness,
            (value) => _adjustment.copyWith(brightness: value),
          ),
          _slider(
            texts.contrast,
            _adjustment.contrast,
            (value) => _adjustment.copyWith(contrast: value),
          ),
          _slider(
            texts.colorStrength,
            _adjustment.saturation,
            (value) => _adjustment.copyWith(saturation: value),
          ),
        ],
      ),
    );
  }

  /// Goes as far to the left as to the right, with no change in the middle.
  Widget _slider(
    String label,
    double value,
    PhotoAdjustment Function(double value) change, {
    double limit = 1,
    int divisions = 40,
    String Function(double value) describe = _percent,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ExcludeSemantics(
        child: Row(
          children: [
            Expanded(child: Text(label)),
            Text(describe(value)),
          ],
        ),
      ),
      Slider(
        value: value,
        min: -limit,
        max: limit,
        divisions: divisions,
        semanticFormatterCallback: (value) => '$label, ${describe(value)}',
        onChanged: (value) => _set(
          // Steps such as 0.05 don't add up to exactly nothing.
          change(value.abs() < limit / divisions ? 0 : value),
        ),
      ),
    ],
  );
}

String _percent(double value) {
  final percent = (value * 100).round();
  return percent > 0 ? '+$percent' : '$percent';
}
