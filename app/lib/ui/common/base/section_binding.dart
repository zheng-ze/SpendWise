import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

import 'package:spendwise/ui/common/base/section_state.dart';

// MARK: - SectionBinding

/// Rebuilds [builder] when its own section changes and nothing else.
class SectionBinding<T> extends ConsumerWidget {
  const SectionBinding({
    super.key,
    required this.provider,
    required this.builder,
  });

  final ProviderListenable<SectionState<T>> provider;
  final Widget Function(SectionState<T> section) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      builder(ref.watch(provider));
}
