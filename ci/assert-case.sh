#!/bin/bash
# usage: assert-case.sh <case> <bug|clean>
# bug:   every run timed out the launch the way the issue describes AND one instance per run is still running.
# clean: no instance is left, and (control) the app really launched.
# Writes results/<case>/verdict.txt ("PASS ..." or "FAIL ...") for the job summary.
case_name="$1"; expectation="$2"
out="$PWD/results/$case_name"
fail() { echo "FAIL $*" | tee "$out/verdict.txt"; exit 1; }
[ -f "$out/runs.txt" ] || fail "case did not run (no runs.txt)"
runs="$(cat "$out/runs.txt")"

if [ "$case_name" != "control" ]; then
  for run in $(seq 1 "$runs"); do
    code="$(cat "$out/exit-code-run$run.txt")"
    [ "$code" = "90" ] || fail "run $run: xharness exit code $code, expected 90 (APP_LAUNCH_TIMEOUT)"
    grep -qF "Process open exited with 137" "$out/xharness-run$run.log" || fail "run $run: log lacks 'Process open exited with 137'"
    grep -qF "Could not find pid in mtouch output." "$out/xharness-run$run.log" || fail "run $run: log lacks 'Could not find pid in mtouch output.'"
  done
fi

before="$(grep -c . "$out/instances-before-workaround.txt")"
final="$(grep -c . "$out/instances-final.txt")"

case "$expectation" in
  bug)
    [ "$before" -eq "$runs" ] || fail "$before instance(s) left after $runs run(s), expected $runs (one new instance per run because of 'open -n')"
    echo "PASS $runs run(s) left $before app instance(s) running after xharness exited" | tee "$out/verdict.txt"
    ;;
  clean)
    [ "$final" -eq 0 ] || fail "$final instance(s) still running"
    if [ "$case_name" = "control" ]; then
      [ -f "$HOME/catalyst-leak-control-ran.txt" ] || fail "the control app never ran (no marker file)"
      grep -qF "Running open" "$out/xharness-run1.log" || fail "xharness never launched the app"
    else
      [ "$before" -eq "$runs" ] || fail "workaround had nothing to kill ($before instance(s)), so the fix case proves nothing"
    fi
    echo "PASS no app instance left running (before workaround: $before)" | tee "$out/verdict.txt"
    ;;
  *) fail "unknown expectation $expectation" ;;
esac
