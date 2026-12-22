final ignoreCommentPattern = RegExp(r'//\s*ignore(_for_file)?:');
const _lineComment = '//';
const _blockOpen = '/*';
const _blockClose = '*/';
const _interpolationOpen = r'${';
const _singleQuote = "'";
const _doubleQuote = '"';
const _tripleLength = 3;
const _delimiterLength = 2;
const _newline = '\n';
const _escape = r'\';
const _rawPrefix = 'r';
final _identifierChar = RegExp(r'[A-Za-z0-9_$]');

List<int> commentLineNumbers(List<String> lines) =>
    _CommentScanner(lines.join(_newline)).scan();

class _CommentScanner {
  _CommentScanner(this._text) {
    _lineStarts.add(0);
    for (var i = 0; i < _text.length; i++) {
      if (_text[i] == _newline) _lineStarts.add(i + 1);
    }
  }

  final String _text;
  final List<int> _lineStarts = [];
  final Set<int> _commentLines = {};
  int _pos = 0;

  List<int> scan() {
    _code(stopAtBrace: false);
    return _commentLines.toList()..sort();
  }

  void _code({required bool stopAtBrace}) {
    var depth = 0;
    while (_pos < _text.length) {
      if (_consumeCommentOrString()) continue;
      final char = _text[_pos++];
      if (char == '}' && stopAtBrace && depth == 0) return;
      depth += _braceDelta(char);
    }
  }

  int _braceDelta(String char) {
    if (char == '{') return 1;
    if (char == '}') return -1;
    return 0;
  }

  bool _consumeCommentOrString() {
    if (_text.startsWith(_lineComment, _pos)) {
      _skipLineComment();
      return true;
    }
    if (_text.startsWith(_blockOpen, _pos)) {
      _skipBlockComment();
      return true;
    }
    if (!_atStringStart()) return false;
    _skipString();
    return true;
  }

  bool _atStringStart() {
    final char = _text[_pos];
    if (_isQuote(char)) return true;
    if (char != _rawPrefix || _pos + 1 >= _text.length) return false;
    final afterIdentifier =
        _pos > 0 && _identifierChar.hasMatch(_text[_pos - 1]);
    return !afterIdentifier && _isQuote(_text[_pos + 1]);
  }

  bool _isQuote(String char) => char == _singleQuote || char == _doubleQuote;

  void _skipLineComment() {
    final start = _pos;
    final end = _text.indexOf(_newline, _pos);
    _pos = end == -1 ? _text.length : end;
    _markLines(start, _pos);
  }

  void _skipBlockComment() {
    final start = _pos;
    var depth = 0;
    do {
      depth += _blockDepthChange();
    } while (depth > 0 && _pos < _text.length);
    _markLines(start, _pos);
  }

  int _blockDepthChange() {
    if (_text.startsWith(_blockOpen, _pos)) {
      _pos += _delimiterLength;
      return 1;
    }
    if (_text.startsWith(_blockClose, _pos)) {
      _pos += _delimiterLength;
      return -1;
    }
    _pos++;
    return 0;
  }

  void _markLines(int start, int end) {
    final last = _lineAt(end - 1);
    for (var line = _lineAt(start); line <= last; line++) {
      _commentLines.add(line);
    }
  }

  int _lineAt(int offset) {
    var low = 0;
    var high = _lineStarts.length - 1;
    while (low < high) {
      final middle = (low + high + 1) ~/ 2;
      if (_lineStarts[middle] <= offset) {
        low = middle;
      } else {
        high = middle - 1;
      }
    }
    return low + 1;
  }

  void _skipString() {
    final raw = _text[_pos] == _rawPrefix;
    if (raw) _pos++;
    final quote = _text[_pos];
    final triple = _text.startsWith(quote * _tripleLength, _pos);
    final delimiter = triple ? quote * _tripleLength : quote;
    _pos += delimiter.length;
    while (_pos < _text.length && !_text.startsWith(delimiter, _pos)) {
      if (!triple && _text[_pos] == _newline) return;
      _skipStringContent(raw: raw);
    }
    _pos = _pos + delimiter.length > _text.length
        ? _text.length
        : _pos + delimiter.length;
  }

  void _skipStringContent({required bool raw}) {
    if (!raw && _text.startsWith(_escape, _pos)) {
      _pos += _delimiterLength;
      return;
    }
    if (!raw && _text.startsWith(_interpolationOpen, _pos)) {
      _pos += _delimiterLength;
      _code(stopAtBrace: true);
      return;
    }
    _pos++;
  }
}
