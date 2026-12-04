#!/bin/bash
# usage: app-instances.sh <app-bundle>   prints the pid of every running process whose executable is inside the bundle
bundle="$(cd "$1" && pwd)"
ps -axo 'pid=,command=' | awk -v prefix="$bundle/Contents/MacOS/" '{ pid = $1; sub(/^[ ]*[0-9]+[ ]+/, ""); if (index($0, prefix) == 1) print pid }'
