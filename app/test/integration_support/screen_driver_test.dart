import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../integration_test/support/screen_driver.dart';

const _testTimeout = Timeout(Duration(seconds: 30));
const _fillerHeight = 900.0;
const _panelHeight = 300.0;
const _targetLabel = 'Delete';

void main() {
  testWidgets('a tap lands when a panel rises over the revealed target', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(MaterialApp(home: _LatePanel(onTap: () => taps++)));

    await ScreenDriver(tester).tapText(_targetLabel);

    expect(taps, 1);
  }, timeout: _testTimeout);
}

class _LatePanel extends StatefulWidget {
  const new({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_LatePanel> createState() => _LatePanelState();
}

class _LatePanelState extends State<_LatePanel> {
  final _scroll = ScrollController();
  bool _raised = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_raiseAfterFrame);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _raiseAfterFrame() {
    if (_raised) return;
    _raised = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => setState(() {}));
  }

  @override
  Widget build(BuildContext context) {
    final content = Column(
      children: [
        const SizedBox(height: _fillerHeight),
        TextButton(onPressed: widget.onTap, child: const Text(_targetLabel)),
      ],
    );
    final body = SingleChildScrollView(controller: _scroll, child: content);
    final panel = _raised ? const SizedBox(height: _panelHeight) : null;
    return Scaffold(body: body, bottomNavigationBar: panel);
  }
}
