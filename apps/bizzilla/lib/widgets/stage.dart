import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../project/session.dart';
import 'photo_view.dart';

/// What the menu and the keyboard can do in one step of a project. The step's
/// screen fills it in while it is shown.
class Stage {
  final position = ViewPosition();

  /// The main button, or null if it can't be pressed now.
  VoidCallback? next;

  /// Pastes what was copied. Null where that makes no sense.
  VoidCallback? paste;

  /// The version on screen, or null if there is none.
  ProjectImage? image;

  /// The versions to choose from, and what to do when one is chosen.
  List<ProjectImage> images = const [];
  void Function(ProjectImage image)? onImage;

  void _step(int by) {
    final at = images.indexWhere((other) => other == image) + by;
    if (at >= 0 && at < images.length) onImage?.call(images[at]);
  }

  Map<ShortcutActivator, VoidCallback> get shortcuts => {
    const SingleActivator(LogicalKeyboardKey.enter, control: true): () =>
        next?.call(),
    const SingleActivator(LogicalKeyboardKey.keyV, control: true): ?paste,
    for (final key in const [
      LogicalKeyboardKey.equal,
      LogicalKeyboardKey.add,
      LogicalKeyboardKey.numpadAdd,
    ])
      SingleActivator(key, control: true): () => position.zoom(1.5),
    // Many keyboards need Shift for a plus sign.
    const SingleActivator(
      LogicalKeyboardKey.equal,
      control: true,
      shift: true,
    ): () =>
        position.zoom(1.5),
    for (final key in const [
      LogicalKeyboardKey.minus,
      LogicalKeyboardKey.numpadSubtract,
    ])
      SingleActivator(key, control: true): () => position.zoom(1 / 1.5),
    const SingleActivator(LogicalKeyboardKey.digit8, control: true):
        position.fitWidth,
    const SingleActivator(LogicalKeyboardKey.digit9, control: true):
        position.fitHeight,
    const SingleActivator(LogicalKeyboardKey.digit0, control: true):
        position.fit,
    const SingleActivator(LogicalKeyboardKey.arrowUp, shift: true): () =>
        _step(-1),
    const SingleActivator(LogicalKeyboardKey.arrowDown, shift: true): () =>
        _step(1),
  };
}
