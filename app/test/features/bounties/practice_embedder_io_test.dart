// The installed builds' way to the embedder (features/bounties/data/practice_embedder_io.dart), against a small pretend
// embedder on this computer: what it is sent, and that whatever goes wrong is "no vectors", within the time limit.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/features/bounties/data/practice_embedder.dart';

void main() {
  late HttpServer server;
  late TeiPracticeEmbedder embedder;
  late Future<void> Function(HttpRequest request) answer;

  setUp(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((HttpRequest request) => unawaited(answer(request)));
    embedder = TeiPracticeEmbedder('http://127.0.0.1:${server.port}');
  });
  tearDown(() => server.close(force: true));

  Future<void> say(HttpRequest request, Object? words, {int status = HttpStatus.ok}) async {
    request.response.statusCode = status;
    request.response.write(words);
    await request.response.close();
  }

  test('one POST to /embed with the texts, and the vectors that come back, in order', () async {
    String? asked;
    answer = (HttpRequest request) async {
      final String body = await utf8.decodeStream(request);
      asked = '${request.method} ${request.uri.path} ${request.headers.contentType?.mimeType} $body';
      await say(request, jsonEncode(<List<int>>[
        for (int i = 1; i <= 2; i++) List<int>.filled(embeddingDimensions, i),
      ]));
    };
    final List<List<double>>? got = await embedder.embed(<String>['Mini fridge', 'Shtender — oak']);
    expect(got!.map((List<double> v) => v.first), <double>[1, 2]);
    expect(asked, 'POST /embed application/json {"inputs":["Mini fridge","Shtender — oak"],"truncate":true}');
  });

  test('refused, not vectors, or nobody there: no vectors', () async {
    answer = (HttpRequest request) => say(request, '[]', status: HttpStatus.serviceUnavailable);
    expect(await embedder.embed(<String>['Mini fridge']), isNull);
    answer = (HttpRequest request) => say(request, 'hello');
    expect(await embedder.embed(<String>['Mini fridge']), isNull);
    await server.close(force: true);
    expect(await embedder.embed(<String>['Mini fridge']), isNull);
  });

  test('late: no vectors after two seconds', () async {
    answer = (HttpRequest request) => Completer<void>().future;
    final Stopwatch waited = Stopwatch()..start();
    expect(await embedder.embed(<String>['Mini fridge']), isNull);
    expect(waited.elapsedMilliseconds, inInclusiveRange(1900, 3500));
  });
}
