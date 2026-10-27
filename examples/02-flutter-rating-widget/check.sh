#!/bin/sh
set -e
mkdir -p test && cp "$1/tests/rating_stars_test.dart" test/
flutter pub get >/dev/null
flutter analyze --no-fatal-infos --no-fatal-warnings
flutter test
