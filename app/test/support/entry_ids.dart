const _entryIDPrefix = 'e0000000-0000-0000-0000-';
const _entryIDDigits = 12;
const _entryIDPad = '0';

String entryIDFor(int count) {
  return '$_entryIDPrefix${count.toString().padLeft(_entryIDDigits, _entryIDPad)}';
}
