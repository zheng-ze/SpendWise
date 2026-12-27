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
changed files. A rule in `tool/ci_rules.dart` either runs every group on its `flows` platforms, or
follows imports and asks `FlowSelection.groupsFor` (`tool/flow_selection.dart`) for its
`flowsWhenReached` platforms. Without a base, as on `main`, every group runs on every platform.

`groupsFor` applies the first case that matches:

1. **Shared** - the file is reached from the `app/lib` imports of `flow_app.dart` without entering a
   feature, or from the test driver: every group.
2. **Feature** - the file is under a feature (a feature folder of `app/lib/ui/`, or
   `app/lib/import/`; `featureRootOf` in `tool/ui_units.dart`): the groups whose imports reached that
   feature, also for a deleted file. When none did and the app uses the feature: every group.
3. **Reached** - some group's flow file reaches the file: those groups. Reaching one file of a
   feature reaches all of its files.
4. **Uncovered** - the app uses the file and no group reaches it: every group.
5. Otherwise no group. `app/integration_test/app_test.dart` is such a file, because CI passes
   `--flow`; `tool/test/integration_registration_test.dart` checks it.

The groups follow from the imports, so there is no table to maintain.
`tool/test/flow_guard_test.dart` checks the result against the real repository. A platform's shards
are fixed (`flowShards` in `tool/flow_shards.dart`); CI filters each shard to the selected groups,
keeps its number and drops an empty one. The job summary names each selected group with one reason.

A regression in a feature that a flow only passes through, without its robot importing it, can first
show on `main`.

## When main fails

A PR runs a selection of tests and flows, and `main` runs all of them. After a failed push to `main`,
the `main-failures` job ("Report failures on main") of `quality.yml` and of `integration.yml` says
whether the merged PR had run what failed. It runs when the workflow's gate did not succeed and is
outside the gate.

The report is in the run summary of that job. Each failing test file or flow gets one outcome:

- **ran on the PR** - the PR plan selected it.
- **skipped on the PR** - the PR plan left it out. It may be flaky, or may have failed before this PR.
- **platform not run on the PR** - iOS or macOS, which ordinary Dart changes never select, had no
  group in the PR plan.
- **did not finish** - a job left no complete results, for example on a timeout or a lost runner. Any
  failure it did record is still listed.

When every job finished and none names a test or flow, another step failed; read the run. A line that
says "from attempt N" comes from an earlier attempt of the same run.

A comment is posted only when something was skipped, on the PR that was merged as the pushed commit.
Each PR gets one such comment, with one section for each workflow.

The job recalculates the PR's selection from the pushed commit and `github.event.before`
(`tool/main_failures.dart`), so the selection is approximate when `main` moved after the PR ran.

A skipped test or flow that the PR broke is a miss. Fix the selection rules (`tool/ci_rules.dart`),
or the robot when a flow does not import the feature it covers (see "Robots").

The result files come from `--file-reporter=json` for tests and from
`app/build/integration/<platform>/results.json` for flows. Each job uploads its file as
`results-<job>.<run attempt>` on pushes and keeps it for 30 days. `tool/test/ci_workflows_test.dart`
checks those names against the jobs that the report expects.

## Robots

A flow holds named robot actions, robot expectations, ledger checks through `app.ledger` and
`FlowApp` lifecycle calls. It imports only what BOUND-26 allows (`docs/BANNED.md`), so every screen
it touches is visible to the selection through a robot's imports.

A robot lives in `app/integration_test/support/robots/`, keeps a private `ScreenDriver`
(`support/screen_driver.dart`) and imports the widgets of its own feature to scope its finders.
`navigation_robot.dart` and `boot_robot.dart` reach no feature. A feature robot may use
`NavigationRobot`. Controls of shared overlays, such as delete confirmations and picker sheets, are
found globally.

For a new feature folder, add `robots/<folder>_robot.dart` that imports a file of the feature and no
other feature (BOUND-27), then use it from a flow. Until a flow reaches the feature, a change to it
runs every group.

## Key files

- `app/integration_test/app_test.dart` - runs every flow group.
- `tool/flow_shards.dart` - the flow groups and each platform's shards.
- `tool/flow_selection.dart` - the groups a changed file selects.
- `tool/flow_rules.dart` - the robot rule (BOUND-27).
- `app/integration_test/flows/` - the flows; `support/flow_test.dart` declares one.
- `app/integration_test/support/flow_app.dart` - `FlowApp`: launch, background, resume, relaunch.
- `app/integration_test/support/robots/` - the screen actions of the flows.
- `app/test_driver/integration_test.dart` - fails the run unless every declared flow passed, and
  writes failure screenshots.
- `.github/workflows/integration.yml` - a matrix of platform shards, the Android arm64 build and the
  `Integration` summary check.
- `tool/main_failures.dart` - the report after a failed `main` run.
- `tool/ci_gate.sh` - the `Quality`, `Integration` and `Security` summary checks. Each fails unless
  every job in its workflow passed, or was skipped because `changes` set the output named after that
  job to `false`.
- `tool/ci_plan.dart` - picks the platforms and groups on a PR: Dart changes the app or flows reach
  run their groups on Android, Windows and Linux; `app/<platform>/` runs every group on that
  platform; dependency, database, `platform_info` and `ui/common/layout/layout_mode.dart` changes run
  every group on all five, as do `tool/ci_plan.dart`, `tool/integration.dart` and everything they
  import, `tool/ci_gate.sh`, `tool/packages.txt`, the CI actions and `integration.yml`. Other tooling
  changes run no flow. `main` always runs all five.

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
