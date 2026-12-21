// Copyright (C) 2026 Fiber
//
// All rights reserved. This script, including its code and logic, is the
// exclusive property of Fiber. Redistribution, reproduction,
// or modification of any part of this script is strictly prohibited
// without prior written permission from Fiber.
//
// Conditions of use:
// - The code may not be copied, duplicated, or used, in whole or in part,
//   for any purpose without explicit authorization.
// - Redistribution of this code, with or without modification, is not
//   permitted unless expressly agreed upon by Fiber.
// - The name "Fiber" and any associated branding, logos, or
//   trademarks may not be used to endorse or promote derived products
//   or services without prior written approval.
//
// Disclaimer:
// THIS SCRIPT AND ITS CODE ARE PROVIDED "AS IS" WITHOUT WARRANTY OF ANY KIND,
// EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE, OR NON-INFRINGEMENT. IN NO EVENT SHALL
// Fiber BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL,
// EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING BUT NOT LIMITED TO LOSS OF USE,
// DATA, PROFITS, OR BUSINESS INTERRUPTION) ARISING OUT OF OR RELATED TO THE USE
// OR INABILITY TO USE THIS SCRIPT, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
//
// Unauthorized copying or reproduction of this script, in whole or in part,
// is a violation of applicable intellectual property laws and will result
// in legal action.

import 'package:fiber_app_lints/src/fixes/feature/move_constants_to_top.dart';
import 'package:fiber_app_lints/src/fixes/feature/write_view_name_in_snake_case.dart';
import 'package:fiber_app_lints/src/fixes/logs/declare_typed_log_message.dart';
import 'package:fiber_app_lints/src/fixes/naming/write_name_in_snake_case.dart';
import 'package:fiber_app_lints/src/fixes/notifier/add_equality_guard.dart';
import 'package:fiber_app_lints/src/fixes/notifier/add_store.dart';
import 'package:fiber_app_lints/src/fixes/null_helpers/write_null_helper.dart';
import 'package:fiber_app_lints/src/fixes/provider/add_disposed_guard.dart';
import 'package:fiber_app_lints/src/fixes/provider/move_log_messages_to_top.dart';
import 'package:fiber_app_lints/src/fixes/provider/move_notify_after_loop.dart';
import 'package:fiber_app_lints/src/fixes/provider/move_to_init_state.dart';
import 'package:fiber_app_lints/src/fixes/provider/move_to_ready.dart';
import 'package:fiber_app_lints/src/fixes/provider/remove_notify.dart';
import 'package:fiber_app_lints/src/fixes/select/add_select.dart';
import 'package:fiber_app_lints/src/fixes/select/complete_select.dart';
import 'package:fiber_app_lints/src/fixes/select/use_list_in_select.dart';
import 'package:fiber_app_lints/src/fixes/strings/move_to_common.dart';
import 'package:fiber_app_lints/src/fixes/style/add_override.dart';
import 'package:fiber_app_lints/src/fixes/style/remove_comment.dart';
import 'package:fiber_app_lints/src/fixes/theme/add_theme_keyword.dart';
import 'package:fiber_app_lints/src/fixes/theme/complete_theme_parts.dart';
import 'package:fiber_app_lints/src/fixes/theme/remove_color_group.dart';
import 'package:fiber_app_lints/src/fixes/theme/remove_override.dart';
import 'package:fiber_app_lints/src/fixes/theme/rename_theme_class.dart';
import 'package:fiber_app_lints/src/fixes/theme/sort_theme_scale.dart';
import 'package:fiber_app_lints/src/fixes/theme/use_theme_static.dart';
import 'package:fiber_app_lints/src/fixes/theme/use_theme_value.dart';
import 'package:fiber_app_lints/src/fixes/view/convert_to_block_body.dart';
import 'package:fiber_app_lints/src/rules/analytics/analytika_id_name_format.dart';
import 'package:fiber_app_lints/src/rules/architecture/events_in_app.dart';
import 'package:fiber_app_lints/src/rules/architecture/jobs_write_in_app.dart';
import 'package:fiber_app_lints/src/rules/architecture/no_service_in_view.dart';
import 'package:fiber_app_lints/src/rules/assets/no_hardcoded_asset.dart';
import 'package:fiber_app_lints/src/rules/builder/stale_provider_read.dart';
import 'package:fiber_app_lints/src/rules/builder/untyped_provider_builder.dart';
import 'package:fiber_app_lints/src/rules/feature/app_layout.dart';
import 'package:fiber_app_lints/src/rules/feature/constants_at_top.dart';
import 'package:fiber_app_lints/src/rules/feature/duplicate_widget_across_features.dart';
import 'package:fiber_app_lints/src/rules/feature/extension_in_common_extensions.dart';
import 'package:fiber_app_lints/src/rules/feature/navigator_view_annotation.dart';
import 'package:fiber_app_lints/src/rules/feature/navigator_view_name_format.dart';
import 'package:fiber_app_lints/src/rules/feature/no_nested_feature.dart';
import 'package:fiber_app_lints/src/rules/feature/one_class_per_view.dart';
import 'package:fiber_app_lints/src/rules/feature/one_provider_per_feature.dart';
import 'package:fiber_app_lints/src/rules/feature/one_view_per_feature.dart';
import 'package:fiber_app_lints/src/rules/feature/one_widget_per_file.dart';
import 'package:fiber_app_lints/src/rules/feature/view_provider_pair.dart';
import 'package:fiber_app_lints/src/rules/feature/widget_in_widgets_folder.dart';
import 'package:fiber_app_lints/src/rules/format/use_format.dart';
import 'package:fiber_app_lints/src/rules/imports/fiber_imports_only.dart';
import 'package:fiber_app_lints/src/rules/imports/services_only_import.dart';
import 'package:fiber_app_lints/src/rules/logs/log_name_format.dart';
import 'package:fiber_app_lints/src/rules/logs/typed_log_messages_only.dart';
import 'package:fiber_app_lints/src/rules/navigation/use_typed_navigation.dart';
import 'package:fiber_app_lints/src/rules/notifier/unguarded_notify.dart';
import 'package:fiber_app_lints/src/rules/notifier/unremoved_listener.dart';
import 'package:fiber_app_lints/src/rules/notifier/unstored_subscription.dart';
import 'package:fiber_app_lints/src/rules/null_helpers/null_aware_helper_chain.dart';
import 'package:fiber_app_lints/src/rules/null_helpers/unnecessary_null_helper.dart';
import 'package:fiber_app_lints/src/rules/null_helpers/use_blank_check.dart';
import 'package:fiber_app_lints/src/rules/null_helpers/use_null_or_empty_check.dart';
import 'package:fiber_app_lints/src/rules/null_helpers/use_or_empty.dart';
import 'package:fiber_app_lints/src/rules/null_helpers/use_or_zero.dart';
import 'package:fiber_app_lints/src/rules/provider/context_in_provider_field.dart';
import 'package:fiber_app_lints/src/rules/provider/controller_disposed_by_provider.dart';
import 'package:fiber_app_lints/src/rules/provider/disposed_after_await.dart';
import 'package:fiber_app_lints/src/rules/provider/duplicate_notify.dart';
import 'package:fiber_app_lints/src/rules/provider/listener_feedback_loop.dart';
import 'package:fiber_app_lints/src/rules/provider/load_in_constructor.dart';
import 'package:fiber_app_lints/src/rules/provider/log_messages_at_top.dart';
import 'package:fiber_app_lints/src/rules/provider/log_messages_in_provider.dart';
import 'package:fiber_app_lints/src/rules/provider/navigation_in_init_state.dart';
import 'package:fiber_app_lints/src/rules/provider/no_silent_catch.dart';
import 'package:fiber_app_lints/src/rules/provider/notify_after_write.dart';
import 'package:fiber_app_lints/src/rules/provider/notify_in_dispose.dart';
import 'package:fiber_app_lints/src/rules/provider/notify_in_loop.dart';
import 'package:fiber_app_lints/src/rules/provider/provider_depends_on_provider.dart';
import 'package:fiber_app_lints/src/rules/provider/provider_domain_logic.dart';
import 'package:fiber_app_lints/src/rules/provider/provider_file_name.dart';
import 'package:fiber_app_lints/src/rules/provider/provider_member_order.dart';
import 'package:fiber_app_lints/src/rules/provider/provider_naming.dart';
import 'package:fiber_app_lints/src/rules/provider/provider_parameter_name.dart';
import 'package:fiber_app_lints/src/rules/provider/provider_service_field.dart';
import 'package:fiber_app_lints/src/rules/provider/provider_state_extension.dart';
import 'package:fiber_app_lints/src/rules/provider/simple_provider_state.dart';
import 'package:fiber_app_lints/src/rules/provider/state_holds_data.dart';
import 'package:fiber_app_lints/src/rules/provider/state_in_provider_file.dart';
import 'package:fiber_app_lints/src/rules/provider/state_service_read.dart';
import 'package:fiber_app_lints/src/rules/provider/state_types_in_provider_file.dart';
import 'package:fiber_app_lints/src/rules/provider/unused_provider_member.dart';
import 'package:fiber_app_lints/src/rules/provider/useless_notify.dart';
import 'package:fiber_app_lints/src/rules/provider/widget_in_provider.dart';
import 'package:fiber_app_lints/src/rules/select/prefer_provider_select.dart';
import 'package:fiber_app_lints/src/rules/select/select_builder_mismatch.dart';
import 'package:fiber_app_lints/src/rules/select/select_mutable_object.dart';
import 'package:fiber_app_lints/src/rules/strings/displayed_enum_literal.dart';
import 'package:fiber_app_lints/src/rules/strings/no_hardcoded_text.dart';
import 'package:fiber_app_lints/src/rules/strings/repeated_string.dart';
import 'package:fiber_app_lints/src/rules/style/annotate_overrides_outside_theme.dart';
import 'package:fiber_app_lints/src/rules/style/literal_family_in_enum.dart';
import 'package:fiber_app_lints/src/rules/style/no_comment_in_app.dart';
import 'package:fiber_app_lints/src/rules/style/one_member_abstracts_outside_logs.dart';
import 'package:fiber_app_lints/src/rules/theme/no_hardcoded_theme_value.dart';
import 'package:fiber_app_lints/src/rules/theme/no_logic_in_theme.dart';
import 'package:fiber_app_lints/src/rules/theme/no_platform_value_in_theme.dart';
import 'package:fiber_app_lints/src/rules/theme/stale_generated_widgets.dart';
import 'package:fiber_app_lints/src/rules/theme/theme_class_naming.dart';
import 'package:fiber_app_lints/src/rules/theme/theme_class_shape.dart';
import 'package:fiber_app_lints/src/rules/theme/theme_color_groups_linked.dart';
import 'package:fiber_app_lints/src/rules/theme/theme_color_light_dark.dart';
import 'package:fiber_app_lints/src/rules/theme/theme_file_classes.dart';
import 'package:fiber_app_lints/src/rules/theme/theme_files_in_common_theme.dart';
import 'package:fiber_app_lints/src/rules/theme/theme_font_style.dart';
import 'package:fiber_app_lints/src/rules/theme/theme_of_project_family.dart';
import 'package:fiber_app_lints/src/rules/theme/theme_override_only_required.dart';
import 'package:fiber_app_lints/src/rules/theme/theme_parts_complete.dart';
import 'package:fiber_app_lints/src/rules/theme/theme_scale_name_not_value.dart';
import 'package:fiber_app_lints/src/rules/theme/theme_scale_order.dart';
import 'package:fiber_app_lints/src/rules/theme/theme_static_access.dart';
import 'package:fiber_app_lints/src/rules/theme/theme_value_getter.dart';
import 'package:fiber_app_lints/src/rules/theme/theme_value_type.dart';
import 'package:fiber_app_lints/src/rules/view/callback_naming.dart';
import 'package:fiber_app_lints/src/rules/view/controller_in_view.dart';
import 'package:fiber_app_lints/src/rules/view/lazy_list_for_dynamic_data.dart';
import 'package:fiber_app_lints/src/rules/view/navigation_in_widget.dart';
import 'package:fiber_app_lints/src/rules/view/provider_builder_in_view.dart';
import 'package:fiber_app_lints/src/rules/view/provider_outside_view.dart';
import 'package:fiber_app_lints/src/rules/view/state_computed_in_view.dart';
import 'package:fiber_app_lints/src/rules/view/stateless_view.dart';
import 'package:fiber_app_lints/src/rules/view/unused_view_parameter.dart';
import 'package:fiber_app_lints/src/rules/view/view_callback_calls_provider.dart';
import 'package:fiber_app_lints/src/rules/view/view_naming.dart';
import 'package:fiber_app_lints/src/rules/view/view_primitive_parameters.dart';
import 'package:fiber_app_lints/src/rules/view/view_without_async_builder.dart';
import 'package:fiber_app_lints/src/rules/view/view_without_loops.dart';
import 'package:fiber_app_lints/src/rules/view/view_without_methods.dart';
import 'package:fiber_app_lints/src/rules/view/widget_builder_block_body.dart';
import 'package:fiber_lint/fiber_lint.dart';

/// The rules about provider itself: a builder that misses a change, a
/// `select` that rebuilds too often or not at all, a subscription or a
/// listener left behind.
///
/// They hold in any code that uses provider, so they are checked wherever
/// the plugin runs, the package of provider included. `unguarded_notify`
/// and `unremoved_listener` ask for habits not every project shares, so
/// they are opt-in.
final List<Lint> providerLints = <Lint>[
  Lint(rule: StaleProviderRead()),
  Lint(rule: PreferProviderSelect(), fixes: <FixFactory>[AddSelect.new]),
  Lint(rule: SelectBuilderMismatch(), fixes: <FixFactory>[CompleteSelect.new]),
  Lint(rule: SelectMutableObject(), fixes: <FixFactory>[UseListInSelect.new]),
  Lint(rule: UntypedProviderBuilder()),
  Lint(rule: UnstoredSubscription(), fixes: <FixFactory>[AddStore.new]),
  Lint(rule: UnguardedNotify(), fixes: <FixFactory>[AddEqualityGuard.new], isOptIn: true),
  Lint(rule: UnremovedListener(), isOptIn: true),
];

/// The rules of the app side of a Fiber project only: its screens,
/// providers, routes, texts, assets and theme.
///
/// Add each rule here as a [Lint] with its fixes. The rules of both sides
/// belong to `commonLints` of fiber_lint. The plugin checks
/// them only in a package that depends on `fiber_app`.
final List<Lint> appLints = <Lint>[
  Lint(rule: TypedLogMessagesOnly(), fixes: <FixFactory>[DeclareTypedLogMessage.new]),
  Lint(rule: LogNameFormat(), fixes: <FixFactory>[WriteNameInSnakeCase.new]),
  Lint(rule: AnalytikaIdNameFormat()),
  Lint(rule: ServicesOnlyImport()),
  Lint(rule: NoHardcodedText()),
  Lint(rule: NoHardcodedAsset()),
  Lint(rule: UseTypedNavigation()),
  Lint(rule: NoServiceInView()),
  Lint(rule: JobsWriteInApp()),
  Lint(rule: EventsInApp()),
  Lint(rule: UseFormat()),
  Lint(rule: UseOrEmpty(), fixes: <FixFactory>[WriteNullHelper.new]),
  Lint(rule: UseOrZero(), fixes: <FixFactory>[WriteNullHelper.new]),
  Lint(rule: UseNullOrEmptyCheck(), fixes: <FixFactory>[WriteNullHelper.new]),
  Lint(rule: UseBlankCheck(), fixes: <FixFactory>[WriteNullHelper.new]),
  Lint(rule: NullAwareHelperChain(), fixes: <FixFactory>[WriteNullHelper.new]),
  Lint(rule: UnnecessaryNullHelper(), fixes: <FixFactory>[WriteNullHelper.new]),
  Lint(rule: ProviderFileName()),
  Lint(rule: ProviderNaming()),
  Lint(rule: ProviderParameterName()),
  Lint(rule: StateInProviderFile()),
  Lint(rule: StateTypesInProviderFile()),
  Lint(rule: LogMessagesInProvider()),
  Lint(rule: LogMessagesAtTop(), fixes: <FixFactory>[MoveLogMessagesToTop.new]),
  Lint(rule: UnusedProviderMember()),
  Lint(rule: SimpleProviderState()),
  Lint(rule: ProviderStateExtension()),
  Lint(rule: ProviderServiceField()),
  Lint(rule: StateServiceRead()),
  Lint(rule: StateComputedInView()),
  Lint(rule: ViewWithoutMethods()),
  Lint(rule: ViewCallbackCallsProvider()),
  Lint(rule: ViewPrimitiveParameters()),
  Lint(rule: UnusedViewParameter()),
  Lint(rule: ViewWithoutAsyncBuilder()),
  Lint(rule: ControllerInView()),
  Lint(rule: ControllerDisposedByProvider()),
  Lint(rule: ProviderMemberOrder()),
  Lint(rule: NoSilentCatch()),
  Lint(rule: ContextInProviderField()),
  Lint(rule: StateHoldsData()),
  Lint(rule: WidgetInProvider()),
  Lint(rule: NotifyAfterWrite()),
  Lint(rule: UselessNotify()),
  Lint(rule: DuplicateNotify(), fixes: <FixFactory>[RemoveNotify.new]),
  Lint(rule: NotifyInLoop(), fixes: <FixFactory>[MoveNotifyAfterLoop.new]),
  Lint(rule: NotifyInDispose(), fixes: <FixFactory>[RemoveNotify.new]),
  Lint(rule: ListenerFeedbackLoop()),
  Lint(rule: DisposedAfterAwait(), fixes: <FixFactory>[AddDisposedGuard.new]),
  Lint(rule: NavigationInInitState(), fixes: <FixFactory>[MoveToReady.new]),
  Lint(rule: LoadInConstructor(), fixes: <FixFactory>[MoveToInitState.new]),
  Lint(rule: LiteralFamilyInEnum()),
  Lint(rule: AppLayout()),
  Lint(rule: ThemeFilesInCommonTheme()),
  Lint(rule: RepeatedString(), fixes: <FixFactory>[MoveToCommon.new]),
  Lint(rule: OneWidgetPerFile()),
  Lint(rule: ProviderBuilderInView()),
  Lint(rule: NoCommentInApp(), fixes: <FixFactory>[RemoveComment.new]),
  Lint(rule: AnnotateOverridesOutsideTheme(), fixes: <FixFactory>[AddOverride.new]),
  Lint(rule: OneMemberAbstractsOutsideLogs()),
  Lint(rule: NavigationInWidget()),
  Lint(rule: ViewWithoutLoops()),
  Lint(rule: ProviderOutsideView()),
  Lint(rule: ViewNaming()),
  Lint(rule: StatelessView()),
  Lint(rule: FiberImportsOnly()),
  Lint(rule: ThemeOfProjectFamily()),
  Lint(rule: WidgetBuilderBlockBody(), fixes: <FixFactory>[ConvertToBlockBody.new]),
  Lint(rule: OneClassPerView()),
  Lint(rule: OneViewPerFeature()),
  Lint(rule: OneProviderPerFeature()),
  Lint(rule: ViewProviderPair()),
  Lint(rule: NoNestedFeature()),
  Lint(rule: NavigatorViewAnnotation()),
  Lint(rule: NavigatorViewNameFormat(), fixes: <FixFactory>[WriteViewNameInSnakeCase.new]),
  Lint(rule: WidgetInWidgetsFolder()),
  Lint(rule: ExtensionInCommonExtensions()),
  Lint(rule: CallbackNaming()),
  Lint(rule: ConstantsAtTop(), fixes: <FixFactory>[MoveConstantsToTop.new]),
  Lint(rule: ThemeFileClasses()),
  Lint(rule: ThemeClassNaming(), fixes: <FixFactory>[RenameThemeClass.new]),
  Lint(rule: ThemeClassShape(), fixes: <FixFactory>[AddThemeKeyword.new]),
  Lint(rule: ThemeOverrideOnlyRequired(), fixes: <FixFactory>[RemoveOverride.new]),
  Lint(rule: ThemeValueGetter()),
  Lint(rule: ThemeValueType()),
  Lint(rule: ThemeColorGroupsLinked(), fixes: <FixFactory>[RemoveColorGroup.new]),
  Lint(rule: ThemeColorLightDark()),
  Lint(rule: ThemeFontStyle()),
  Lint(rule: NoPlatformValueInTheme()),
  Lint(rule: NoLogicInTheme()),
  Lint(rule: ThemeScaleNameNotValue()),
  Lint(rule: ThemeScaleOrder(), fixes: <FixFactory>[SortThemeScale.new]),
  Lint(rule: ThemePartsComplete(), fixes: <FixFactory>[CompleteThemeParts.new]),
  Lint(rule: ThemeStaticAccess(), fixes: <FixFactory>[UseThemeStatic.new]),
  Lint(rule: NoHardcodedThemeValue(), fixes: <FixFactory>[UseThemeValue.new]),
  Lint(rule: StaleGeneratedWidgets()),
  Lint(rule: ProviderDependsOnProvider()),
  Lint(rule: ProviderDomainLogic()),
  Lint(rule: DuplicateWidgetAcrossFeatures()),
  Lint(rule: DisplayedEnumLiteral()),
  Lint(rule: LazyListForDynamicData()),
];
