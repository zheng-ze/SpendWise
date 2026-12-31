import 'dart:io';

import 'package:drift/native.dart';

const _directoryPrefix = 'spendwise_ledger_';
const _databaseName = 'ledger.sqlite';
const _copyName = 'copy.sqlite';
const _journalSuffix = '-journal';

final class LedgerDatabaseFile {
  new _(this._directory, this._path);

  factory create() {
    final directory = Directory.systemTemp.createTempSync(_directoryPrefix);
    return LedgerDatabaseFile._(directory, '${directory.path}/$_databaseName');
  }

  final Directory _directory;

  final String _path;

  File get _main => File(_path);

  File get _journal => File('$_path$_journalSuffix');

  NativeDatabase open() => NativeDatabase(_main);

  List<int> readBytes() => _main.readAsBytesSync();

  bool get hasJournal => _journal.existsSync();

  LedgerDatabaseFile copy() {
    final target = '${_directory.path}/$_copyName';
    _main.copySync(target);
    if (hasJournal) _journal.copySync('$target$_journalSuffix');
    return LedgerDatabaseFile._(_directory, target);
  }

  void delete() {
    if (_directory.existsSync()) _directory.deleteSync(recursive: true);
  }
}
