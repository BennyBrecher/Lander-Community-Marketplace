// Unit tests for the shared seed recipe (core/util/seed.dart): known FNV-1a answers, and the numbers the demo
// businesses' ids gave on the iPhone before the recipe moved here, so the corkboard can never quietly re-hang.
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/util/seed.dart';

void main() {
  test('fnv1a32 gives the published FNV-1a answers', () {
    expect(fnv1a32(''), 0x811C9DC5);
    expect(fnv1a32('a'), 0xE40C292C);
    expect(fnv1a32('foobar'), 0xBF9CF968);
  });

  test('demo business ids keep the seeds the corkboard used on the iPhone before the move', () {
    // Printed on 2026-09-30 by the board's own old recipe (board_layout.dart `_seed`, run on the Dart VM, which is
    // what the iPhone build runs) before it was replaced by this shared one.
    const Map<String, int> before = <String, int>{
      'b01': 3128989786,
      'b07': 3028324072,
      'b10': 897419364,
      'b13': 947752221,
      'b18': 763198412,
      'b24': 2743398739,
    };
    before.forEach((String id, int seed) => expect(fnv1a32(id), seed, reason: id));
  });
}
