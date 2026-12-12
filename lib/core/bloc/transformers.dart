import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

/// One at a time, in order. asyncExpand waits for each handler to finish.
EventTransformer<E> sequential<E>() =>
    (events, mapper) => events.asyncExpand(mapper);

/// Ignore new events while a handler is running.
EventTransformer<E> droppable<E>() => _oneAtATime(restart: false);

/// A new event cancels the running handler. Bloc then ignores that
/// handler's later emits.
EventTransformer<E> restartable<E>() => _oneAtATime(restart: true);

EventTransformer<E> _oneAtATime<E>({required bool restart}) {
  return (events, mapper) {
    StreamSubscription<E>? source;
    StreamSubscription<E>? running;
    var sourceDone = false;
    late final StreamController<E> out;

    out = StreamController<E>(
      sync: true,
      onListen: () {
        source = events.listen(
          (event) {
            if (running != null) {
              if (!restart) return; // droppable: busy, so skip it
              running?.cancel(); // restartable: stop the old one
            }
            late final StreamSubscription<E> current;
            current = mapper(event).listen(
              out.add,
              onError: out.addError,
              onDone: () {
                if (identical(running, current)) running = null;
                if (sourceDone && running == null) out.close();
              },
            );
            running = current;
          },
          onError: out.addError,
          onDone: () {
            sourceDone = true;
            if (running == null) out.close();
          },
        );
      },
      onCancel: () async {
        await running?.cancel();
        await source?.cancel();
      },
    );
    return out.stream;
  };
}
