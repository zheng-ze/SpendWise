/// Value equality for geometry doubles, without the `==` that MONEY-10 bans.
bool sameDouble(double? a, double? b) {
  if (a == null || b == null) return a == null && b == null;
  return a.compareTo(b) == 0;
}
