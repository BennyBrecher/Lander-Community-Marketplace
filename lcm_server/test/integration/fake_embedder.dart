// A stand-in embedder for the tests: fixed vectors chosen by marker words, no network. A text gets the vector of
// the first marker it contains; a text with no marker gets a vector of its own direction, at right angles to every
// marker's, so its closeness to anything marked is 0. The yardstick's ordinary posts hold no marker, so a marked
// request's floor is 0 and its match score is its closeness plus or minus the category head start.
import 'dart:math' as math;

import 'package:lcm_server/src/matching/embedder.dart';
import 'package:lcm_server/src/matching/yardstick.dart';

class FakeEmbedder implements Embedder {
  FakeEmbedder(this.markers);

  /// Marker word (small letters) to its vector's first numbers; the rest are zeros.
  final Map<String, List<double>> markers;

  /// When true the embedder "is down": every call answers no vectors.
  bool down = false;

  /// Every text sent, in order, to count what was embedded. The yardstick's ordinary posts are left out: they
  /// are sent once per embedder, whichever test happens to need them first.
  final List<String> sent = [];

  @override
  bool get configured => true;

  @override
  Future<List<List<double>>?> embed(List<String> texts) async {
    if (down) return null;
    sent.addAll(texts.where((t) => !ordinaryPosts.contains(t)));
    return [for (final t in texts) vectorOf(t)];
  }

  @override
  Future<bool> answers() async => !down;

  List<double> vectorOf(String text) {
    final lower = text.toLowerCase();
    for (final MapEntry(:key, :value) in markers.entries) {
      if (lower.contains(key)) {
        return [
          ...value,
          ...List.filled(embeddingDimensions - value.length, 0.0),
        ];
      }
    }
    return [...List.filled(embeddingDimensions - 1, 0.0), 1.0];
  }
}

/// The first two numbers of a unit vector whose closeness to (1, 0) is [closeness].
List<double> at(double closeness) => [
  closeness,
  math.sqrt(1 - closeness * closeness),
];
