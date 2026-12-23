// The exact text the embedder is given for a listing, a service and a Looking For request.
//
// THE MEASURED NUMBERS DEPEND ON THESE. The bars the matching uses (the rules matching.answer_score,
// matching.seller_score and matching.alert_score) were chosen by test/integration/matching_bench_test.dart from
// vectors of exactly these texts. Change a word here and the old vectors no longer compare fairly with new ones:
// measure again before changing a bar. A changed text has a new fingerprint, so the filler makes its vector
// again by itself.
//
// A request has TWO texts, its title alone and its title with its details, and its vector is the average
// direction of the two (yardstick.dart, averageDirection). The details help ("intro stats, any edition") and
// hurt ("can pick up anytime, cash or zelle" reads like every listing's small print); with the title counted
// twice over, chatty details move the result about half as far. Measured on the tuning half: the average found
// more true answers than either text alone at every false-alarm rate.

/// The model's own instruction for a search request (MongoDB/mdbr-leaf-ir). Listings and services are sent as
/// they are, with no instruction.
const requestPrefix =
    'Represent this sentence for searching relevant passages: ';

/// A listing: its title and description, exactly as bench.py sends one.
String listingText(String title, String description) => '$title. $description';

/// A service: its name, its category's name and its description.
String serviceText(String name, String categoryName, String description) =>
    '$name. $categoryName. $description';

/// A Looking For request with its details: the instruction, then the title, then the details when there are
/// any.
String requestText(String title, String details) {
  final t = title.trim();
  final d = details.trim();
  return d.isEmpty ? '$requestPrefix$t' : '$requestPrefix$t. $d';
}

/// The texts of a Looking For request (a draft or a posted one), whose vectors are averaged into its one vector:
/// the title alone, and the title with the details. One text when there are no details.
List<String> requestTexts(String title, String details) {
  final alone = requestText(title, '');
  final whole = requestText(title, details);
  return alone == whole ? [alone] : [alone, whole];
}

/// What separates the texts of one thing inside its fingerprint; no text holds it.
const _textSeparator = '\u0001';

/// The fingerprint of the texts one vector is made from ([textFingerprint] of them joined).
String textsFingerprint(List<String> texts) =>
    textFingerprint(texts.join(_textSeparator));

/// A short fingerprint of [text] (64-bit FNV-1a over its UTF-16 code units, as 16 hex digits). It only tells
/// whether a text changed since it was embedded; it guards nothing, so a fast hash is enough.
String textFingerprint(String text) {
  var hash = 0xcbf29ce484222325;
  const prime = 0x100000001b3;
  for (final unit in text.codeUnits) {
    hash ^= unit;
    hash *= prime; // wraps at 64 bits
  }
  String half(int bits) =>
      (bits & 0xFFFFFFFF).toRadixString(16).padLeft(8, '0');
  return '${half(hash >>> 32)}${half(hash)}';
}
