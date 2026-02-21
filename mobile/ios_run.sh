#!/bin/bash
# Pre-build script for Flutter iOS on Xcode 26.2
# Works around the "Framework 'Pods_Runner' not found" bug
# by pre-building the Pods project before Flutter's Xcode build

set -e

MOBILE_DIR="$(cd "$(dirname "$0")" && pwd)"
PODS_PROJECT="$MOBILE_DIR/ios/Pods/Pods.xcodeproj"

echo "🔧 Pre-building Pods-Runner framework for iOS Simulator..."
xcodebuild \
  -project "$PODS_PROJECT" \
  -target Pods-Runner \
  -configuration Debug \
  -sdk iphonesimulator \
  ONLY_ACTIVE_ARCH=NO \
  "BUILD_DIR=$MOBILE_DIR/build/ios" \
  2>&1 | tail -3

echo "✅ Pods-Runner framework pre-built"
echo ""
echo "🚀 Starting Flutter run..."
exec /Users/rentamac/development/flutter/bin/flutter run "$@"
