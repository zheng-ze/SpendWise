import 'dart:developer' as developer;

import 'package:flutter_riverpod/flutter_riverpod.dart';

const _loggerName = 'spendwise';
const _errorLevel = 1000;

abstract interface class AppLogger {
  void error(String message, {Object? error, StackTrace? stackTrace});
}

class DeveloperLogger implements AppLogger {
  const DeveloperLogger();

  @override
  void error(String message, {Object? error, StackTrace? stackTrace}) {
    developer.log(
      message,
      name: _loggerName,
      level: _errorLevel,
      error: error,
      stackTrace: stackTrace,
    );
  }
}

const AppLogger defaultAppLogger = DeveloperLogger();

final appLoggerProvider = Provider<AppLogger>((ref) => defaultAppLogger);
