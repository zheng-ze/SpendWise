const boundariesGroup = 'boundaries';
const hygieneGroup = 'hygiene';

class Finding {
  const Finding({
    required this.id,
    required this.banned,
    required this.alternative,
    required this.path,
    required this.line,
    this.detail,
  });

  final String id;
  final String banned;
  final String alternative;
  final String path;
  final int line;
  final String? detail;

  @override
  String toString() {
    final message = '$path:$line: [$id] $banned; $alternative';
    return detail == null ? message : '$message ($detail)';
  }
}

class RepoRule {
  const RepoRule({
    required this.id,
    required this.group,
    required this.banned,
    required this.alternative,
  });

  final String id;
  final String group;
  final String banned;
  final String alternative;

  Finding at(String path, int line, {String? detail}) => Finding(
    id: id,
    banned: banned,
    alternative: alternative,
    path: path,
    line: line,
    detail: detail,
  );
}
