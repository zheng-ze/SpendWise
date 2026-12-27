import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/ui/common/base/one_shot_request.dart';

final NotifierProvider<OneShotRequestNotifier, OneShotRequest?>
historyTrendsRequestProvider =
    NotifierProvider.autoDispose<OneShotRequestNotifier, OneShotRequest?>(
      OneShotRequestNotifier.new,
    );
