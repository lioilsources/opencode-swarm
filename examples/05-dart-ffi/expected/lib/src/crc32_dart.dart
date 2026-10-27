final List<int> _table = List<int>.generate(256, (i) {
  var c = i;
  for (var k = 0; k < 8; k++) {
    c = (c & 1) != 0 ? 0xEDB88320 ^ (c >> 1) : c >> 1;
  }
  return c;
}, growable: false);

/// Pure-Dart CRC-32 (zlib compatible); pass a previous result as [crc] to continue.
int crc32Dart(List<int> bytes, [int crc = 0]) {
  var c = (~crc) & 0xFFFFFFFF;
  for (final b in bytes) {
    c = _table[(c ^ b) & 0xFF] ^ (c >> 8);
  }
  return (~c) & 0xFFFFFFFF;
}

/// Lower-case, zero-padded 8-digit hex.
String crc32Hex(int crc) => (crc & 0xFFFFFFFF).toRadixString(16).padLeft(8, '0');
