enum Appearance {
  system('system'),
  light('light'),
  dark('dark');

  new(this.code);

  final String code;

  static Appearance fromCode(String? code) => switch (code) {
    'system' => system,
    'light' => light,
    'dark' => dark,
    _ => system,
  };
}
