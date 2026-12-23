#!/bin/zsh
# Runs on APEX: ./drive.sh <commands file>. Fresh state every time.
pkill -f "T3 Browser.app/Contents/MacOS/T3 Browser" ; sleep 0.5
rm -rf /tmp/t3b-state
perl -e 'alarm shift; exec @ARGV' 120 "${0:a:h}/build/Build/Products/Debug/T3 Browser.app/Contents/MacOS/T3 Browser" -stateFolder /tmp/t3b-state -debugCommands $1 2>&1 | grep -E "STATE|capture|unknown|Fatal|SwiftUI|constraint"
