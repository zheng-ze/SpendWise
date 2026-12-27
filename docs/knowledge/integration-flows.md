# Integration flows

Last reconciled: 2026-12-27

## Feature overview

End-to-end flows that drive the real `SpendWiseApp` against a file-backed Drift database, assert,
relaunch on the persisted file and assert again. Lives in `app/integration_test/`.

## Running

From the repository root:

```bash
dart tool/integration.dart
```

`--platform ios|android|macos|linux|windows` and `--flow <name>` (both repeatable) narrow the run,
where `<name>` is a group in `flowGroups` (`tool/flow_shards.dart`); an unknown name lists the valid
ones. The runner creates a throwaway simulator or
emulator and deletes it afterwards (`tool/integration_devices.dart`). An emulator that ignores the first
stop signal for 30 seconds is force-killed (`tool/stop_process.dart`), because Dart does not exit while
a process it started still runs. A named platform the machine
lacks is an error. A run that was not narrowed by platform fails unless a phone layout ran
(`runPassed` in `tool/integration_plan.dart`). Logs and failure screenshots land in
`app/build/integration/<platform>/`.

For `ios` and `android` the runner builds the app first (`appBuild` in `tool/integration_plan.dart`),
boots the device only after that build succeeded, and passes the artifact to `flutter drive` with
`--use-application-binary`. The build covers only the architecture of the device: Android through
`--target-platform`, iOS through `FLUTTER_XCODE_ARCHS`, because `flutter build ios` without a device
ID gets a generic simulator destination. Desktop platforms let `flutter drive` build. Build and drive
output share `drive.log` and one 45 minute limit, which excludes the boot.

On iOS the runner also launches the app itself (`launchOnSimulator` in `tool/integration_devices.dart`)
on a port it picked, waits until the app accepts connections, and passes the address to `flutter drive`
with `--use-existing-app`. `flutter drive` alone starts the app and the log reader that must catch the
app's address at the same time, and waits without a limit when the reader misses it.

To find where a phone run hangs, read `drive.log` first: `[integration <seconds>s]` lines mark each
phase, and `flutter drive --verbose` names every step after that, from install to the VM service
connection. On iOS, `simulator.log` holds the app's own log, including the progress of each flow, and
`simulator.png` shows the screen at the moment a run failed or hit the limit. CI uploads all of them
when a job fails.

`flutter drive` and `flutter test integration_test` uninstall the app from the device when they
finish, which deletes its data. Never point them at a device or simulator that holds real SpendWise
data.

## Key files

- `app/integration_test/app_test.dart` - runs every flow group.
- `tool/flow_shards.dart` - the flow groups and each platform's shards.
- `app/integration_test/flows/` - the flows; `support/flow_test.dart` declares one.
- `app/integration_test/support/flow_app.dart` - `FlowApp`: launch, background, resume, relaunch.
- `app/integration_test/support/robots/` - screen actions shared by the flows.
- `app/test_driver/integration_test.dart` - fails the run unless every declared flow passed, and
  writes failure screenshots.
- `.github/workflows/integration.yml` - a matrix of platform shards, the Android arm64 build and the
  `Integration` summary check.
- `tool/ci_gate.sh` - the `Quality`, `Integration` and `Security` summary checks. Each fails unless
  every job in its workflow passed, or was skipped because `changes` set the output named after that
  job to `false`.
- `tool/ci_plan.dart` - picks the platforms on a PR: Dart changes the flows reach run Android,
  Windows and Linux; `app/<platform>/` runs that platform; dependency, database, `platform_info` and
  `ui/common/layout/layout_mode.dart` changes run all five, as do `tool/ci_plan.dart`,
  `tool/integration.dart` and everything they import, `tool/ci_gate.sh`, `tool/packages.txt`, the CI
  actions and `integration.yml`. Other tooling changes run no flow. `main` always runs all five.

## Gotchas

- The Android jobs in CI restore Gradle's downloads and local build cache with
  `gradle/actions/setup-gradle`. Its `basic` provider is used because the default one is proprietary.
  Only Android flow shard 1 on `main` saves. The key covers the Gradle files only and has no
  fallback, so after a Flutter or plugin upgrade that leaves them unchanged, the new downloads stay
  uncached until a Gradle file changes or the entry is deleted.
- With `--flow`, the runner writes a `--target` to `app/build/integration/flow_target.dart` that
  calls only those groups (`flowTargetSource` in `tool/flow_shards.dart`). A `--dart-define`
  filter is unavailable because `do_not_use_environment` (SEAM-12) bans reading one.
- Preferences are an in-memory mock (`SharedPreferences.setMockInitialValues` in
  `support/flow_app.dart`), so the preference flows prove that a setting survives an app relaunch,
  not that it reaches disk. The mock also keeps a developer's real settings untouched.
- A layout can still move after a robot scrolls to its target and leave it covered. `AppRobot`
  scrolls again until the target can be hit (`support/robots/app_robot.dart`), and taps anyway after
  its attempts run out.
- A flow that passes its time limit stops at its next `settle`
  (`support/flow_abort.dart`).
- macOS stops drawing frames while the display is asleep or locked, so a flow waits until it times
  out. The runner holds the display awake with `caffeinate` (`tool/integration.dart`); leave the
  screen unlocked.
- `FlowApp.launch` overrides the database connection, clock and initial display preferences and passes
  a fake picker to `appBindings`, the binding list `main()` uses (`support/flow_app.dart`).
- `relaunch` copies the database file to a new directory before closing the app, so the second
  assertion reads what had reached the file while the app was still open.
- A `settle` that times out reports the transient callback count and the widget chain of every active,
  unmuted ticker, found through the `State` objects in the tree (`support/settle.dart`). A frame
  scheduled by repeated `setState` owns no ticker, so the report then lists none.
- Assert absence only after a positive marker has appeared, because analysis results load
  asynchronously (`support/settle.dart`).
- Expected values come from the flow's own data or the ledger, never from seed figures.
