import 'dart:typed_data';

abstract interface class MoneyManagerImport {
  Future<ImportOutcome> run(Uint8List bytes);
}

sealed class ImportOutcome {
  const new();
}

final class ImportSucceeded extends ImportOutcome {
  const new();
}

final class ImportRejected extends ImportOutcome {
  const new(this.errors);

  final List<MoneyManagerImportError> errors;
}

final class ImportSaveFailed extends ImportOutcome {
  const new();
}

final class ImportFailedUnexpectedly extends ImportOutcome {
  const new();
}

sealed class MoneyManagerImportError {
  const new();
}

sealed class MoneyManagerRowError extends MoneyManagerImportError {
  const new(this.sheetRow);

  final int sheetRow;
}

final class UnreadableFile extends MoneyManagerImportError {
  const new();
}

final class MissingColumns extends MoneyManagerImportError {
  const new(this.names);

  final List<String> names;
}

final class UnexpectedColumns extends MoneyManagerImportError {
  const new();
}

final class NoRows extends MoneyManagerImportError {
  const new();
}

final class InvalidDate extends MoneyManagerRowError {
  const new(super.sheetRow);
}

final class MissingAccount extends MoneyManagerRowError {
  const new(super.sheetRow);
}

final class MissingCategory extends MoneyManagerRowError {
  const new(super.sheetRow);
}

final class MissingDestination extends MoneyManagerRowError {
  const new(super.sheetRow);
}

final class UnsupportedType extends MoneyManagerRowError {
  const new(super.sheetRow, this.value);

  final String value;
}

final class InvalidAmount extends MoneyManagerRowError {
  const new(super.sheetRow, this.text);

  final String text;
}

final class UnsupportedCurrency extends MoneyManagerRowError {
  const new(super.sheetRow, this.value);

  final String value;
}
