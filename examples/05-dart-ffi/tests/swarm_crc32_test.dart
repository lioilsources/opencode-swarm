import 'dart:convert';
import 'dart:math';

import 'package:swarm_crc32/swarm_crc32.dart';
import 'package:test/test.dart';

void main() {
  final ascii = utf8.encode('123456789');

  group('crc32Dart', () {
    test('known vectors', () {
      expect(crc32Dart(ascii), 0xCBF43926);
      expect(crc32Dart(<int>[]), 0);
      expect(crc32Dart(utf8.encode('The quick brown fox jumps over the lazy dog')), 0x414FA339);
    });
    test('incremental equals one-shot', () {
      final a = utf8.encode('hello ');
      final b = utf8.encode('world');
      expect(crc32Dart(b, crc32Dart(a)), crc32Dart([...a, ...b]));
    });
  });

  test('crc32Hex', () {
    expect(crc32Hex(0xCBF43926), 'cbf43926');
    expect(crc32Hex(0x1), '00000001');
  });

  group('NativeCrc32', () {
    late NativeCrc32 lib;
    setUpAll(() => lib = NativeCrc32());

    test('version', () => expect(lib.version, 1));
    test('known vector and empty input', () {
      expect(lib.compute(ascii), 0xCBF43926);
      expect(lib.compute(<int>[]), 0);
    });
    test('matches Dart reference on random data', () {
      final rnd = Random(42);
      for (final len in [1, 7, 255, 4096, 100000]) {
        final data = List<int>.generate(len, (_) => rnd.nextInt(256));
        final n = lib.compute(data);
        expect(n, crc32Dart(data), reason: 'len=$len');
        expect(n, inInclusiveRange(0, 0xFFFFFFFF));
      }
    });
    test('incremental', () {
      final a = utf8.encode('swarm-');
      final b = utf8.encode('crc');
      expect(lib.compute(b, lib.compute(a)), crc32Dart([...a, ...b]));
    });
    test('missing library throws ArgumentError', () {
      expect(() => NativeCrc32(libraryPath: '/nonexistent/libnope.so'), throwsArgumentError);
    });
  });
}
