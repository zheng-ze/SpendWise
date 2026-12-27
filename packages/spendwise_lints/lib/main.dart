import 'package:analysis_server_plugin/plugin.dart';
import 'package:analysis_server_plugin/registry.dart';
import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:spendwise_lints/src/rules/banned_async_for_each.dart';
import 'package:spendwise_lints/src/rules/banned_async_value_unwrap.dart';
import 'package:spendwise_lints/src/rules/banned_await_in_loop.dart';
import 'package:spendwise_lints/src/rules/banned_build_created_disposable.dart';
import 'package:spendwise_lints/src/rules/banned_build_post_frame_callback.dart';
import 'package:spendwise_lints/src/rules/banned_build_side_effect.dart';
import 'package:spendwise_lints/src/rules/banned_cast.dart';
import 'package:spendwise_lints/src/rules/banned_date_arithmetic.dart';
import 'package:spendwise_lints/src/rules/banned_decimal_text.dart';
import 'package:spendwise_lints/src/rules/banned_decimal_to_double.dart';
import 'package:spendwise_lints/src/rules/banned_dropped_watch.dart';
import 'package:spendwise_lints/src/rules/banned_dynamic.dart';
import 'package:spendwise_lints/src/rules/banned_dynamic_list_view_children.dart';
import 'package:spendwise_lints/src/rules/banned_eager_scroll_column.dart';
import 'package:spendwise_lints/src/rules/banned_enum_default_case.dart';
import 'package:spendwise_lints/src/rules/banned_enum_index.dart';
import 'package:spendwise_lints/src/rules/banned_enum_name.dart';
import 'package:spendwise_lints/src/rules/banned_enum_to_string.dart';
import 'package:spendwise_lints/src/rules/banned_error_throw.dart';
import 'package:spendwise_lints/src/rules/banned_external_state_assignment.dart';
import 'package:spendwise_lints/src/rules/banned_foreign_sort.dart';
import 'package:spendwise_lints/src/rules/banned_gesture_without_semantics.dart';
import 'package:spendwise_lints/src/rules/banned_icon_button_without_tooltip.dart';
import 'package:spendwise_lints/src/rules/banned_id_lowercase.dart';
import 'package:spendwise_lints/src/rules/banned_inert_semantics_button.dart';
import 'package:spendwise_lints/src/rules/banned_initial_inherited_lookup.dart';
import 'package:spendwise_lints/src/rules/banned_intl_format.dart';
import 'package:spendwise_lints/src/rules/banned_isolate_capture.dart';
import 'package:spendwise_lints/src/rules/banned_lazy_iterable_field.dart';
import 'package:spendwise_lints/src/rules/banned_money_operators.dart';
import 'package:spendwise_lints/src/rules/banned_mutation_while_iterating.dart';
import 'package:spendwise_lints/src/rules/banned_named_route.dart';
import 'package:spendwise_lints/src/rules/banned_nested_scrollable.dart';
import 'package:spendwise_lints/src/rules/banned_non_auto_dispose_provider.dart';
import 'package:spendwise_lints/src/rules/banned_non_final_late.dart';
import 'package:spendwise_lints/src/rules/banned_non_top_level_provider.dart';
import 'package:spendwise_lints/src/rules/banned_null_assertion.dart';
import 'package:spendwise_lints/src/rules/banned_nullable_text.dart';
import 'package:spendwise_lints/src/rules/banned_plain_container.dart';
import 'package:spendwise_lints/src/rules/banned_private_widget_function.dart';
import 'package:spendwise_lints/src/rules/banned_raw_route.dart';
import 'package:spendwise_lints/src/rules/banned_ref_read_in_build.dart';
import 'package:spendwise_lints/src/rules/banned_ref_watch_outside_build.dart';
import 'package:spendwise_lints/src/rules/banned_route_arguments.dart';
import 'package:spendwise_lints/src/rules/banned_singleton_state.dart';
import 'package:spendwise_lints/src/rules/banned_stored_build_context.dart';
import 'package:spendwise_lints/src/rules/banned_unbatched_writes.dart';
import 'package:spendwise_lints/src/rules/banned_unbounded_select.dart';
import 'package:spendwise_lints/src/rules/banned_unbounded_user_text.dart';
import 'package:spendwise_lints/src/rules/banned_undisposed_field.dart';
import 'package:spendwise_lints/src/rules/banned_unguarded_pop.dart';
import 'package:spendwise_lints/src/rules/banned_unguarded_set_state.dart';
import 'package:spendwise_lints/src/rules/banned_unlabelled_tappable_icon.dart';
import 'package:spendwise_lints/src/rules/banned_unremoved_observer.dart';
import 'package:spendwise_lints/src/rules/banned_unsafe_element_access.dart';
import 'package:spendwise_lints/src/rules/banned_unscaled_decimal_division.dart';
import 'package:spendwise_lints/src/rules/banned_unscaled_decimal_rounding.dart';
import 'package:spendwise_lints/src/rules/banned_unsized_image.dart';
import 'package:spendwise_lints/src/rules/banned_unstable_key.dart';
import 'package:spendwise_lints/src/rules/banned_untyped_map.dart';
import 'package:spendwise_lints/src/rules/banned_unvalidated_launch_url.dart';
import 'package:spendwise_lints/src/rules/banned_utf16_string_access.dart';
import 'package:spendwise_lints/src/rules/banned_validation_assert.dart';
import 'package:spendwise_lints/src/rules/enum_requires_code.dart';

final plugin = SpendwiseLintsPlugin();

final List<AnalysisRule> spendwiseRules = [
  BannedAsyncValueUnwrap(),
  BannedAwaitInLoop(),
  BannedBuildCreatedDisposable(),
  BannedBuildPostFrameCallback(),
  BannedBuildSideEffect(),
  BannedDateArithmetic(),
  BannedDecimalText(),
  BannedDecimalToDouble(),
  BannedDynamicListViewChildren(),
  BannedEagerScrollColumn(),
  BannedEnumDefaultCase(),
  BannedEnumIndex(),
  BannedEnumName(),
  BannedEnumToString(),
  BannedErrorThrow(),
  BannedExternalStateAssignment(),
  BannedInitialInheritedLookup(),
  BannedMoneyOperators(),
  BannedNamedRoute(),
  BannedNestedScrollable(),
  BannedNonAutoDisposeProvider(),
  BannedNonTopLevelProvider(),
  BannedPlainContainer(),
  BannedPrivateWidgetFunction(),
  BannedRouteArguments(),
  BannedRawRoute(),
  BannedRefReadInBuild(),
  BannedRefWatchOutsideBuild(),
  BannedSingletonState(),
  BannedStoredBuildContext(),
  BannedUndisposedField(),
  BannedUnguardedPop(),
  BannedUnguardedSetState(),
  BannedUnremovedObserver(),
  BannedUnscaledDecimalDivision(),
  BannedUnscaledDecimalRounding(),
  BannedUnsizedImage(),
  BannedUnstableKey(),
  BannedUtf16StringAccess(),
  BannedValidationAssert(),
  BannedGestureWithoutSemantics(),
  BannedIconButtonWithoutTooltip(),
  BannedInertSemanticsButton(),
  BannedIntlFormat(),
  BannedUnboundedUserText(),
  BannedUnlabelledTappableIcon(),
  BannedIdLowercase(),
  EnumRequiresCode(),
  BannedAsyncForEach(),
  BannedCast(),
  BannedDynamic(),
  BannedForeignSort(),
  BannedLazyIterableField(),
  BannedMutationWhileIterating(),
  BannedNonFinalLate(),
  BannedIsolateCapture(),
  BannedNullAssertion(),
  BannedNullableText(),
  BannedUnsafeElementAccess(),
  BannedUnboundedSelect(),
  BannedUnbatchedWrites(),
  BannedDroppedWatch(),
  BannedUntypedMap(),
  BannedUnvalidatedLaunchUrl(),
];

class SpendwiseLintsPlugin extends Plugin {
  @override
  String get name => 'spendwise_lints';

  @override
  void register(PluginRegistry registry) {
    spendwiseRules.forEach(registry.registerWarningRule);
  }
}
