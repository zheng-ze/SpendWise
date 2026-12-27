import 'package:material_ui/material_ui.dart';

import 'package:spendwise/ui/shell/selected_destination.dart';

extension ShellDestinationDisplay on ShellDestination {
  String get label => switch (this) {
    ShellDestination.overview => 'Overview',
    ShellDestination.history => 'History',
    ShellDestination.money => 'Money',
    ShellDestination.settings => 'Settings',
  };

  IconData get icon => switch (this) {
    ShellDestination.overview => Icons.home_outlined,
    ShellDestination.history => Icons.history_outlined,
    ShellDestination.money => Icons.account_balance_wallet_outlined,
    ShellDestination.settings => Icons.settings_outlined,
  };
}
