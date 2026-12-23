#!/bin/zsh
# Runs on APEX. ./build.sh test | app
export PATH=/opt/homebrew/bin:$PATH
cd ${0:a:h} && xcodegen generate >/dev/null || exit 1
common=(-project T3Browser.xcodeproj -scheme T3Browser -derivedDataPath build -destination "platform=macOS")
filter='error:|\.swift:[0-9]+:[0-9]+: warning|Test Case.*(passed|failed)|\*\* '
set -o pipefail
if [[ $1 == app ]]; then perl -e 'alarm shift; exec @ARGV' 540 xcodebuild build -configuration Release $common 2>&1 | grep -E $filter
elif [[ $1 == debug ]]; then perl -e 'alarm shift; exec @ARGV' 540 xcodebuild build -configuration Debug $common 2>&1 | grep -E $filter
else perl -e 'alarm shift; exec @ARGV' 540 xcodebuild test -test-timeouts-enabled YES -default-test-execution-time-allowance 60 $common 2>&1 | grep -E $filter; fi | sort -u | grep -v "linkd\|pboard" | tail -40
