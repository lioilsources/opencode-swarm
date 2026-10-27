#!/bin/sh
# Builds native/libswarm_crc32.{so,dylib} with the system C compiler.
set -e
cd "$(dirname "$0")/.."
case "$(uname -s)" in
  Darwin) out=native/libswarm_crc32.dylib ;;
  *)      out=native/libswarm_crc32.so ;;
esac
${CC:-cc} -O2 -shared -fPIC -o "$out" native/swarm_crc32.c
echo "$out"
