// Makes the request ID that travels with every retryable write (SDD 6.1, "Request IDs"): 32 hex characters from
// the device's own source of unpredictable numbers. The server treats a repeated ID as the same request.
import 'dart:math';

final Random _secure = Random.secure();

/// A fresh request ID.
///
/// It is built one byte at a time on purpose. In a browser, Dart's whole numbers are JavaScript numbers, and there
/// `1 << 32` works out to 0. Asking the random source for "a number below 1 << 32" therefore throws in every
/// browser while working on a phone and in every test, which is how the first server build could not post or send
/// (found in the browser run of 2026-11-30). A byte (a number below 256) is safe everywhere.
String newRequestId([Random? random]) {
  final Random source = random ?? _secure;
  final StringBuffer id = StringBuffer();
  for (int i = 0; i < 16; i += 1) {
    id.write(source.nextInt(256).toRadixString(16).padLeft(2, '0'));
  }
  return id.toString();
}
