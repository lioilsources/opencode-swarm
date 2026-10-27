#!/bin/sh
set -e
mkdir -p test && cp "$1/tests/swarm_crc32_test.dart" test/
sh tool/build_native.sh >/dev/null
dart pub get >/dev/null
dart analyze --no-fatal-warnings
dart test
