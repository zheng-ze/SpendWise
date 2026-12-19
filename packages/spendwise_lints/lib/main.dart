import 'package:analysis_server_plugin/plugin.dart';
import 'package:analysis_server_plugin/registry.dart';

import 'src/rules/banned_build_created_disposable.dart';
import 'src/rules/banned_build_post_frame_callback.dart';
import 'src/rules/banned_build_side_effect.dart';
import 'src/rules/banned_date_arithmetic.dart';
import 'src/rules/banned_decimal_text.dart';
import 'src/rules/banned_decimal_to_double.dart';
import 'src/rules/banned_dynamic_list_view_children.dart';
import 'src/rules/banned_eager_scroll_column.dart';
import 'src/rules/banned_enum_default_case.dart';
import 'src/rules/banned_enum_index.dart';
import 'src/rules/banned_enum_name.dart';
import 'src/rules/banned_enum_to_string.dart';
import 'src/rules/banned_initial_inherited_lookup.dart';
import 'src/rules/banned_money_operators.dart';
import 'src/rules/banned_nested_scrollable.dart';
import 'src/rules/banned_periodic_timer.dart';
import 'src/rules/banned_plain_container.dart';
import 'src/rules/banned_private_widget_function.dart';
import 'src/rules/banned_stored_build_context.dart';
import 'src/rules/banned_undisposed_field.dart';
import 'src/rules/banned_unguarded_set_state.dart';
import 'src/rules/banned_unremoved_observer.dart';
import 'src/rules/banned_unscaled_decimal_division.dart';
import 'src/rules/banned_unscaled_decimal_rounding.dart';
import 'src/rules/banned_unsized_image.dart';
import 'src/rules/banned_unstable_key.dart';
import 'src/rules/enum_requires_code.dart';

final plugin = SpendwiseLintsPlugin();

class SpendwiseLintsPlugin extends Plugin {
  @override
  String get name => 'spendwise_lints';

  @override
  void register(PluginRegistry registry) {
    registry.registerWarningRule(BannedBuildCreatedDisposable());
    registry.registerWarningRule(BannedBuildPostFrameCallback());
    registry.registerWarningRule(BannedBuildSideEffect());
    registry.registerWarningRule(BannedDateArithmetic());
    registry.registerWarningRule(BannedDecimalText());
    registry.registerWarningRule(BannedDecimalToDouble());
    registry.registerWarningRule(BannedDynamicListViewChildren());
    registry.registerWarningRule(BannedEagerScrollColumn());
    registry.registerWarningRule(BannedEnumDefaultCase());
    registry.registerWarningRule(BannedEnumIndex());
    registry.registerWarningRule(BannedEnumName());
    registry.registerWarningRule(BannedEnumToString());
    registry.registerWarningRule(BannedInitialInheritedLookup());
    registry.registerWarningRule(BannedMoneyOperators());
    registry.registerWarningRule(BannedNestedScrollable());
    registry.registerWarningRule(BannedPeriodicTimer());
    registry.registerWarningRule(BannedPlainContainer());
    registry.registerWarningRule(BannedPrivateWidgetFunction());
    registry.registerWarningRule(BannedStoredBuildContext());
    registry.registerWarningRule(BannedUndisposedField());
    registry.registerWarningRule(BannedUnguardedSetState());
    registry.registerWarningRule(BannedUnremovedObserver());
    registry.registerWarningRule(BannedUnscaledDecimalDivision());
    registry.registerWarningRule(BannedUnscaledDecimalRounding());
    registry.registerWarningRule(BannedUnsizedImage());
    registry.registerWarningRule(BannedUnstableKey());
    registry.registerWarningRule(EnumRequiresCode());
  }
}
