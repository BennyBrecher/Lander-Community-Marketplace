// The embedder: turns texts into meaning vectors by asking LCM's own embedder container (Hugging Face's Text
// Embeddings Inference running MongoDB/mdbr-leaf-ir, deploy/embedder/README.md). No paid service, no outside API.
//
// One rule above all: the embedder never breaks a caller. Unset, stopped, slow or answering nonsense, it answers
// "no vectors" (null) and the caller carries on without meaning-based matching. A test replaces [Embedders.current]
// with a fake that returns fixed vectors.
import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../shared/lcm_env.dart';

/// The model's short name and the revision of its files. Stored with every vector, so vectors from a later
/// model are told apart and made again by the filler.
const embeddingModel = 'mdbr-leaf-ir@4262131b';

/// How many numbers one vector has (the side table's column is Vector(768)).
const embeddingDimensions = 768;

/// The most texts sent in one call (the container's default largest batch).
const embedBatchSize = 32;

abstract interface class Embedder {
  /// Whether an embedder is set up at all (LCM_EMBEDDER_URL is set).
  bool get configured;

  /// One vector per text, in order, or null when there are no vectors to be had. Never throws.
  Future<List<List<double>>?> embed(List<String> texts);

  /// Whether the embedder answers its health check now. Never throws.
  Future<bool> answers();
}

/// The embedder in use, built from the environment once; a test replaces it.
abstract final class Embedders {
  static Embedder current = TeiEmbedder.fromEnvironment();
}

/// No embedder: every call answers "no vectors".
class NoEmbedder implements Embedder {
  const NoEmbedder();

  @override
  bool get configured => false;

  @override
  Future<List<List<double>>?> embed(List<String> texts) async => null;

  @override
  Future<bool> answers() async => false;
}

/// Text Embeddings Inference over HTTP: POST /embed with {"inputs": [...], "truncate": true} answers a list of
/// vectors.
class TeiEmbedder implements Embedder {
  TeiEmbedder(this.url, {http.Client? client})
    : _client = client ?? http.Client();

  /// The embedder named by LCM_EMBEDDER_URL, or [NoEmbedder] when it is not set.
  static Embedder fromEnvironment([Map<String, String>? environment]) {
    final settings = EmbedderSettings.fromEnvironment(environment);
    return settings == null ? const NoEmbedder() : TeiEmbedder(settings.url);
  }

  final Uri url;
  final http.Client _client;

  /// The longest one text may take: the container answers in about 10 ms, so this only bounds a sick one.
  static const oneText = Duration(seconds: 2);

  /// Each further text in a batch adds this much to the limit.
  static const perExtraText = Duration(milliseconds: 100);

  @override
  bool get configured => true;

  @override
  Future<List<List<double>>?> embed(List<String> texts) async {
    if (texts.isEmpty) return const [];
    final vectors = <List<double>>[];
    for (var start = 0; start < texts.length; start += embedBatchSize) {
      final batch = texts.sublist(
        start,
        start + embedBatchSize > texts.length
            ? texts.length
            : start + embedBatchSize,
      );
      final got = await _embedBatch(batch);
      if (got == null) return null;
      vectors.addAll(got);
    }
    return vectors;
  }

  Future<List<List<double>>?> _embedBatch(List<String> batch) async {
    try {
      final response = await _client
          .post(
            url.replace(path: '/embed'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({'inputs': batch, 'truncate': true}),
          )
          .timeout(oneText + perExtraText * (batch.length - 1));
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(response.body);
      if (decoded is! List || decoded.length != batch.length) return null;
      final vectors = <List<double>>[];
      for (final row in decoded) {
        if (row is! List || row.length != embeddingDimensions) return null;
        vectors.add([for (final x in row) (x as num).toDouble()]);
      }
      return vectors;
    } catch (_) {
      // Refused, timed out, or not the answer expected: no vectors, and the caller goes on without them.
      return null;
    }
  }

  @override
  Future<bool> answers() async {
    try {
      final response = await _client
          .get(url.replace(path: '/health'))
          .timeout(oneText);
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}

/// [vector] as PostgreSQL's vector type writes it: [0.1,0.2,...]. Sent as text and cast with ::vector.
String vectorLiteral(List<double> vector) => '[${vector.join(',')}]';
