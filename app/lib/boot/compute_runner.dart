import 'dart:async';
import 'dart:isolate';

typedef AnalysisRunner = Future<R> Function<R>(FutureOr<R> Function() task);

Future<R> runInIsolate<R>(FutureOr<R> Function() task) => Isolate.run(task);

Future<R> runInline<R>(FutureOr<R> Function() task) async => task();
