# xharness-catalyst-leak-repro

`xharness apple test --target maccatalyst` never terminates the app when the launch times out. It kills only its `open -n -W` launcher, so the app keeps running, and every retry leaves one more instance behind.

CI: [run 47402974077](https://github.com/TheCodeTraveler/xharness-catalyst-leak-repro/actions/runs/47402974077)
Upstream issue: [dotnet/xharness#1838](https://github.com/dotnet/xharness/issues/1838)

## Repro

On macOS with Xcode 27.2 and the .NET SDK from `global.json`:

```sh
dotnet workload install maccatalyst --version 11.0.100.1 && dotnet tool restore
dotnet build src/CatalystLeak/CatalystLeak.csproj -c Debug -o apps/hang
dotnet xharness apple test --app apps/hang/CatalystLeak.app --target maccatalyst \
  --launch-timeout 00:01:00 --timeout 00:03:00 -o out -v; echo "exit $?"
pgrep -fl apps/hang/CatalystLeak.app/Contents/MacOS/
```

The app is a trimmed `dotnet new maccatalyst` template. It never connects to XHarness's TCP listener, so the launch always times out.

| | Observed | Expected |
|---|---|---|
| Exit code | 90 (`APP_LAUNCH_TIMEOUT`) | 90 |
| Log | `Process open exited with 137`, `Could not find pid in mtouch output.` | `Process open exited with 137`, then XHarness kills the app |
| App after XHarness exits | still running, 1 instance per run | terminated |

## Versions

- .NET SDK 11.0.100 (`global.json`), `net11.0-maccatalyst`, `maccatalyst-arm64`
- `Microsoft.DotNet.XHarness.CLI` 11.0.0-prerelease.26569.1 (`.config/dotnet-tools.json`)
- Mac Catalyst workload set 11.0.100.1 (`Microsoft.NET.Sdk.MacCatalyst` 27.2.11039/11.0.100, needs Xcode 27.2)
- Xcode 27.2 on the `xcode-27` runner

## Cases (`.github/workflows/repro.yml`)

CI is green only when every case matches its expectation. The job summary lists each case with expected vs observed.

- **bug**: runs XHarness twice on one app bundle. Asserts exit 90, both log lines, and exactly 2 instances of the app still running afterwards (`open -n` starts a new instance per run).
- **fix**: same run once, then the user-code workaround kills the bundle's instances (`ci/run-case.sh --kill-leftovers`). Asserts the workaround found an instance and none remain.
- **control**: same app built with `EXIT_ON_LAUNCH`, so it quits by itself. Asserts the app really ran (marker file) and nothing is left running.

Each case uses its own copy of the bundle, and instances are matched by the bundle's `Contents/MacOS/` path, so cases cannot affect each other.

## Root cause

- `AppRunnerBase.RunMacCatalystApp` launches with `open -n -W`. The app is started by LaunchServices, not as a child of `open`.
- On timeout, XHarness cancels and SIGKILLs only `open` (exit 137).
- `TestReporter` finds the app's pid to kill from mlaunch's `Application launched. PID =` line. `open` never prints it, so it logs `Could not find pid in mtouch output.` and never calls `KillAppProcess`.
- `BaseOrchestrator` has no Mac Catalyst cleanup, unlike the simulator path.

Source at xharness main `3aef03a8`: `AppRunnerBase.cs` L89-117, `AppTester.cs` L563-582 and L606-608, `TestReporter.cs` L117-158 and L248-264, `BaseOrchestrator.cs` L183-204.

## Recommended fix

In `AppRunnerBase.RunMacCatalystApp`, list the app's running instances before `open`. After `open` returns, kill every new instance that is still running with `KillTreeAsync`, as the simulator path does (lldb backtrace, SIGABRT for a crash report of the hang, then SIGKILL). Skip the kill after the app's end signal (the app is already exiting) and with `--no-wait`. The issue has the tested diff.
