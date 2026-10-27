#!/bin/sh
set -e
mkdir -p tests && cp "$1/tests/wordfreq.test.ts" tests/
node --test tests/
