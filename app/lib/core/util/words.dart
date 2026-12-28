// The words every dashboard uses for counts and times: "12,345", "3 students", "2 Dec 2026, 2:05 PM", "3 minutes
// ago", "a, b and c". Plain functions with no screen in them, so a test checks each one.
//
// They began with the staff and developer dashboards (features/admin/data/admin_words.dart, which still hands them
// on) and moved here when a student's business dashboard needed the same words: core imports no feature, so any
// feature may read them.
//
// Why here and not a package: every dependency is pinned and chosen on purpose (app/README.md), and these few rules
// are short enough to read.

const List<String> _months = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// A whole number with commas every three digits: 12345 → "12,345".
String countWords(int n) {
  final String digits = n.abs().toString();
  final StringBuffer out = StringBuffer(n < 0 ? '-' : '');
  for (int i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
    out.write(digits[i]);
  }
  return out.toString();
}

/// "1 student", "3 students": [n] and the right form of the word.
String plural(int n, String one, [String? many]) => '${countWords(n)} ${n == 1 ? one : (many ?? '${one}s')}';

/// The exact moment, for where it matters: "2 Dec 2026, 2:05 PM".
String exactTime(DateTime at) {
  final int hour = at.hour % 12 == 0 ? 12 : at.hour % 12;
  final String minute = at.minute.toString().padLeft(2, '0');
  return '${dateWords(at)}, $hour:$minute ${at.hour < 12 ? 'AM' : 'PM'}';
}

/// The day alone: "2 Dec 2026".
String dateWords(DateTime at) => '${at.day} ${_months[at.month - 1]} ${at.year}';

/// A short day for a chart's ends: "19 Nov".
String shortDay(DateTime at) => '${at.day} ${_months[at.month - 1]}';

/// A month for a chart's bar: "Nov 2026".
String monthWords(DateTime at) => '${_months[at.month - 1]} ${at.year}';

/// How far [at] is from [now], either way: "just now", "3 minutes ago", "2 hours ago", "5 days ago", and for a moment
/// still to come "in a moment", "in 3 minutes", "in 88 days" (a certificate that runs out).
String whenWords(DateTime at, DateTime now) {
  final Duration gap = now.difference(at);
  final bool ahead = gap.isNegative;
  final Duration size = gap.abs();
  if (size.inSeconds < 45) return ahead ? 'in a moment' : 'just now';
  final String amount;
  if (size.inMinutes < 60) {
    amount = plural(size.inMinutes < 1 ? 1 : size.inMinutes, 'minute');
  } else if (size.inHours < 24) {
    amount = plural(size.inHours, 'hour');
  } else {
    amount = plural(size.inDays, 'day');
  }
  return ahead ? 'in $amount' : '$amount ago';
}

/// How long ago [at] was, seen from [now]: "just now", "3 minutes ago", "2 hours ago", "5 days ago". For something
/// that has happened: a moment ahead of [now] also reads "just now", because only a clock set back (Demo controls'
/// Time of day) puts it there, where "in 3 hours" would make no sense (2026-12-21). For a moment that may truly be
/// to come, [whenWords].
String agoWords(DateTime at, DateTime now) => now.isBefore(at) ? 'just now' : whenWords(at, now);

/// The same words with every space a non-breaking one, so a line never ends in the middle of them.
String unbroken(String words) => words.replaceAll(' ', '\u00A0');

/// [text] with its last space a non-breaking one, so the last two words share a line and the last word never stands
/// alone on one ("...about Dorm Room" / "Haircuts."). For a sentence built from a name; a fixed sentence writes the
/// non-breaking space itself.
String keepLastTwo(String text) {
  final int at = text.lastIndexOf(' ');
  return at < 0 ? text : text.replaceRange(at, at + 1, '\u00A0');
}

/// Both at once: "3 minutes ago (2 Dec 2026, 2:05 PM)". The exact time is [unbroken]: on a narrow row the whole
/// bracket moves to the next line, instead of the date being cut in two ("... (2 Dec" / "2026, 2:05 PM)").
String agoWithExact(DateTime at, DateTime now) => '${whenWords(at, now)} (${unbroken(exactTime(at))})';

/// A list as a sentence would write it: "a", "a and b", "a, b and c".
String listInWords(List<String> parts) {
  if (parts.isEmpty) return '';
  if (parts.length == 1) return parts.single;
  return '${parts.sublist(0, parts.length - 1).join(', ')} and ${parts.last}';
}

/// [email] with a place to break after each "@" and each ".", so a long address wraps only there and never inside a
/// word ("jordan.example@example.ed" / "u" was seen in the staff table, 2026-12-21). The marks are zero-width spaces:
/// nothing shows. For display only: never store or send the marked text.
String emailBreaks(String email) => email.replaceAllMapped(RegExp(r'[@.]'), (Match m) => '${m[0]}\u200B');

/// Whether [words] already end a sentence: with ".", "!" or "?" (a closing quote after it allowed).
bool endsSentence(String words) => RegExp('[.!?]["\u201D\']?\$').hasMatch(words.trimRight());

/// [words] ending in one full stop: none is added to words that already end a sentence.
String asSentence(String words) {
  final String said = words.trimRight();
  return endsSentence(said) ? said : '$said.';
}

/// What a screen reader says for a row made of [parts] ("Dana. About the desk lamp. 2 unread"): each part a sentence,
/// with no "." added after a part that already ends in ".", "!" or "?" (round 4 R14: "Is it still free?." was read).
/// Empty parts are left out; [closed] ends the last part with "." too, when it has no ending of its own.
String spokenJoin(Iterable<String> parts, {bool closed = false}) {
  final StringBuffer out = StringBuffer();
  String? last;
  for (final String raw in parts) {
    final String part = raw.trim();
    if (part.isEmpty) continue;
    if (last != null) out.write(endsSentence(last) ? ' ' : '. ');
    out.write(part);
    last = part;
  }
  if (closed && last != null && !endsSentence(last)) out.write('.');
  return out.toString();
}
