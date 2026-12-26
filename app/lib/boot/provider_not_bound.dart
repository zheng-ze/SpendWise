final class ProviderNotBound implements Exception {
  const new(this.providerName);

  final String providerName;

  @override
  String toString() =>
      '$providerName has no binding. app/lib/boot/app_bindings.dart binds it.';
}
