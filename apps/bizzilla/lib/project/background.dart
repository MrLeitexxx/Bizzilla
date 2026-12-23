import 'dart:async';
import 'dart:isolate';

import 'package:stitch_engine/stitch_engine.dart' show OnProgress;

/// Thrown by [runInBackground] when the work was cancelled.
class Cancelled implements Exception {
  const Cancelled();
}

/// Stops the work it was given to.
class Canceller {
  final _done = Completer<void>();
  void cancel() {
    if (!_done.isCompleted) _done.complete();
  }

  /// Waits for [work], or throws [Cancelled]. The work itself goes on, but
  /// nothing happens with its result.
  Future<T> stops<T>(Future<T> work) =>
      Future.any([work, _done.future.then((_) => throw const Cancelled())]);
}

/// Runs [work] without blocking the screen. [work] must not refer to anything
/// that belongs to the screen, so make it in a top-level function.
Future<T> runInBackground<T>(
  FutureOr<T> Function(OnProgress onProgress) work, {
  OnProgress? onProgress,
  Canceller? canceller,
}) async {
  final port = ReceivePort();
  final result = Completer<T>();
  final isolate = await Isolate.spawn(
    _run<T>,
    (work, port.sendPort),
    onError: port.sendPort,
    onExit: port.sendPort,
  );
  void fail(Object error, [StackTrace? stack]) {
    if (!result.isCompleted) result.completeError(error, stack);
  }

  unawaited(
    canceller?._done.future.then((_) {
      isolate.kill(priority: Isolate.immediate);
      fail(const Cancelled());
    }),
  );
  port.listen((message) {
    switch (message) {
      case final double progress:
        if (!result.isCompleted) onProgress?.call(progress);
      case _Result<T>(:final value):
        if (!result.isCompleted) result.complete(value);
      case _Failure(:final error, :final stack):
        fail(error, stack);
      case [final Object error, _]:
        fail(StateError('$error'));
      case null:
        fail(StateError('The work stopped unexpectedly'));
    }
  });
  try {
    return await result.future;
  } finally {
    port.close();
  }
}

class _Result<T> {
  _Result(this.value);
  final T value;
}

class _Failure {
  _Failure(this.error, this.stack);
  final Object error;
  final StackTrace stack;
}

Future<void> _run<T>((FutureOr<T> Function(OnProgress), SendPort) job) async {
  final (work, port) = job;
  Object message;
  try {
    message = _Result<T>(await work(port.send));
  } catch (error, stack) {
    message = _Failure(error, stack);
  }
  // Hands the result over instead of copying it.
  Isolate.exit(port, message);
}
