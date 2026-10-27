import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

typedef _UpdateNative = Uint32 Function(Uint32 crc, Pointer<Uint8> data, Size len);
typedef _UpdateDart = int Function(int crc, Pointer<Uint8> data, int len);
typedef _VersionNative = Int32 Function();
typedef _VersionDart = int Function();

/// Binding to `native/libswarm_crc32.{so,dylib}`.
class NativeCrc32 {
  NativeCrc32({String? libraryPath}) {
    final path = libraryPath ?? _defaultPath();
    if (!File(path).existsSync()) {
      throw ArgumentError.value(path, 'libraryPath', 'native library not found (run tool/build_native.sh)');
    }
    final lib = DynamicLibrary.open(path);
    _update = lib.lookupFunction<_UpdateNative, _UpdateDart>('swarm_crc32_update');
    _version = lib.lookupFunction<_VersionNative, _VersionDart>('swarm_crc32_version');
  }

  late final _UpdateDart _update;
  late final _VersionDart _version;

  static String _defaultPath() {
    final ext = Platform.isMacOS ? 'dylib' : (Platform.isWindows ? 'dll' : 'so');
    return 'native/libswarm_crc32.$ext';
  }

  int get version => _version();

  int compute(List<int> bytes, [int crc = 0]) {
    if (bytes.isEmpty) return crc & 0xFFFFFFFF;
    final ptr = malloc<Uint8>(bytes.length);
    try {
      ptr.asTypedList(bytes.length).setAll(0, bytes is Uint8List ? bytes : Uint8List.fromList(bytes));
      return _update(crc & 0xFFFFFFFF, ptr, bytes.length) & 0xFFFFFFFF;
    } finally {
      malloc.free(ptr);
    }
  }
}
