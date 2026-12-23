// The words of matching: what counts as a meaningful word of a title, when two words are the same word, the
// strict word rule the "Already on LCM?" check falls back to when the embedder cannot be reached, and the
// "beside the point" rule both engines use.
//
// Beside the point: a request shaped "X for Y" or "X to Y" (a case for my airpods, a tutor for my statistics
// class) asks for X. A listing that holds a word of Y and no word of X (the AirPods, the statistics textbook) is
// about the other thing, however close its meaning scores. On the tuning half of the measurement the rule held
// back 50 wrong things and 1 right one among the five closest of every request (counted offline over the same
// vectors); through the server (test/integration/matching_bench_test.dart) it took the check's false alarms from
// 20 of 73 to 17 and lost no answer.

/// Little words that say nothing about what is wanted: the practice copy's list (bounty_suggestions.dart) and
/// the words of asking, selling and timing that the strict rule must not count.
const Set<String> _stopWords = {
  'the', 'and', 'for', 'with', 'any', 'anyone', 'someone', 'somebody', //
  'need', 'needs', 'looking', 'want', 'wanted', 'who', 'can', 'could', //
  'please', 'help', 'your', 'this', 'that', 'from', 'into', 'about', 'some', //
  'just', 'get', 'buy', 'used', 'new', 'good', 'one', 'two', 'have', 'has', //
  'are', 'will', 'would', 'like', 'before', 'after', 'week', 'mine', 'our', //
  'out', 'off', 'not', 'all', 'but', //
  'selling', 'sell', 'sale', 'buying', 'wtb', 'iso', 'something', 'anything', //
  'thing', 'things', 'cheap', 'cheapest', 'urgent', 'asap', 'next', 'last', //
  'today', 'tomorrow', 'tonight', 'soon', 'really', 'very', 'also', 'still', //
  'where', 'what', 'which', 'when', 'there', 'here', 'them', 'they', 'their', //
  'its', 'was', 'were', 'been', 'more', 'much', 'other', 'another', 'than', //
  'then', 'too', 'only', 'each', 'every', 'myself', 'lend', 'borrow', 'rent', //
  'person', 'possible', 'thanks', 'thank', 'hey', 'anybody',
};

/// [raw] made singular, the same way on both sides of a comparison: the practice copy's plain plural (more than
/// four letters, ending in s but not ss, us or is), plus -ies to -y and -es after x, ch, sh, ss and z.
String _singular(String raw) {
  if (raw.length > 4 && raw.endsWith('ies')) {
    return '${raw.substring(0, raw.length - 3)}y';
  }
  if (raw.length > 4 &&
      (raw.endsWith('xes') ||
          raw.endsWith('ches') ||
          raw.endsWith('shes') ||
          raw.endsWith('sses') ||
          raw.endsWith('zes'))) {
    return raw.substring(0, raw.length - 2);
  }
  final plural =
      raw.length > 4 &&
      raw.endsWith('s') &&
      !raw.endsWith('ss') &&
      !raw.endsWith('us') &&
      !raw.endsWith('is');
  return plural ? raw.substring(0, raw.length - 1) : raw;
}

final RegExp _notLetterOrDigit = RegExp('[^a-z0-9]+');

/// The meaningful words of [text]: small letters, cut at every character that is not a-z or 0-9, words under
/// three letters and the little words dropped, plurals made singular, each word once, in order.
List<String> titleWords(String text) {
  final words = <String>[];
  for (final raw in text.toLowerCase().split(_notLetterOrDigit)) {
    if (raw.length < 3 || _stopWords.contains(raw)) continue;
    final word = _singular(raw);
    if (!words.contains(word)) words.add(word);
  }
  return words;
}

/// Whether [a] and [b] are one slip of the keyboard apart: one letter changed, added or dropped, or two
/// neighbouring letters swapped.
bool withinOneSlip(String a, String b) {
  if (a == b) return true;
  if ((a.length - b.length).abs() > 1) return false;
  if (a.length == b.length) {
    final differ = [
      for (var i = 0; i < a.length; i++)
        if (a[i] != b[i]) i,
    ];
    if (differ.length == 1) return true;
    return differ.length == 2 &&
        differ[1] == differ[0] + 1 &&
        a[differ[0]] == b[differ[1]] &&
        a[differ[1]] == b[differ[0]];
  }
  final short = a.length < b.length ? a : b;
  final long = a.length < b.length ? b : a;
  for (var i = 0; i < long.length; i++) {
    if (long.substring(0, i) + long.substring(i + 1) == short) return true;
  }
  return false;
}

/// Whether two meaningful words are the same word: equal; or the shorter (four letters or more) begins or ends
/// the longer (book and textbook, iron and ironing); or, for words of six letters or more, one slip of the
/// keyboard apart (labtop and laptop).
bool sameWord(String a, String b) {
  if (a == b) return true;
  final short = a.length <= b.length ? a : b;
  final long = a.length <= b.length ? b : a;
  if (short.length >= 4 && (long.startsWith(short) || long.endsWith(short))) {
    return true;
  }
  return short.length >= 6 && withinOneSlip(a, b);
}

/// The share (0 to 1) of [requestWords] that appear among the words of [candidateTitle]. With [near], words
/// that are the same word ([sameWord]) count, not only equal ones.
double titleShare(
  List<String> requestWords,
  String candidateTitle, {
  bool near = false,
}) {
  if (requestWords.isEmpty) return 0;
  final have = titleWords(candidateTitle);
  final found = requestWords
      .where(
        (w) => near ? have.any((h) => sameWord(w, h)) : have.contains(w),
      )
      .length;
  return found / requestWords.length;
}

/// The share of the request title's meaningful words a candidate's title must hold under the word fallback.
/// Above one half, so a two-word title needs both words ("bike lock" is not answered by a bike).
const defaultWordShare = 0.6;

/// Whether [candidateTitle] passes the strict word rule for a request titled [requestTitle] at [share].
bool passesWordRule(
  String requestTitle,
  String candidateTitle, {
  double share = defaultWordShare,
  bool near = true,
}) {
  final words = titleWords(requestTitle);
  return words.isNotEmpty &&
      titleShare(words, candidateTitle, near: near) >= share;
}

/// The words that split "X for Y" and "X to Y".
const Set<String> _headEnds = {'for', 'to'};

/// Words that make the part before "for" a sentence, not a thing: "my laptop is slow, can someone fix it".
const Set<String> _sentenceWords = {
  'my', 'is', 'are', 'has', 'keeps', 'wont', 'cant', 'broke', 'i', 'im', //
  'its', 'we', 'our', 'me', 'how',
};

/// A request title shaped "X for Y" or "X to Y": the meaningful words of X ([subject]) and of Y ([purpose]).
typedef RequestShape = ({List<String> subject, List<String> purpose});

/// The shape of [requestTitle], or null when it is not "X for Y" or "X to Y": no "for" or "to" after the first
/// word, an X that reads as a sentence, or an X or a Y with no meaningful word.
RequestShape? requestShape(String requestTitle) {
  final tokens = requestTitle
      .toLowerCase()
      .split(_notLetterOrDigit)
      .where((t) => t.isNotEmpty)
      .toList();
  var cut = -1;
  for (var i = 1; i < tokens.length; i++) {
    if (_headEnds.contains(tokens[i])) {
      cut = i;
      break;
    }
  }
  if (cut < 0) return null;
  final before = tokens.sublist(0, cut);
  if (before.any(_sentenceWords.contains)) return null;
  final subject = titleWords(before.join(' '));
  final purpose = titleWords(
    tokens.sublist(cut + 1).join(' '),
  ).where((w) => !subject.contains(w)).toList();
  if (subject.isEmpty || purpose.isEmpty) return null;
  return (subject: subject, purpose: purpose);
}

/// Whether a candidate titled [candidateTitle] is beside the point of a request of [shape]: it holds a word of
/// what the thing is FOR and no word of the thing itself. For a service pass its name and its category's name.
bool besideThePoint(RequestShape? shape, String candidateTitle) {
  if (shape == null) return false;
  final have = titleWords(candidateTitle);
  if (shape.subject.any((s) => have.any((h) => sameWord(s, h)))) return false;
  return shape.purpose.any((p) => have.any((h) => sameWord(p, h)));
}
