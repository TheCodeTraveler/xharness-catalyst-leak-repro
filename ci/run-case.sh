#!/bin/bash
# usage: run-case.sh <case> <app-bundle> <runs> [--kill-leftovers]
# Runs `xharness apple test --target maccatalyst` <runs> times against the bundle and records what is left running afterwards.
# --kill-leftovers applies the user-code workaround (kill the bundle's instances) after the last run.
set -u
case_name="$1"; app="$2"; runs="$3"; workaround="${4:-}"
here="$(cd "$(dirname "$0")" && pwd)"
out="$PWD/results/$case_name"
mkdir -p "$out"
: > "$out/instances-after-each-run.txt"

for run in $(seq 1 "$runs"); do
  dotnet xharness apple test --app "$app" --target maccatalyst \
    --launch-timeout 00:01:00 --timeout 00:03:00 -o "$out/run$run" -v 2>&1 | tee "$out/xharness-run$run.log"
  echo "${PIPESTATUS[0]}" > "$out/exit-code-run$run.txt"
  echo "run $run: $("$here/app-instances.sh" "$app" | tr '\n' ' ')" >> "$out/instances-after-each-run.txt"
done

"$here/app-instances.sh" "$app" > "$out/instances-before-workaround.txt"
ps -axo 'pid,etime,command' | grep -F "$app/Contents/MacOS/" | grep -v grep > "$out/ps-before-workaround.txt" || true
if [ "$workaround" = "--kill-leftovers" ]; then
  xargs kill -KILL < "$out/instances-before-workaround.txt" 2>/dev/null || true
  for _ in $(seq 1 40); do
    [ -z "$("$here/app-instances.sh" "$app")" ] && break
    sleep 0.25
  done
fi
"$here/app-instances.sh" "$app" > "$out/instances-final.txt"
echo "$runs" > "$out/runs.txt"
cat "$out/instances-after-each-run.txt"
exit 0
