// Paging cursors: the marker a page hands back so the next call knows where to continue (SDD 6.1, Paging).
import 'dart:convert';

import 'rule_failure.dart';

/// The most rows one page ever holds.
const int maxPageSize = 50;

/// Keeps a requested page size between 1 and [maxPageSize].
int clampPageSize(int requested) => requested.clamp(1, maxPageSize);

/// Packs the values that say where a page ended into one opaque string. The app never reads it; it only sends
/// it back.
String encodeCursor(List<Object> parts) =>
    base64Url.encode(utf8.encode(parts.join('|')));

/// Unpacks a cursor made by [encodeCursor]. A cursor that is not ours is the caller's mistake: invalid_input.
List<String> decodeCursor(String cursor, {required int parts}) {
  try {
    final values = utf8.decode(base64Url.decode(cursor)).split('|');
    if (values.length != parts) throw const FormatException();
    return values;
  } on FormatException {
    throw RuleFailure.invalid('cursor', 'That page marker is not valid.');
  }
}

/// Reads one whole number out of a decoded cursor.
int cursorInt(String value) {
  final number = int.tryParse(value);
  if (number == null) {
    throw RuleFailure.invalid('cursor', 'That page marker is not valid.');
  }
  return number;
}
