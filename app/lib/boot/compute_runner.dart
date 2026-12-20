import 'dart:async';
import 'dart:isolate';

Future<R> runInIsolate<R>(FutureOr<R> Function() task) => Isolate.run(task);
