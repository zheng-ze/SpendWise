import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/ui/shell/shell_providers.dart';

void selectDestination(ProviderContainer container, ShellDestination value) =>
    container.read(selectedDestinationProvider.notifier).value = value;
