# Integration flows

Last reconciled: 2027-01-01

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
ones. `--base <ref>` runs the groups that CI would plan on any platform for `<ref>...HEAD`, on the
requested or available platforms. It reads committed changes only, so commit first, and it must run
from the repository root. It cannot be combined with `--flow`. When no group is selected it says so
and exits 0 (`_affectedSince` in `tool/integration.dart`). The runner creates a throwaway simulator or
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

## Which groups run

CI plans a set of groups for each platform (`planFor` in `tool/ci_plan.dart`), as the union over the
changed files. The `core` group holds the few flows that guard saving, balances, recurrence, import,
recovery and deletion. The other groups hold the rest of each feature's flows and run only when that
feature changes. A rule in `tool/ci_rules.dart` either runs `core` on its `flows` platforms, or
follows imports and asks `FlowSelection.groupsFor` (`tool/flow_selection.dart`) for its
`flowsWhenReached` platforms. A push to `main` is compared with the commit before it, so it selects
what its PR selected. Nightly and manual runs have no base and run every group on every platform.

`groupsFor` applies the first case that matches:

1. **Shared** - the file is reached from the `app/lib` imports of `flow_app.dart` without entering a
   feature, or from the test driver: `core`.
2. **Feature** - the file is under a feature (a feature folder of `app/lib/ui/`, or
   `app/lib/import/`; `featureRootOf` in `tool/ui_units.dart`): the groups whose imports reached that
   feature, also for a deleted file. When none did and the app uses the feature: `core`.
3. **Common** - the file is outside every feature and outside `app/integration_test/`, and `core`
   reaches it: `core` alone, even when other groups reach it too.
4. **Reached** - some group's flow file reaches the file: those groups. Reaching one file of a
   feature reaches all of its files. A robot or flow support file selects every group that uses it.
5. **Uncovered** - the app uses the file and no group reaches it: `core`.
6. Otherwise no group. `app/integration_test/app_test.dart` is such a file, because CI passes
   `--flow`; `tool/test/integration_registration_test.dart` checks it.

The groups follow from the imports, so there is no table to maintain. A flow is a core flow when it
is declared in `core_flows.dart`. Add one there only when it guards against lost data or wrong totals
that no other core flow covers, because every shared change runs it.

Android covers the phone layout and Linux the desktop layout. Domain, analysis, boot, ledger,
persistence and settings code has no layout, so its groups run on Linux only.

`tool/test/flow_guard_test.dart` checks the result against the real repository. A platform's shards
are fixed (`flowShards` in `tool/flow_shards.dart`); CI filters each shard to the selected groups,
keeps its number and drops an empty one. The job summary names each selected group with one reason.

A regression in a feature that a flow only passes through, without its robot importing it, can first
show in the nightly run. So can a shared change that breaks a flow outside `core`, and a fault that
only iOS, macOS or Windows has, because few changes select them. A change without UI can also break
Android alone.
Start the workflow by hand for a full run before a release.

A green tip of `main` does not prove that the flows pass: a push that selects no flow is green even
when the push before it failed. Check the latest nightly run instead.

## Robots

A flow holds named robot actions, robot expectations, ledger checks through `app.ledger` and
`FlowApp` lifecycle calls. It imports only what BOUND-26 allows (`docs/BANNED.md`), so every screen
it touches is visible to the selection through a robot's imports.

A robot lives in `app/integration_test/support/robots/`, keeps a private `ScreenDriver`
(`support/screen_driver.dart`) and imports the widgets of its own feature to scope its finders.
`navigation_robot.dart` and `boot_robot.dart` reach no feature. A feature robot may use
`NavigationRobot`. Controls of shared overlays, such as delete confirmations and picker sheets, are
found globally.

A list builds only the rows near its viewport, and the viewport can stay short after a keyboard
closes: Android has kept the keyboard inset after the keyboard was gone. A robot therefore calls
`ScreenDriver.scrollTo` before it uses a row that can sit below the first screen.

For a new feature folder, add `robots/<folder>_robot.dart` that imports a file of the feature and no
other feature (BOUND-27), then use it from a flow. Until a flow reaches the feature, a change to it
runs `core`, which does not test it.

## Key files

- `app/integration_test/app_test.dart` - runs every flow group.
- `tool/flow_shards.dart` - the flow groups, and each platform's shards and CI machine.
- `tool/flow_selection.dart` - the groups a changed file selects.
- `tool/flow_rules.dart` - the robot rule (BOUND-27).
- `app/integration_test/flows/` - the flows; `support/flow_test.dart` declares one.
- `app/integration_test/support/flow_app.dart` - `FlowApp`: launch, background, resume, relaunch.
- `app/integration_test/support/robots/` - the screen actions of the flows.
- `app/test_driver/integration_test.dart` - fails the run unless every declared flow passed, and
  writes failure screenshots.
- `.github/workflows/integration.yml` - a matrix of platform shards, the Android arm64 build and the
  `Integration` summary check.
- `tool/ci_gate.sh` - the `Quality`, `Integration` and `Security` summary checks. Each fails unless
  every job in its workflow passed, or was skipped because `changes` set the output named after that
  job to `false`.
- `tool/ci_plan.dart` - picks the platforms and groups on a PR or a push to `main`. Dart changes the
  app or flows reach run their groups on Linux, and on Android too unless the code has no layout.
  `app/<platform>/` runs `core` on that platform. Dependency, database, `platform_info` and
  `ui/common/layout/layout_mode.dart` changes run `core` on all five, as do `tool/ci_gate.sh`,
  `tool/packages.txt`, the CI actions, `integration.yml`, unrecognised paths, and
  `tool/integration.dart` with what it imports other than through `tool/ci_plan.dart`.
  `tool/ci_plan.dart` and what only it imports run `core` on Linux, to prove that the planned matrix
  still runs. Other tooling changes and `.gitignore` files run no flow.

## Gotchas

- The Android jobs in CI restore Gradle's downloads and local build cache with
  `gradle/actions/setup-gradle`. Its `basic` provider is used because the default one is proprietary.
  Only Android flow shard 1 on `main` saves, which includes the nightly run. The key covers the
  Gradle files only and has no fallback, so after a Flutter or plugin upgrade that leaves them
  unchanged, the new downloads stay uncached until a Gradle file changes or the entry is deleted.
- With `--flow`, the runner writes a `--target` to `app/build/integration/flow_target.dart` that
  calls only those groups (`flowTargetSource` in `tool/flow_shards.dart`). A `--dart-define`
  filter is unavailable because `do_not_use_environment` (SEAM-12) bans reading one.
- Preferences are an in-memory mock (`SharedPreferences.setMockInitialValues` in
  `support/flow_app.dart`), so the preference flows prove that a setting survives an app relaunch,
  not that it reaches disk. The mock also keeps a developer's real settings untouched.
- A layout can still move after a robot scrolls to its target and leave it covered. `ScreenDriver`
  scrolls again until the target can be hit (`support/screen_driver.dart`), and taps anyway after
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
