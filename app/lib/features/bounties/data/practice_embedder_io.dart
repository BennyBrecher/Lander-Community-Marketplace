// The installed builds' half of practice_embedder.dart (a phone app, a desktop app): one request to the embedder.
import 'dart:convert';
import 'dart:io';

/// Sends [body], which is JSON, to [url]: the words of the answer, or null when it was refused.
Future<String?> postJson(Uri url, String body) async {
  final HttpClient client = HttpClient();
  try {
    final HttpClientRequest request = await client.postUrl(url);
    request.headers.contentType = ContentType.json;
    request.write(body);
    final HttpClientResponse answer = await request.close();
    final String words = await utf8.decodeStream(answer);
    return answer.statusCode == HttpStatus.ok ? words : null;
  } finally {
    client.close();
  }
}
