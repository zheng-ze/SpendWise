import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';
import 'package:spendwise/ui/common/layout/layout_mode_scope.dart';
import 'package:spendwise/ui/common/layout/navigation_metrics_constants.dart';
import 'package:spendwise/ui/common/navigation/app_page_route.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';

const confirmationOpenMaxWidth = 360.0;

const confirmationHorizontalMargin = 24.0;

const confirmationVerticalMargin = 24.0;

const confirmationOpenDimOpacity = 0.2;

const confirmationPhoneDimOpacity = 0.32;

const confirmationNoInset = 0.0;

const Color confirmationBarrier = Colors.transparent;

const confirmationTransitionMillis = 260;

const confirmationSlideOffsetY = 32.0;

const confirmationSlideOffsetFraction = 0.0;

const Cubic confirmationTransitionCurve = Curves.easeOut;

Future<T?> showConfirmation<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  final navigator = Navigator.of(context, rootNavigator: true);
  final themes = InheritedTheme.capture(from: context, to: navigator.context);
  final route = _ConfirmationRoute<T>(builder: builder, themes: themes);
  return pushAppRoute(context, route, rootNavigator: true);
}

class _ConfirmationRoute<T> extends ModalRoute<T> {
  new({required this.builder, required this.themes});

  final WidgetBuilder builder;

  final CapturedThemes themes;

  @override
  Duration get transitionDuration =>
      const Duration(milliseconds: confirmationTransitionMillis);

  @override
  bool get opaque => false;

  @override
  bool get barrierDismissible => true;

  @override
  Color? get barrierColor => confirmationBarrier;

  @override
  String? get barrierLabel {
    final navigatorContext = navigator?.context;
    if (navigatorContext == null) return null;
    return MaterialLocalizations.of(navigatorContext).modalBarrierDismissLabel;
  }

  @override
  bool get maintainState => true;

  @override
  TraversalEdgeBehavior get traversalEdgeBehavior =>
      TraversalEdgeBehavior.closedLoop;

  @override
  TraversalEdgeBehavior get directionalTraversalEdgeBehavior =>
      TraversalEdgeBehavior.closedLoop;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return themes.wrap(_ConfirmationPage<T>(route: this));
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: confirmationTransitionCurve,
    );
    final slide = AnimatedBuilder(
      animation: curved,
      child: child,
      builder: (context, child) => Transform.translate(
        offset: Offset(
          confirmationSlideOffsetFraction,
          (1 - curved.value) * confirmationSlideOffsetY,
        ),
        child: child,
      ),
    );
    return FadeTransition(opacity: curved, child: slide);
  }
}

class _ConfirmationPage<T> extends StatelessWidget {
  const new({required this.route});

  final _ConfirmationRoute<T> route;

  @override
  Widget build(BuildContext context) {
    final open = LayoutModeScope.maybeOf(context) == LayoutMode.open;
    final railInset = open
        ? openRailGutter + MediaQuery.paddingOf(context).right
        : confirmationNoInset;
    final dimOpacity = open
        ? confirmationOpenDimOpacity
        : confirmationPhoneDimOpacity;
    final dimColor = context.colors.text.withValues(alpha: dimOpacity);
    final dim = Positioned.fill(
      right: railInset,
      child: IgnorePointer(child: ColoredBox(color: dimColor)),
    );
    final dialog = open
        ? Positioned.fill(
            right: railInset,
            child: SafeArea(
              right: false,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: confirmationHorizontalMargin,
                    vertical: confirmationVerticalMargin,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: confirmationOpenMaxWidth,
                    ),
                    child: Builder(builder: route.builder),
                  ),
                ),
              ),
            ),
          )
        : DisplayFeatureSubScreen(
            child: SafeArea(
              child: Center(child: Builder(builder: route.builder)),
            ),
          );
    return Stack(children: [dim, dialog]);
  }
}
