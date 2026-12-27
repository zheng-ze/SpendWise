import 'package:spendwise/ui/shell/shell_providers.dart';

String shellModeLabel(ShellLayoutMode mode) => switch (mode) {
  ShellLayoutMode.phone => 'phone',
  ShellLayoutMode.open => 'open',
  ShellLayoutMode.desktop => 'desktop',
};
