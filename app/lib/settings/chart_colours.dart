enum ChartColours {
  categoryColours('categoryColours'),
  themeShades('themeShades'),
  contrasting('contrasting');

  new(this.code);

  final String code;

  static ChartColours fromCode(String? code) => switch (code) {
    'categoryColours' => categoryColours,
    'themeShades' => themeShades,
    'contrasting' => contrasting,
    _ => categoryColours,
  };
}
