import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'flow_abort.dart';
import 'flow_app.dart';
import 'flow_report.dart';
import 'screen_capture.dart';

export 'flow_app.dart' show FlowApp;

const _bodyTimeout = Duration(minutes: 5);
const _testTimeout = Timeout(Duration(minutes: 6));

typedef FlowBody = Future<void> Function(FlowApp app);

void flowGroup(String name, void Function() declare) {
  final binding = IntegrationTestWidgetsFlutterBinding.instance;
  final report = binding.reportData ??= <String, dynamic>{};
  recordGroup(report, name, declare);
}

void flowTest(String flow, String description, FlowBody body, {DateTime? now}) {
  final binding = IntegrationTestWidgetsFlutterBinding.instance;
  final name = '$flow: $description';
  recordDeclared(binding, name);
  testWidgets(name, (tester) async {
    final app = await FlowApp.create(tester);
    app.now = now ?? app.now;
    var passed = false;
    Future<void> run() async {
      await app.launch();
      await body(app);
      expect(tester.takeException(), isNull);
    }

    final abort = FlowAbort();
    try {
      await abort.guard(run).timeout(_bodyTimeout);
      passed = true;
      recordPassed(binding, name);
    } finally {
      abort.requested = !passed;
      if (!passed) await captureFailure(binding, name);
    }
  }, timeout: _testTimeout);
}
