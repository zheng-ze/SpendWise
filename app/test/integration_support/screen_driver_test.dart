import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../integration_test/support/screen_driver.dart';

const _testTimeout = Timeout(Duration(seconds: 30));
const _fillerHeight = 900.0;
const _panelHeight = 300.0;
const _rowCount = 4;
const _targetLabel = 'Delete';
const _searchHint = 'Search';
const _lateDelay = Duration(seconds: 1);

void main() {
  testWidgets('a tap lands when a panel rises over the revealed target', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(MaterialApp(home: _LatePanel(onTap: () => taps++)));

    await ScreenDriver(tester).tapText(_targetLabel);

    expect(taps, 1);
  }, timeout: _testTimeout);

  testWidgets('scrolling reaches a row that the list has not built', (
    tester,
  ) async {
    final target = find.text(_targetLabel);
    await tester.pumpWidget(const MaterialApp(home: _LongList()));
    expect(target, findsNothing);

    await ScreenDriver(tester).scrollTo(target, within: _LongList);

    expect(target.hitTestable(), findsOneWidget);
  }, timeout: _testTimeout);

  testWidgets('scrolling picks the named list when another one follows it', (
    tester,
  ) async {
    final target = find.text(_targetLabel);
    await tester.pumpWidget(const MaterialApp(home: _SplitScreen()));

    await ScreenDriver(tester)
        .scrollTo(target, within: _SplitScreen, list: _LongList);

    expect(target.hitTestable(), findsOneWidget);
  }, timeout: _testTimeout);

  testWidgets('scrolling goes back up to a row the list has dropped', (
    tester,
  ) async {
    final driver = ScreenDriver(tester);
    final first = find.text('0');
    await tester.pumpWidget(const MaterialApp(home: _LongList()));
    await driver.scrollTo(find.text(_targetLabel), within: _LongList);
    expect(first, findsNothing);

    await driver.scrollTo(first, within: _LongList);

    expect(first.hitTestable(), findsOneWidget);
  }, timeout: _testTimeout);

  testWidgets('scrolling waits for a list that appears late', (tester) async {
    final target = find.text(_targetLabel);
    await tester.pumpWidget(const MaterialApp(home: _LateScreen()));

    await ScreenDriver(tester).scrollTo(target, within: _LateScreen);

    expect(target.hitTestable(), findsOneWidget);
  }, timeout: _testTimeout);

  testWidgets('typing waits for a field that appears late', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: _LateScreen()));

    await ScreenDriver(tester)
        .typeInto(_searchHint, 'lunch', within: _LateScreen);

    expect(find.text('lunch'), findsOneWidget);
  }, timeout: _testTimeout);
}

class _SplitScreen extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Expanded(child: _LongList()),
      Expanded(child: ListView()),
    ],
  );
}

class _LateScreen extends StatefulWidget {
  const new();

  @override
  State<_LateScreen> createState() => _LateScreenState();
}

class _LateScreenState extends State<_LateScreen> {
  late final Timer _arrival;
  bool _arrived = false;

  @override
  void initState() {
    super.initState();
    _arrival = Timer(_lateDelay, () => setState(() => _arrived = true));
  }

  @override
  void dispose() {
    _arrival.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _arrived ? const _LongList() : const SizedBox.shrink();
}

class _LongList extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final list = ListView.builder(
      itemExtent: _fillerHeight,
      itemCount: _rowCount,
      itemBuilder: (context, index) =>
          Text(index == _rowCount - 1 ? _targetLabel : '$index'),
    );
    const search = TextField(
      decoration: InputDecoration(hintText: _searchHint),
    );
    const header = SingleChildScrollView(child: search);
    return Scaffold(
      body: Column(
        children: [
          header,
          Expanded(child: list),
        ],
      ),
    );
  }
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
