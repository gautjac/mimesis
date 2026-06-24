#!/usr/bin/env bash
# Regenerate Mimesis.xcodeproj from project.yml (the .xcodeproj is gitignored).
# Requires XcodeGen: brew install xcodegen
set -euo pipefail
cd "$(dirname "$0")"
xcodegen generate
echo "Generated Mimesis.xcodeproj — open it or build with:"
echo "  xcodebuild -scheme Mimesis -destination 'platform=iOS Simulator,name=iPhone 17' build"
