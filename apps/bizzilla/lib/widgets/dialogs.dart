import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart' show OnProgress;

import '../l10n/texts.dart';
import '../project/background.dart';

/// Shows [message] with one button.
Future<void> showMessage(BuildContext context, String title, String message) =>
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: Text(texts.ok),
          ),
        ],
      ),
    );

/// Asks a question. Returns whether the user chose [action].
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
  String? otherwise,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(otherwise ?? texts.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

/// Asks for a name. Returns null if the user cancels.
Future<String?> askForName(
  BuildContext context, {
  required String title,
  required String initial,
  required String action,
}) {
  final text = TextEditingController(text: initial)
    ..selection = TextSelection(baseOffset: 0, extentOffset: initial.length);
  return showDialog<String>(
    context: context,
    builder: (context) {
      void accept() {
        final name = text.text.trim();
        if (name.isNotEmpty) Navigator.pop(context, name);
      }

      return AlertDialog(
        title: Text(title),
        content: TextField(
          controller: text,
          autofocus: true,
          decoration: InputDecoration(labelText: texts.name),
          onSubmitted: (_) => accept(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(texts.cancel),
          ),
          FilledButton(onPressed: accept, child: Text(action)),
        ],
      );
    },
  );
}

/// Shows progress while [work] runs, with a button to cancel it. Returns null
/// if it was cancelled or failed. Tells the user if it failed.
Future<T?> withProgress<T extends Object>(
  BuildContext context,
  String title,
  Future<T> Function(OnProgress onProgress, Canceller canceller) work, {
  String Function(Object error)? describeError,
}) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  final progress = ValueNotifier<double?>(null);
  final canceller = Canceller();
  final dialog = DialogRoute<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) canceller.cancel();
      },
      child: AlertDialog(
        title: Text(title),
        content: ValueListenableBuilder(
          valueListenable: progress,
          builder: (context, value, _) => LinearProgressIndicator(value: value),
        ),
        actions: [
          TextButton(onPressed: canceller.cancel, child: Text(texts.cancel)),
        ],
      ),
    ),
  );
  navigator.push(dialog);
  Object? failure;
  T? result;
  try {
    result = await work((p) => progress.value = p, canceller);
  } on Cancelled {
    // The user knows.
  } catch (error) {
    failure = error;
  }
  if (dialog.isActive) navigator.removeRoute(dialog);
  if (failure != null && context.mounted) {
    await showMessage(
      context,
      texts.didntWork,
      describeError?.call(failure) ?? '$failure',
    );
  }
  return result;
}
