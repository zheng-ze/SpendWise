import 'widget_rule_base.dart';

export 'widget_rule_base.dart';

const lifecycleClasses = '''
import 'dart:async';
import 'dart:async' as real_async;
import 'dart:math';

class Widget {}
class BuildContext {
  bool get mounted => true;
  T? dependOnInheritedWidgetOfExactType<T extends Object>() => null;
}
abstract class State<T extends Widget> {
  BuildContext get context => BuildContext();
  bool get mounted => true;
  void initState() {}
  void didChangeDependencies() {}
  void dispose() {}
  void setState(void Function() fn) {}
  Widget build(BuildContext context);
}
class StatefulWidget extends Widget {}
class TextEditingController {
  void dispose() {}
}
class ScrollController {
  void dispose() {}
}
class FocusNode {
  void dispose() {}
}
class AnimationController {
  AnimationController({Object? vsync});
  void addListener(void Function() listener) {}
  void dispose() {}
}
class Theme {
  static Object of(BuildContext context) => Object();
}
class MediaQuery {
  static Object of(BuildContext context) => Object();
  static Object sizeOf(BuildContext context) => Object();
}
class NavigatorState {
  bool canPop() => true;
  void pop([Object? result]) {}
  Future<bool> maybePop() async => true;
  void popUntil(bool Function(Object) test) {}
  Future<void> push([Object? a, Object? b]) async {}
  Future<void> pushReplacement([Object? a, Object? b]) async {}
  Future<void> pushAndRemoveUntil([Object? a, Object? b]) async {}
  Future<void> replace([Object? a, Object? b]) async {}
  Future<void> replaceRouteBelow([Object? a, Object? b]) async {}
  Future<void> restorablePush([Object? a, Object? b]) async {}
  Future<void> restorablePushReplacement([Object? a, Object? b]) async {}
  Future<void> restorablePushAndRemoveUntil([Object? a, Object? b]) async {}
  Future<void> restorableReplace([Object? a, Object? b]) async {}
  Future<void> restorableReplaceRouteBelow([Object? a, Object? b]) async {}
  Future<void> pushNamed([Object? a, Object? b]) async {}
  Future<void> popAndPushNamed([Object? a, Object? b]) async {}
  Future<void> pushReplacementNamed([Object? a, Object? b]) async {}
  Future<void> pushNamedAndRemoveUntil([Object? a, Object? b]) async {}
  Future<void> restorablePushNamed([Object? a, Object? b]) async {}
  Future<void> restorablePopAndPushNamed([Object? a, Object? b]) async {}
  Future<void> restorablePushReplacementNamed([Object? a, Object? b]) async {}
  Future<void> restorablePushNamedAndRemoveUntil([Object? a, Object? b]) async {}
}
class Navigator extends Widget {
  Navigator({Object? key, Object? onGenerateRoute, Object? onUnknownRoute, Object? initialRoute, Object? onGenerateInitialRoutes});
  static NavigatorState of(BuildContext context) => NavigatorState();
  static void pop(BuildContext context) {}
  static Future<void> push(BuildContext context, Object route) async {}
  static Future<void> pushNamed(BuildContext context, String name) async {}
}
class MaterialApp extends Widget {
  MaterialApp({Object? routes, Object? onGenerateRoute, Object? onUnknownRoute, Object? initialRoute, Object? onGenerateInitialRoutes, Object? home});
}
class CupertinoApp extends Widget {
  CupertinoApp({Object? routes, Object? onGenerateRoute, Object? onUnknownRoute, Object? initialRoute, Object? home});
}
class WidgetsApp extends Widget {
  WidgetsApp({Object? routes, Object? onGenerateRoute, Object? onUnknownRoute, Object? initialRoute, Object? home});
}
class RouteSettings {
  const RouteSettings({String? name, Object? arguments});
  Object? get arguments => null;
}
class Route {
  late RouteSettings settings;
}
class PageRoute extends Route {
  PageRoute({Object? settings});
}
class MaterialPageRoute implements PageRoute {
  MaterialPageRoute({Object? builder, Object? settings});
  @override
  late RouteSettings settings;
}
class CupertinoPageRoute implements PageRoute {
  CupertinoPageRoute({Object? builder, Object? settings});
  @override
  late RouteSettings settings;
}
class PageRouteBuilder implements PageRoute {
  PageRouteBuilder({Object? builder, Object? settings});
  @override
  late RouteSettings settings;
}
class DialogRoute extends Route {
  DialogRoute({Object? builder, Object? settings});
}
class RawDialogRoute extends Route {
  RawDialogRoute({Object? builder, Object? settings});
}
class MaterialPage extends Route {
  MaterialPage({Object? builder, Object? settings});
}
class CupertinoPage extends Route {
  CupertinoPage({Object? builder, Object? settings});
}
class ModalRoute extends Route {
  static ModalRoute? of(BuildContext context) => null;
}
Future<void> pushAppRoute(BuildContext context, Object route) async {}
Future<void> showDialog() async {}
class SchedulerBinding {
  static final instance = SchedulerBinding();
  void addPostFrameCallback(void Function(Object) callback) {}
}
class WidgetsBindingObserver {}
class WidgetsBinding extends SchedulerBinding {
  static final instance = WidgetsBinding();
  void addObserver(WidgetsBindingObserver observer) {}
  void removeObserver(WidgetsBindingObserver observer) {}
}
class Builder extends Widget {
  Builder({Widget Function(BuildContext)? builder, Widget Function(BuildContext)? build});
}
class Button extends Widget {
  Button({void Function()? onPressed});
}
Future<void> load() async {}
class Timer {
  Timer(Duration duration, void Function() callback);
  Timer.periodic(Duration duration, void Function(Timer) callback);
  void cancel() {}
}
class StreamSubscription<T> {
  void cancel() {}
}
class Stream<T> {
  Stream.empty();
  StreamSubscription<T> listen(void Function(T) onData) =>
      StreamSubscription<T>();
}
Timer? lifecycleTimer;
Random? lifecycleRandom;
real_async.Future<void>? lifecyclePending;
''';

abstract class LifecycleRuleTest extends WidgetRuleTest {
  Future<void> expectReportOnName(
    String path,
    String source,
    String call,
    String name,
  ) async {
    newFile(path, source);
    final offset = source.lastIndexOf(call) + call.indexOf(name);
    await assertDiagnosticsInFile(path, [lint(offset, name.length)]);
  }
}
