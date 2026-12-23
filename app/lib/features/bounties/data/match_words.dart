// The words of matching, for the PRACTICE copy: when something on LCM may answer a Looking For request, and when a
// request may be answered by a listing just posted, while the meaning engine (practice_meaning.dart) has no answer. A copy, rule for rule, of the STRICT WORD RULE the server falls
// back to when its meaning engine cannot be reached (lcm_server/lib/src/matching/match_words.dart): keep the two the
// same.
//
// THE RULE. A thing matches a request when its title holds MOST of the request TITLE's meaningful words: at least
// [defaultWordShare] of them, which is above one half, so one shared word is never enough for a title of two words or
// more ("bike lock" is not answered by a bike). Words of the request's details never make a match by themselves
// ("for the stats final" does not find the coffee stand called Finals Fuel). Two words are the same word when they
// are equal, when the shorter begins or ends the longer (book and textbook), or when a long word is one slip of the
// keyboard away (labtop and laptop).
//
// BESIDE THE POINT. A request shaped "X for Y" or "X to Y" (a case for my airpods) asks for X. A thing that holds a
// word of Y and no word of X (the AirPods) is about the other thing, and is left out.
//
// The rule lives here, in the Bounty Board's own folder, and nowhere else in the app: the two worlds' finders
// (listings/data/listing_suggestions.dart, businesses/data/service_suggestions.dart) are handed a function that
// scores a title and never see the rule (AGENTS.md rule 7).

/// Little words that say nothing about what is wanted: words of asking, selling and timing that the rule must not
/// count.
const Set<String> _stopWords = <String>{
  'the', 'and', 'for', 'with', 'any', 'anyone', 'someone', 'somebody', 'need', 'needs', 'looking', 'want', //
  'wanted', 'who', 'can', 'could', 'please', 'help', 'your', 'this', 'that', 'from', 'into', 'about', 'some', //
  'just', 'get', 'buy', 'used', 'new', 'good', 'one', 'two', 'have', 'has', 'are', 'will', 'would', 'like', //
  'before', 'after', 'week', 'mine', 'our', 'out', 'off', 'not', 'all', 'but', //
  'selling', 'sell', 'sale', 'buying', 'wtb', 'iso', 'something', 'anything', 'thing', 'things', 'cheap', //
  'cheapest', 'urgent', 'asap', 'next', 'last', 'today', 'tomorrow', 'tonight', 'soon', 'really', 'very', 'also', //
  'still', 'where', 'what', 'which', 'when', 'there', 'here', 'them', 'they', 'their', 'its', 'was', 'were', //
  'been', 'more', 'much', 'other', 'another', 'than', 'then', 'too', 'only', 'each', 'every', 'myself', 'lend', //
  'borrow', 'rent', 'person', 'possible', 'thanks', 'thank', 'hey', 'anybody',
};

/// [raw] made singular, the same way on both sides of a comparison: a plain plural (more than four letters, ending
/// in s but not ss, us or is) loses its s ("textbooks" finds "textbook"; "glass", "calculus" and "analysis" keep
/// theirs), -ies becomes -y, and -es goes after x, ch, sh, ss and z.
String _singular(String raw) {
  if (raw.length > 4 && raw.endsWith('ies')) return '${raw.substring(0, raw.length - 3)}y';
  if (raw.length > 4 &&
      (raw.endsWith('xes') ||
          raw.endsWith('ches') ||
          raw.endsWith('shes') ||
          raw.endsWith('sses') ||
          raw.endsWith('zes'))) {
    return raw.substring(0, raw.length - 2);
  }
  final bool plural =
      raw.length > 4 && raw.endsWith('s') && !raw.endsWith('ss') && !raw.endsWith('us') && !raw.endsWith('is');
  return plural ? raw.substring(0, raw.length - 1) : raw;
}

final RegExp _notLetterOrDigit = RegExp('[^a-z0-9]+');

/// The meaningful words of [text]: small letters, cut at every character that is not a-z or 0-9, words under three
/// letters and the little words dropped, plurals made singular, each word once, in order.
List<String> titleWords(String text) {
  final List<String> words = <String>[];
  for (final String raw in text.toLowerCase().split(_notLetterOrDigit)) {
    if (raw.length < 3 || _stopWords.contains(raw)) continue;
    final String word = _singular(raw);
    if (!words.contains(word)) words.add(word);
  }
  return words;
}

/// Whether [a] and [b] are one slip of the keyboard apart: one letter changed, added or dropped, or two neighbouring
/// letters swapped.
bool withinOneSlip(String a, String b) {
  if (a == b) return true;
  if ((a.length - b.length).abs() > 1) return false;
  if (a.length == b.length) {
    final List<int> differ = <int>[
      for (int i = 0; i < a.length; i++)
        if (a[i] != b[i]) i,
    ];
    if (differ.length == 1) return true;
    return differ.length == 2 &&
        differ[1] == differ[0] + 1 &&
        a[differ[0]] == b[differ[1]] &&
        a[differ[1]] == b[differ[0]];
  }
  final String short = a.length < b.length ? a : b;
  final String long = a.length < b.length ? b : a;
  for (int i = 0; i < long.length; i++) {
    if (long.substring(0, i) + long.substring(i + 1) == short) return true;
  }
  return false;
}

/// Whether two meaningful words are the same word: equal; or the shorter (four letters or more) begins or ends the
/// longer (book and textbook, iron and ironing); or, for words of six letters or more, one slip of the keyboard apart
/// (labtop and laptop).
bool sameWord(String a, String b) {
  if (a == b) return true;
  final String short = a.length <= b.length ? a : b;
  final String long = a.length <= b.length ? b : a;
  if (short.length >= 4 && (long.startsWith(short) || long.endsWith(short))) return true;
  return short.length >= 6 && withinOneSlip(a, b);
}

/// The share (0 to 1) of [requestWords] that appear among the words of [candidateTitle]. With [near], words that are
/// the same word ([sameWord]) count, not only equal ones.
double titleShare(List<String> requestWords, String candidateTitle, {bool near = false}) {
  if (requestWords.isEmpty) return 0;
  final List<String> have = titleWords(candidateTitle);
  final int found =
      requestWords.where((String w) => near ? have.any((String h) => sameWord(w, h)) : have.contains(w)).length;
  return found / requestWords.length;
}

/// The share of the request title's meaningful words a thing's title must hold. Above one half, so a two-word title
/// needs both words ("bike lock" is not answered by a bike).
const double defaultWordShare = 0.6;

/// The words that split "X for Y" and "X to Y".
const Set<String> _headEnds = <String>{'for', 'to'};

/// Words that make the part before "for" a sentence, not a thing: "my laptop is slow, can someone fix it".
const Set<String> _sentenceWords = <String>{
  'my', 'is', 'are', 'has', 'keeps', 'wont', 'cant', 'broke', 'i', 'im', 'its', 'we', 'our', 'me', 'how', //
};

/// A request title shaped "X for Y" or "X to Y": the meaningful words of X ([subject]) and of Y ([purpose]).
typedef RequestShape = ({List<String> subject, List<String> purpose});

/// The shape of [requestTitle], or null when it is not "X for Y" or "X to Y": no "for" or "to" after the first word,
/// an X that reads as a sentence, or an X or a Y with no meaningful word.
RequestShape? requestShape(String requestTitle) {
  final List<String> tokens =
      requestTitle.toLowerCase().split(_notLetterOrDigit).where((String t) => t.isNotEmpty).toList();
  int cut = -1;
  for (int i = 1; i < tokens.length; i++) {
    if (_headEnds.contains(tokens[i])) {
      cut = i;
      break;
    }
  }
  if (cut < 0) return null;
  final List<String> before = tokens.sublist(0, cut);
  if (before.any(_sentenceWords.contains)) return null;
  final List<String> subject = titleWords(before.join(' '));
  final List<String> purpose =
      titleWords(tokens.sublist(cut + 1).join(' ')).where((String w) => !subject.contains(w)).toList();
  if (subject.isEmpty || purpose.isEmpty) return null;
  return (subject: subject, purpose: purpose);
}

/// Whether a thing titled [candidateTitle] is beside the point of a request of [shape]: it holds a word of what the
/// thing is FOR and no word of the thing itself. For a service pass its name and its category's name.
bool besideThePoint(RequestShape? shape, String candidateTitle) {
  if (shape == null) return false;
  final List<String> have = titleWords(candidateTitle);
  if (shape.subject.any((String s) => have.any((String h) => sameWord(s, h)))) return false;
  return shape.purpose.any((String p) => have.any((String h) => sameWord(p, h)));
}

/// How well a thing titled [candidateTitle] answers a request titled [requestTitle], in hundredths: the share of the
/// request title's meaningful words its title holds (60 to 100), or 0 when that is under [share], when the request's
/// title has no meaningful word, or when the thing is beside the point. The one question both directions ask: "what
/// already on LCM may answer this request?" and "which requests may this new listing answer?".
int wordRuleScore(String requestTitle, String candidateTitle, {double share = defaultWordShare}) {
  final List<String> words = titleWords(requestTitle);
  if (words.isEmpty) return 0;
  final double found = titleShare(words, candidateTitle, near: true);
  if (found < share) return 0;
  if (besideThePoint(requestShape(requestTitle), candidateTitle)) return 0;
  return (found * 100).round();
}
