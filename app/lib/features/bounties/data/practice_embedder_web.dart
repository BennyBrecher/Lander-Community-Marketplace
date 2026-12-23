// The browser half of practice_embedder.dart: one request to the embedder.
import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// Sends [body], which is JSON, to [url]: the words of the answer, or null when it was refused.
Future<String?> postJson(Uri url, String body) async {
  final web.Headers headers = web.Headers()..append('Content-Type', 'application/json');
  final web.Response answer = await web.window
      .fetch('$url'.toJS, web.RequestInit(method: 'POST', headers: headers, body: body.toJS))
      .toDart;
  return answer.ok ? (await answer.text().toDart).toDart : null;
}
