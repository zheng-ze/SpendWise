import 'package:flutter/foundation.dart';
import 'package:spendwise/ui/common/navigation/app_page_route.dart';
import 'package:spendwise/ui/stats/trends_flow.dart';

class TrendsRoute extends AppPageRoute<void> {
  TrendsRoute({required VoidCallback onEnded})
    : super(builder: (_) => TrendsFlow(onEnded: onEnded));
}
