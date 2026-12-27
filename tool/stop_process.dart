import 'dart:io';

Future<int> stopProcess(Process process, {required Duration grace}) {
  process.kill();
  return process.exitCode.timeout(
    grace,
    onTimeout: () {
      process.kill(ProcessSignal.sigkill);
      return process.exitCode;
    },
  );
}
