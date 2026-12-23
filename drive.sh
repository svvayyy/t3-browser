#!/bin/zsh
# ./drive.sh <commands file>: runs the debug build through scripted steps with a fresh profile. See App/UI/DebugDriver.swift.
# Only one run at a time on a Mac: runs share the screen and the pointer.
lock=/tmp/t3b-drive.lock
for i in {1..300}; do mkdir $lock 2>/dev/null && break; [[ -n $(find $lock -maxdepth 0 -mmin +4 2>/dev/null) ]] && rmdir $lock; sleep 1; done
state=$(mktemp -d /tmp/t3b-state.XXXXXX)
trap 'rm -rf $state; rmdir $lock 2>/dev/null' EXIT INT TERM
perl -e 'alarm shift; exec @ARGV' 180 "${0:a:h}/build/Build/Products/Debug/T3 Browser.app/Contents/MacOS/T3 Browser" -stateFolder $state -debugCommands $1 2>&1 | grep -E "STATE|JS|capture|unknown|Fatal|SwiftUI|constraint"
