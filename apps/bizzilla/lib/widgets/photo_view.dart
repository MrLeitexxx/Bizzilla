import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

/// Which part of the photo is shown, and how large. Views that share one move
/// together, whatever their own size.
class ViewPosition extends ChangeNotifier {
  /// Screen pixels per pixel of the photo, or null to fit the view.
  double? _scale;

  /// The point of the photo in the middle of the view, or null for its centre.
  Offset? _center;

  void fit() => _set(null, null);

  /// Changes the size by [factor] around the middle.
  void zoom(double factor) => _set((_scale ?? _fitted) * factor, _center);

  void actualSize() => _set(1, _center);

  /// Shows the same part as [other].
  void copy(ViewPosition other) => _set(other._scale, other._center);

  /// The scale of the view that was drawn last, for zooming from "fit".
  double _fitted = 1;

  void _set(double? scale, Offset? center) {
    _scale = scale?.clamp(_fitted / 4, max<double>(60, _fitted * 4.0));
    _center = center;
    notifyListeners();
  }
}

/// Shows a picture that covers [coveredSize] pixels of the photo, and lets the
/// user move and zoom it.
class PhotoView extends StatefulWidget {
  const PhotoView({
    super.key,
    required this.picture,
    required this.photoSize,
    Size? coveredSize,
    required this.position,
    this.onTapPhoto,
    required this.label,
  }) : coveredSize = coveredSize ?? photoSize;

  final ui.Image picture;
  final Size photoSize;
  final Size coveredSize;
  final ViewPosition position;

  /// Called with the pixel of the photo that was tapped.
  final void Function(int x, int y)? onTapPhoto;

  /// Describes the picture to people who can't see it.
  final String label;

  @override
  State<PhotoView> createState() => _PhotoViewState();
}

class _PhotoViewState extends State<PhotoView> {
  Size _size = Size.zero;
  double _startScale = 1;
  Offset _startPoint = Offset.zero;

  ViewPosition get _position => widget.position;

  double get _fit => min(
    _size.width / widget.photoSize.width,
    _size.height / widget.photoSize.height,
  );
  double get _scale => _position._scale ?? _fit;
  Offset get _center =>
      _position._center ?? widget.photoSize.center(Offset.zero);

  Offset _toPhoto(Offset local) =>
      _center + (local - _size.center(Offset.zero)) / _scale;

  /// Moves [point] of the photo to [local] on screen.
  void _show(Offset point, Offset local, double scale) {
    _position._fitted = _fit;
    final limited = scale.clamp(_fit / 4, max<double>(60, _fit * 4.0));
    final center = point - (local - _size.center(Offset.zero)) / limited;
    _position._set(
      limited,
      Offset(
        center.dx.clamp(0.0, widget.photoSize.width),
        center.dy.clamp(0.0, widget.photoSize.height),
      ),
    );
  }

  void _onSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) return;
    GestureBinding.instance.pointerSignalResolver.register(event, (_) {
      final factor = exp(-event.scrollDelta.dy / 400);
      _show(
        _toPhoto(event.localPosition),
        event.localPosition,
        _scale * factor,
      );
    });
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      _size = constraints.biggest;
      _position._fitted = _fit;
      return Semantics(
        image: true,
        label: widget.label,
        child: Listener(
          onPointerSignal: _onSignal,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onScaleStart: (details) {
              _startScale = _scale;
              _startPoint = _toPhoto(details.localFocalPoint);
            },
            onScaleUpdate: (details) => _show(
              _startPoint,
              details.localFocalPoint,
              _startScale * details.scale,
            ),
            onTapUp: widget.onTapPhoto == null
                ? null
                : (details) {
                    final point = _toPhoto(details.localPosition);
                    if ((Offset.zero & widget.photoSize).contains(point)) {
                      widget.onTapPhoto!(point.dx.floor(), point.dy.floor());
                    }
                  },
            child: ClipRect(
              child: CustomPaint(
                size: Size.infinite,
                painter: _PicturePainter(this, widget.picture),
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _PicturePainter extends CustomPainter {
  _PicturePainter(this.view, this.picture) : super(repaint: view._position);

  final _PhotoViewState view;
  final ui.Image picture;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = view._scale;
    final origin = size.center(Offset.zero) - view._center * scale;
    final covered = view.widget.coveredSize;
    // One pixel of a pattern covers many pixels of the photo.
    final pixelSize = scale * covered.width / picture.width;
    canvas.drawImageRect(
      picture,
      Offset.zero & Size(picture.width.toDouble(), picture.height.toDouble()),
      origin & covered * scale,
      Paint()
        ..filterQuality = pixelSize < 1
            ? FilterQuality.medium
            : FilterQuality.none,
    );
  }

  @override
  bool shouldRepaint(_PicturePainter old) => true;
}

/// Whether the screen is as low as a phone held sideways, so that controls
/// must go beside the picture.
bool isLowScreen(BuildContext context) =>
    MediaQuery.sizeOf(context).height < 500 &&
    MediaQuery.orientationOf(context) == Orientation.landscape;

/// Buttons for zooming.
class ZoomButtons extends StatelessWidget {
  const ZoomButtons(this.position, {super.key, this.onlyFit = false});

  final ViewPosition position;

  /// Leaves out what fingers can do, to cover less of a small screen.
  final bool onlyFit;

  @override
  Widget build(BuildContext context) => Card(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!onlyFit) ...[
          IconButton(
            icon: const Icon(Icons.zoom_out),
            tooltip: 'Zoom out',
            onPressed: () => position.zoom(1 / 1.5),
          ),
          IconButton(
            icon: const Icon(Icons.zoom_in),
            tooltip: 'Zoom in',
            onPressed: () => position.zoom(1.5),
          ),
        ],
        IconButton(
          icon: const Icon(Icons.fit_screen),
          tooltip: 'Show all',
          onPressed: position.fit,
        ),
        if (!onlyFit)
          IconButton(
            icon: const Icon(Icons.crop_free),
            tooltip: 'Actual size',
            onPressed: position.actualSize,
          ),
      ],
    ),
  );
}
