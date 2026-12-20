import 'package:spendwise/boot/app_logger.dart';

class RecordingAppLogger implements AppLogger {
  final errors = <({String message, Object? error})>[];

  @override
  void error(String message, {Object? error, StackTrace? stackTrace}) {
    errors.add((message: message, error: error));
  }
}
