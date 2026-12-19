import 'widget_rule_base.dart';

export 'widget_rule_base.dart';

const lifecycleClasses = '''
import 'dart:async';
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
  Future<void> push(Object route) async {}
  bool canPop() => true;
  void pop([Object? result]) {}
  Future<bool> maybePop() async => true;
  void popUntil(bool Function(Object) test) {}
}
class Navigator {
  static NavigatorState of(BuildContext context) => NavigatorState();
  static void pop(BuildContext context) {}
}
class RouteSettings {
  const RouteSettings({String? name, Object? arguments});
  Object? get arguments => null;
}
class Route {
  RouteSettings get settings => const RouteSettings();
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
