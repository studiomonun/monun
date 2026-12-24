#!/bin/bash
set -eu
cd "$(dirname "$0")"
if ! test -f macos/Runner.xcodeproj/project.pbxproj || ! grep -q 'version: 0.11.1-beta.2+22' pubspec.yaml || ! grep -q 'JeongganboApp' lib/main.dart; then
  echo "모눈 v0.11.1-beta.2 폴더를 확인해 주세요."
  exit 1
fi
echo "MONUN v0.11.1-beta.2 · $PWD"
flutter pub get
flutter run -d macos -t lib/main.dart
