import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/texts.dart';

/// Which part of the photo is shown, and how large. Views that share one move
/// together, whatever their own size.
class ViewPosition extends ChangeNotifier {
  /// Screen pixels per pixel of the photo, or null to fit the view.
  double? _scale;

  /// The point of the photo in the middle of the view, or null for its centre.
  Offset? _center;

  void fit() => _set(null, null);

  /// Changes the size by [factor] around the middle.
  void zoom(double factor) => _set(scale * factor, _center);

  void actualSize() => _set(1, _center);

  /// Shows the whole width of the photo.
  void fitWidth() => _set(_viewSize.width / _photoSize.width, null);

  /// Shows the whole height of the photo.
  void fitHeight() => _set(_viewSize.height / _photoSize.height, null);

  double get scale => _scale ?? _fitted;

  /// Shows a pixel of the photo as [scale] pixels on screen.
  void zoomTo(double scale) => _set(scale, _center);

  /// Puts [point] in the middle, without changing the size.
  void moveTo(Offset point) => _set(scale, point);

  /// The part of a photo of [photoSize] that is shown, or null if that is all
  /// of it.
  Rect? visiblePart(Size photoSize) {
    if (_viewSize.isEmpty || scale <= _fitted * 1.001) return null;
    final photo = Offset.zero & photoSize;
    return Rect.fromCenter(
      center: _center ?? photo.center,
      width: _viewSize.width / scale,
      height: _viewSize.height / scale,
    ).intersect(photo);
  }

  /// The point of the photo in the middle of the view.
  Offset get center => _center ?? _photoSize.center(Offset.zero);

  /// Shows the same part as [other].
  void copy(ViewPosition other) => _set(other._scale, other._center);

  /// The scale of the view that was drawn last, for zooming from "fit".
  double _fitted = 1;
  Size _viewSize = Size.zero;
  Size _photoSize = const Size(1, 1);

  void _set(double? scale, Offset? center) {
    _scale = scale?.clamp(_fitted / 4, max<double>(60, _fitted * 4.0));
    _center = center;
    notifyListeners();
  }
}

/// What happens when the user points at a [PhotoView]. All positions are in
/// pixels of the photo, and may be outside it while dragging.
class PhotoActions {
  const PhotoActions({
    this.onTap,
    this.onDrag,
    this.onDragEnd,
    this.onDragCancel,
    this.onPick,
    this.onChoose,
    this.onRightDrag,
    this.onHover,
  });

  /// A left click, or a tap with a finger. Only called inside the photo.
  final void Function(Offset point)? onTap;

  /// The left mouse button or one finger moved. If this is null, that moves
  /// the picture instead.
  final void Function(Offset from, Offset to)? onDrag;
  final VoidCallback? onDragEnd;

  /// A second finger came down, so the user wanted to zoom after all.
  final VoidCallback? onDragCancel;

  /// A right click or long press, inside the photo.
  final void Function(Offset point)? onPick;

  /// A middle click, inside the photo.
  final void Function(Offset point)? onChoose;

  /// The right mouse button moved. If this is null, it's never a drag.
  final void Function(Offset from, Offset to)? onRightDrag;

  /// The mouse moved with no button down. Null means outside the photo.
  final void Function(Offset? point)? onHover;
}

/// Draws over the picture. The canvas uses pixels of the photo, [visible] is
/// the part on screen, and [scale] says how large a pixel is there.
typedef PaintOver = void Function(Canvas canvas, Rect visible, double scale);

/// Shows a picture that covers the pixels [covered] of the photo, and lets the
/// user move and zoom it.
class PhotoView extends StatefulWidget {
  const PhotoView({
    super.key,
    required this.picture,
    required this.photoSize,
    Rect? covered,
    required this.position,
    this.actions = const PhotoActions(),
    this.paintOver,
    this.repaint,
    required this.label,
  }) : covered = covered ?? Offset.zero & photoSize;

  final ui.Image picture;
  final Size photoSize;

  /// May stick out of the photo.
  final Rect covered;
  final ViewPosition position;

  final PhotoActions actions;
  final PaintOver? paintOver;

  /// Tells when [paintOver] would draw something else.
  final Listenable? repaint;

  /// Describes the picture to people who can't see it.
  final String label;

  @override
  State<PhotoView> createState() => _PhotoViewState();
}

class _PhotoViewState extends State<PhotoView> {
  Size _size = Size.zero;
  double _startScale = 1;
  Offset _startPoint = Offset.zero;

  // The right or middle mouse button, while it's down.
  int? _otherButton;
  bool _otherMoved = false;

  /// Where the mouse button or first finger went down, or moved to since.
  Offset _last = Offset.zero;
  bool _dragging = false;

  ViewPosition get _position => widget.position;
  PhotoActions get _actions => widget.actions;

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
    _position._set(limited, _inside(center));
  }

  Offset _inside(Offset point) => Offset(
    point.dx.clamp(0.0, widget.photoSize.width),
    point.dy.clamp(0.0, widget.photoSize.height),
  );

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

  /// Calls [action] if [local] is inside the photo.
  void _ifInside(Offset local, void Function(Offset point)? action) {
    final point = _toPhoto(local);
    if ((Offset.zero & widget.photoSize).contains(point)) action?.call(point);
  }

  void _onDown(PointerDownEvent event) {
    if (event.kind == PointerDeviceKind.mouse &&
        event.buttons & kPrimaryButton == 0) {
      _otherButton = event.buttons;
      _otherMoved = false;
      _startPoint = _toPhoto(event.localPosition);
    }
    if (!_dragging) _last = event.localPosition;
  }

  void _onMove(PointerMoveEvent event) {
    final button = _otherButton;
    if (button == null) return;
    if (!_otherMoved && (event.localPosition - _last).distance < 4) return;
    if (button == kMiddleMouseButton) {
      _otherMoved = true;
      _show(_startPoint, event.localPosition, _scale);
    } else if (_actions.onRightDrag case final onRightDrag?) {
      _otherMoved = true;
      onRightDrag(_toPhoto(_last), _toPhoto(event.localPosition));
      _last = event.localPosition;
    }
  }

  void _onUp(PointerUpEvent event) {
    final button = _otherButton;
    _otherButton = null;
    if (button == null || _otherMoved) return;
    _ifInside(
      event.localPosition,
      button == kMiddleMouseButton ? _actions.onChoose : _actions.onPick,
    );
  }

  void _onScaleStart(ScaleStartDetails details) {
    _startScale = _scale;
    _startPoint = _toPhoto(details.localFocalPoint);
    _dragging =
        _otherButton == null &&
        _actions.onDrag != null &&
        details.pointerCount == 1 &&
        details.kind != PointerDeviceKind.trackpad;
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    if (_otherButton != null) return;
    if (!_dragging) {
      return _show(
        _startPoint,
        details.localFocalPoint,
        _startScale * details.scale,
      );
    }
    _actions.onDrag?.call(_toPhoto(_last), _toPhoto(details.localFocalPoint));
    _last = details.localFocalPoint;
  }

  void _onScaleEnd(ScaleEndDetails details) {
    if (!_dragging) return;
    _dragging = false;
    // The gesture also ends when a second finger comes down.
    if (details.pointerCount > 1) {
      _actions.onDragCancel?.call();
    } else {
      _actions.onDragEnd?.call();
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      _size = constraints.biggest;
      _position
        .._fitted = _fit
        .._viewSize = _size
        .._photoSize = widget.photoSize;
      // It may have become smaller since.
      if (_position._center case final center?) {
        _position._center = _inside(center);
      }
      return Semantics(
        image: true,
        label: widget.label,
        child: Listener(
          onPointerSignal: _onSignal,
          onPointerDown: _onDown,
          onPointerMove: _onMove,
          onPointerUp: _onUp,
          onPointerCancel: (_) => _otherButton = null,
          onPointerHover: _actions.onHover == null
              ? null
              : (event) {
                  final point = _toPhoto(event.localPosition);
                  final inside = (Offset.zero & widget.photoSize).contains(
                    point,
                  );
                  _actions.onHover!(inside ? point : null);
                },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onScaleStart: _onScaleStart,
            onScaleUpdate: _onScaleUpdate,
            onScaleEnd: _onScaleEnd,
            onTapUp: _actions.onTap == null
                ? null
                : (details) => _ifInside(details.localPosition, _actions.onTap),
            onLongPressStart: _actions.onPick == null
                ? null
                : (details) =>
                      _ifInside(details.localPosition, _actions.onPick),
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
  _PicturePainter(this.view, this.picture)
    : super(repaint: Listenable.merge([view._position, view.widget.repaint]));

  final _PhotoViewState view;
  final ui.Image picture;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = view._scale;
    final origin = size.center(Offset.zero) - view._center * scale;
    final covered = view.widget.covered;
    // One pixel of a pattern covers many pixels of the photo.
    final pixelSize = scale * covered.width / picture.width;
    canvas.drawImageRect(
      picture,
      Offset.zero & Size(picture.width.toDouble(), picture.height.toDouble()),
      origin + covered.topLeft * scale & covered.size * scale,
      Paint()
        ..filterQuality = pixelSize < 1
            ? FilterQuality.medium
            : FilterQuality.none,
    );
    if (view.widget.paintOver case final paintOver?) {
      canvas
        ..translate(origin.dx, origin.dy)
        ..scale(scale);
      final visible = (-origin / scale) & (size / scale);
      paintOver(
        canvas,
        visible.intersect(Offset.zero & view.widget.photoSize),
        scale,
      );
    }
  }

  @override
  bool shouldRepaint(_PicturePainter old) => true;
}

/// Whether the screen is as low as a phone held sideways, so that controls
/// must go beside the picture.
bool isLowScreen(BuildContext context) =>
    MediaQuery.sizeOf(context).height < 500 &&
    MediaQuery.orientationOf(context) == Orientation.landscape;

/// Controls below a picture. With large text on a small screen they scroll, so
/// that some of the picture stays visible.
class ControlsBelow extends StatelessWidget {
  const ControlsBelow({
    super.key,
    required this.available,
    required this.child,
  });

  /// The height for the picture and the controls together.
  final double available;
  final Widget child;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(maxHeight: available * 0.55),
    child: SingleChildScrollView(child: child),
  );
}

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
            tooltip: texts.zoomOut,
            onPressed: () => position.zoom(1 / 1.5),
          ),
          IconButton(
            icon: const Icon(Icons.zoom_in),
            tooltip: texts.zoomIn,
            onPressed: () => position.zoom(1.5),
          ),
        ],
        IconButton(
          icon: const Icon(Icons.fit_screen),
          tooltip: texts.showAll,
          onPressed: position.fit,
        ),
        if (!onlyFit)
          IconButton(
            icon: const Icon(Icons.crop_free),
            tooltip: texts.actualSize,
            onPressed: position.actualSize,
          ),
        if (!onlyFit)
          IconButton(
            icon: const Icon(Icons.swap_horiz),
            tooltip: texts.zoomWidth,
            onPressed: position.fitWidth,
          ),
        if (!onlyFit)
          IconButton(
            icon: const Icon(Icons.swap_vert),
            tooltip: texts.zoomHeight,
            onPressed: position.fitHeight,
          ),
      ],
    ),
  );
}

/// Shows something for as long as it's pressed. Screen readers can't hold a
/// button, so for them it switches on and off.
class HoldButton extends StatelessWidget {
  const HoldButton({
    super.key,
    required this.label,
    required this.isHeld,
    required this.onChanged,
  });

  final String label;
  final bool isHeld;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    toggled: isHeld,
    label: label,
    excludeSemantics: true,
    onTap: () => onChanged(!isHeld),
    child: Listener(
      onPointerDown: (_) => onChanged(true),
      onPointerUp: (_) => onChanged(false),
      onPointerCancel: (_) => onChanged(false),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ),
    ),
  );
}
