import 'package:analysis_server_plugin/plugin.dart';
import 'package:analysis_server_plugin/registry.dart';

import 'src/rules/banned_async_value_unwrap.dart';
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
import 'src/rules/banned_error_throw.dart';
import 'src/rules/banned_external_state_assignment.dart';
import 'src/rules/banned_gesture_without_semantics.dart';
import 'src/rules/banned_icon_button_without_tooltip.dart';
import 'src/rules/banned_id_lowercase.dart';
import 'src/rules/banned_initial_inherited_lookup.dart';
import 'src/rules/banned_intl_format.dart';
import 'src/rules/banned_money_operators.dart';
import 'src/rules/banned_named_route.dart';
import 'src/rules/banned_nested_scrollable.dart';
import 'src/rules/banned_non_auto_dispose_provider.dart';
import 'src/rules/banned_non_top_level_provider.dart';
import 'src/rules/banned_periodic_timer.dart';
import 'src/rules/banned_plain_container.dart';
import 'src/rules/banned_private_widget_function.dart';
import 'src/rules/banned_raw_route.dart';
import 'src/rules/banned_ref_read_in_build.dart';
import 'src/rules/banned_ref_watch_outside_build.dart';
import 'src/rules/banned_route_arguments.dart';
import 'src/rules/banned_singleton_state.dart';
import 'src/rules/banned_stored_build_context.dart';
import 'src/rules/banned_unbounded_user_text.dart';
import 'src/rules/banned_undisposed_field.dart';
import 'src/rules/banned_unguarded_pop.dart';
import 'src/rules/banned_unguarded_set_state.dart';
import 'src/rules/banned_unlabelled_tappable_icon.dart';
import 'src/rules/banned_unremoved_observer.dart';
import 'src/rules/banned_unscaled_decimal_division.dart';
import 'src/rules/banned_unscaled_decimal_rounding.dart';
import 'src/rules/banned_unsized_image.dart';
import 'src/rules/banned_unstable_key.dart';
import 'src/rules/banned_validation_assert.dart';
import 'src/rules/enum_requires_code.dart';

final plugin = SpendwiseLintsPlugin();

class SpendwiseLintsPlugin extends Plugin {
  @override
  String get name => 'spendwise_lints';

  @override
  void register(PluginRegistry registry) {
    registry.registerWarningRule(BannedAsyncValueUnwrap());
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
    registry.registerWarningRule(BannedErrorThrow());
    registry.registerWarningRule(BannedExternalStateAssignment());
    registry.registerWarningRule(BannedInitialInheritedLookup());
    registry.registerWarningRule(BannedMoneyOperators());
    registry.registerWarningRule(BannedNamedRoute());
    registry.registerWarningRule(BannedNestedScrollable());
    registry.registerWarningRule(BannedNonAutoDisposeProvider());
    registry.registerWarningRule(BannedNonTopLevelProvider());
    registry.registerWarningRule(BannedPeriodicTimer());
    registry.registerWarningRule(BannedPlainContainer());
    registry.registerWarningRule(BannedPrivateWidgetFunction());
    registry.registerWarningRule(BannedRouteArguments());
    registry.registerWarningRule(BannedRawRoute());
    registry.registerWarningRule(BannedRefReadInBuild());
    registry.registerWarningRule(BannedRefWatchOutsideBuild());
    registry.registerWarningRule(BannedSingletonState());
    registry.registerWarningRule(BannedStoredBuildContext());
    registry.registerWarningRule(BannedUndisposedField());
    registry.registerWarningRule(BannedUnguardedPop());
    registry.registerWarningRule(BannedUnguardedSetState());
    registry.registerWarningRule(BannedUnremovedObserver());
    registry.registerWarningRule(BannedUnscaledDecimalDivision());
    registry.registerWarningRule(BannedUnscaledDecimalRounding());
    registry.registerWarningRule(BannedUnsizedImage());
    registry.registerWarningRule(BannedUnstableKey());
    registry.registerWarningRule(BannedValidationAssert());
    registry.registerWarningRule(BannedGestureWithoutSemantics());
    registry.registerWarningRule(BannedIconButtonWithoutTooltip());
    registry.registerWarningRule(BannedIntlFormat());
    registry.registerWarningRule(BannedUnboundedUserText());
    registry.registerWarningRule(BannedUnlabelledTappableIcon());
    registry.registerWarningRule(BannedIdLowercase());
    registry.registerWarningRule(EnumRequiresCode());
  }
}
