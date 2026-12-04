#!/bin/bash
# Appends one table row per case to $GITHUB_STEP_SUMMARY; the job is green only when every row is PASS.
summary="${GITHUB_STEP_SUMMARY:-/dev/stdout}"
{
  echo "## xharness Mac Catalyst launch-timeout leak"
  echo
  echo "| Case | Expected | Observed |"
  echo "|---|---|---|"
  row() {
    local case_name="$1" expected="$2" verdict="missing: the case did not produce a verdict"
    [ -f "results/$case_name/verdict.txt" ] && verdict="$(cat "results/$case_name/verdict.txt")"
    echo "| $case_name | $expected | $verdict |"
  }
  row bug "xharness times out (exit 90), then 1 app instance per run is still running (2 runs: 2 instances)"
  row fix "same timeout, but killing the bundle's instances afterwards leaves none"
  row control "app quits by itself: nothing left running"
  echo
  echo "A case shows PASS when it matched its expectation. The bug case PASSes when the bug is present."
  echo
  echo "The workflow is green only when the bug case shows the leak and the fix and control cases are clean."
} >> "$summary"
