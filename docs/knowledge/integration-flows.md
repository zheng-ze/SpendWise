# Integration flows

Last reconciled: 2026-12-26

## Feature overview

End-to-end flows that drive the real `SpendWiseApp` against a file-backed Drift database, assert,
relaunch on the persisted file and assert again. Lives in `app/integration_test/`.

## Running

From the repository root:

```bash
dart tool/integration.dart
```

`--platform ios|android|macos|linux|windows` (repeatable) and `--flow <name>` narrow the run, where
`<name>` is a file in `app/integration_test/targets/`. The runner creates a throwaway simulator or
emulator and deletes it afterwards (`tool/integration_devices.dart`). A named platform the machine
lacks is an error. A run that was not narrowed by platform fails unless a phone layout ran
(`runPassed` in `tool/integration_plan.dart`). Logs and failure screenshots land in
`app/build/integration/<platform>/`.

`flutter drive` and `flutter test integration_test` uninstall the app from the device when they
finish, which deletes its data. Never point them at a device or simulator that holds real SpendWise
data.

## Key files

- `app/integration_test/app_test.dart` - runs every flow group.
- `app/integration_test/flows/` - the flows; `support/flow_test.dart` declares one.
- `app/integration_test/support/flow_app.dart` - `FlowApp`: launch, background, resume, relaunch.
- `app/integration_test/support/robots/` - screen actions shared by the flows.
- `app/test_driver/integration_test.dart` - fails the run unless every declared flow passed, and
  writes failure screenshots.
- `.github/workflows/integration.yml` - a platform matrix and the `Integration` summary check.
- `tool/ci_gate.sh` - the `Quality`, `Integration` and `Security` summary checks. Each fails unless
  every job in its workflow passed, or was skipped because `changes` set the output named after that
  job to `false`.

## Gotchas

- Preferences are an in-memory mock (`SharedPreferences.setMockInitialValues` in
  `support/flow_app.dart`), so the preference flows prove that a setting survives an app relaunch,
  not that it reaches disk. The mock also keeps a developer's real settings untouched.
- A flow that passes its time limit stops at its next `settle`
  (`support/flow_abort.dart`).
- macOS stops drawing frames while the display is asleep or locked, so a flow waits until it times
  out. The runner holds the display awake with `caffeinate` (`tool/integration.dart`); leave the
  screen unlocked.
- `FlowApp.launch` overrides the database connection, clock, import file picker and initial display
  preferences (`support/flow_app.dart`). The last one mirrors what `main()` does.
- `relaunch` copies the database file to a new directory before closing the app, so the second
  assertion reads what had reached the file while the app was still open.
- Assert absence only after a positive marker has appeared, because analysis results load
  asynchronously (`support/settle.dart`).
- Expected values come from the flow's own data or the ledger, never from seed figures.
