// The stand-in where there is neither a browser nor dart:io: no request is made.

Future<String?> postJson(Uri url, String body) async => null;
