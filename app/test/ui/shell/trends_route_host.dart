import 'package:flutter/widgets.dart';
import 'package:spendwise/ui/stats/trends_route.dart';

import '../../support/ignore_entry.dart';

TransitionRoute<void> trendsRouteIgnoringEntries(VoidCallback onEnded) =>
    TrendsRoute(onEnded: onEnded, onEntryOpened: ignoreEntry);
