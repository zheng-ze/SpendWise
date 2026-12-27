import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import '../stop_process.dart';

const _shortGrace = Duration(milliseconds: 200);
const _longGrace = Duration(seconds: 20);
const _ready = 'ready';
const _loop = 'echo $_ready; while :; do sleep 0.05; done';

Future<Process> _start(String script) async {
  final process = await Process.start('bash', ['-c', script]);
  addTearDown(() => process.kill(ProcessSignal.sigkill));
  final lines = process.stdout
      .transform(utf8.decoder)
      .transform(const LineSplitter());
  expect(await lines.first, _ready);
  return process;
}

void main() {
  test('stops a process that ignores the first signal', () async {
    final process = await _start("trap '' TERM; $_loop");

    final code = await stopProcess(process, grace: _shortGrace);

    expect(code, -ProcessSignal.sigkill.signalNumber);
  });

  test('lets a process that obeys end on the first signal', () async {
    final process = await _start(_loop);

    final code = await stopProcess(process, grace: _longGrace);

    expect(code, -ProcessSignal.sigterm.signalNumber);
  });
}
