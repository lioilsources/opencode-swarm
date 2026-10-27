# Dart FFI binding for a native CRC-32 library

`native/swarm_crc32.c` exports:
```c
uint32_t swarm_crc32_update(uint32_t crc, const uint8_t *data, size_t len);
int32_t  swarm_crc32_version(void);
```
`tool/build_native.sh` compiles it to `native/libswarm_crc32.so` (Linux) / `.dylib` (macOS).

Write the Dart side in `lib/src/` and export it from `lib/swarm_crc32.dart`.

## API (tests depend on it)
```dart
/// Pure-Dart reference implementation (same algorithm as zlib crc32).
int crc32Dart(List<int> bytes, [int crc = 0]);

/// Lower-case, zero-padded 8-digit hex, e.g. crc32Hex(0x1c291ca3) == '1c291ca3'.
String crc32Hex(int crc);

class NativeCrc32 {
  /// Opens the library at [libraryPath], or by default `native/libswarm_crc32.{so,dylib}`
  /// relative to the current working directory (pick the extension by Platform).
  /// Throws [ArgumentError] when the file does not exist.
  NativeCrc32({String? libraryPath});
  int get version;
  /// Checksum of [bytes], continuing from [crc] (0 = fresh). Must free native memory.
  int compute(List<int> bytes, [int crc = 0]);
}
```

## Requirements
- `dart:ffi` + `package:ffi` (`calloc`/`malloc` with `try/finally` free), typedef pairs for native/Dart signatures, lookups done once in the constructor.
- Empty input must work (no zero-size allocation crash).
- Results are unsigned 32-bit ints (`0 <= crc <= 0xFFFFFFFF`).

## Done when
`sh tool/build_native.sh && dart pub get && dart test` passes with `tests/swarm_crc32_test.dart` copied to `test/`; `dart analyze` has no errors.
