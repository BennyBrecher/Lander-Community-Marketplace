// The embedder, as the PRACTICE copy reaches it: turns texts into meaning vectors by asking the same program with the
// same model the server asks (Hugging Face's Text Embeddings Inference running MongoDB/mdbr-leaf-ir), running on the
// presenter's own computer. A copy of the server's lcm_server/lib/src/matching/embedder.dart.
//
// ITS ADDRESS is given when the app is BUILT, never written here: --dart-define=LCM_PRACTICE_EMBEDDER_URL=<address>
// (the port is project-config.json's `embedder_local`). Built without it (every test, and any practice build made
// without the value) there is no embedder: nothing is asked and the strict word rule answers (match_words.dart).
//
// One rule above all, the server's: the embedder never breaks a caller. Unset, stopped, slow or answering nonsense, it
// answers "no vectors" (null) and the caller goes on without meaning.
//
// The request itself is practice_embedder_web.dart's in a browser and practice_embedder_io.dart's in an installed app. In
// the iPhone simulator the address is the same as in a browser on this Mac (http://127.0.0.1:<port>); the Android emulator
// reaches the Mac as http://10.0.2.2:<port>.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import 'practice_embedder_stub.dart'
    if (dart.library.js_interop) 'practice_embedder_web.dart'
    if (dart.library.io) 'practice_embedder_io.dart' as platform;

/// Where the embedder answers, or empty.
const String practiceEmbedderUrl = String.fromEnvironment('LCM_PRACTICE_EMBEDDER_URL');

/// How many numbers one vector has.
const int embeddingDimensions = 768;

/// The most texts sent in one call (the embedder's largest batch).
const int embedBatchSize = 32;

abstract interface class PracticeEmbedder {
  /// Whether there is an embedder to ask at all.
  bool get configured;

  /// One vector per text, in order, or null when there are none to be had. Never throws.
  Future<List<List<double>>?> embed(List<String> texts);
}

/// No embedder: every call answers "no vectors", and nothing is asked.
class NoPracticeEmbedder implements PracticeEmbedder {
  const NoPracticeEmbedder();

  @override
  bool get configured => false;

  @override
  Future<List<List<double>>?> embed(List<String> texts) async => null;
}

/// Text Embeddings Inference over HTTP: POST /embed with {"inputs": [...], "truncate": true} answers a list of vectors.
class TeiPracticeEmbedder implements PracticeEmbedder {
  const TeiPracticeEmbedder(this.url);

  final String url;

  /// The longest one text may take, and how much each further one in a batch adds (the server's numbers).
  static const Duration oneText = Duration(seconds: 2);
  static const Duration perExtraText = Duration(milliseconds: 100);

  @override
  bool get configured => true;

  @override
  Future<List<List<double>>?> embed(List<String> texts) async {
    final List<List<double>> vectors = <List<double>>[];
    for (int start = 0; start < texts.length; start += embedBatchSize) {
      final int end = start + embedBatchSize;
      final List<List<double>>? got = await _batch(texts.sublist(start, end > texts.length ? texts.length : end));
      if (got == null) return null;
      vectors.addAll(got);
    }
    return vectors;
  }

  Future<List<List<double>>?> _batch(List<String> batch) async {
    try {
      final String? answer = await platform
          .postJson(
            Uri.parse(url).replace(path: '/embed'),
            jsonEncode(<String, Object>{'inputs': batch, 'truncate': true}),
          )
          .timeout(oneText + perExtraText * (batch.length - 1));
      return answer == null ? null : vectorsFrom(answer, batch.length);
    } on Object {
      // Refused, too late, or not the answer expected: no vectors.
      return null;
    }
  }
}

/// The [count] vectors in the embedder's [answer], or null when it is not that.
List<List<double>>? vectorsFrom(String answer, int count) {
  final Object? decoded = jsonDecode(answer);
  if (decoded is! List<Object?> || decoded.length != count) return null;
  final List<List<double>> vectors = <List<double>>[];
  for (final Object? row in decoded) {
    if (row is! List<Object?> || row.length != embeddingDimensions) return null;
    vectors.add(<double>[for (final Object? x in row) (x! as num).toDouble()]);
  }
  return vectors;
}

/// The embedder in use. A test hands in a fake.
final Provider<PracticeEmbedder> practiceEmbedderProvider = Provider<PracticeEmbedder>(
  (Ref ref) => usesServer || practiceEmbedderUrl.isEmpty
      ? const NoPracticeEmbedder()
      : const TeiPracticeEmbedder(practiceEmbedderUrl),
);
