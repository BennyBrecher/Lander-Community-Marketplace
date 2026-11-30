// The request ID maker, and a guard against the mistake that broke posting and sending in every browser.
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/request_id.dart';

void main() {
  test('a request ID is 32 hex characters', () {
    expect(newRequestId(), matches(RegExp(r'^[0-9a-f]{32}$')));
  });

  test('two request IDs made in a row differ', () {
    expect(newRequestId(), isNot(newRequestId()));
  });

  test('it only ever asks the random source for a byte, which every platform can give', () {
    final _RecordingRandom random = _RecordingRandom();
    newRequestId(random);
    expect(random.asked, hasLength(16));
    expect(random.asked.every((int max) => max == 256), isTrue);
  });

  // In a browser Dart's whole numbers are JavaScript numbers: a shift by 32 or more wraps round, so `1 << 32`
  // is 0 there and correct everywhere else. No test that runs on this laptop can see that, so the source is
  // checked instead: no file under lib/ may shift by 32 or more.
  test('no source file shifts a number by 32 or more (wrong in a browser)', () {
    final RegExp wideShift = RegExp(r'<<\s*(3[2-9]|[4-9]\d)\b');
    final List<String> offenders = <String>[];
    for (final FileSystemEntity entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final List<String> lines = entity.readAsLinesSync();
      for (int i = 0; i < lines.length; i += 1) {
        final String code = lines[i].split('//').first;
        if (wideShift.hasMatch(code)) offenders.add('${entity.path}:${i + 1}');
      }
    }
    expect(offenders, isEmpty);
  });
}

class _RecordingRandom implements Random {
  final List<int> asked = <int>[];

  @override
  int nextInt(int max) {
    asked.add(max);
    return 7;
  }

  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0;
}
