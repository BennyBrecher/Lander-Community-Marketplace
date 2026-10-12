// Keeps every colour in ONE file: `flutter test` FAILS if any file under lib/ other than the tokens file makes a
// colour of its own. It reads the source files as text; it does not run the app.
//
// Why: Benny must be able to change the look in one place and explain where the colours live. The answer is
// lib/core/theme/app_tokens.dart. A screen writes AppColors.brandBlue, never Color(0xFF002F87) and never
// Colors.blue (Flutter's stock palette, which is not Lander's). A see-through colour counts too: a screen writes
// AppBoard.flyerStamp, never AppColors.brandBlue.withValues(alpha: 0.12). An opacity worked out while the app runs
// (`withValues(alpha: strength)`) is fine: that is a calculation, not a colour typed by hand.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The one file allowed to write colours.
const String tokensFile = 'lib/core/theme/app_tokens.dart';

/// The ways a colour can be typed by hand. `[^)]*` lets a pattern look past other arguments, and past a line
/// break, inside the brackets.
final List<(String, RegExp)> banned = <(String, RegExp)>[
  ('Color(0x...) or Color(<number>)', RegExp(r'\bColor\s*\(\s*\d')),
  ('Color.fromARGB / fromRGBO', RegExp(r'\bColor\.from(ARGB|RGBO)\s*\(')),
  ('Color.from(...)', RegExp(r'\bColor\.from\s*\(')),
  ('Colors.<name>', RegExp(r'\bColors\.[a-zA-Z]')),
  ('CupertinoColors.<name>', RegExp(r'\bCupertinoColors\.[a-zA-Z]')),
  ('HSLColor / HSVColor', RegExp(r'\bHS[LV]Color\b')),
  ('.withValues(<channel>: <number>)', RegExp(r'\.withValues\s*\([^)]*:\s*[-+]?\.?\d')),
  ('.withOpacity(<number>) / .withAlpha(<number>)', RegExp(r'\.with(Opacity|Alpha)\s*\(\s*[-+]?\.?\d')),
];

/// The text of [line] with any `//` comment removed, so a colour named in a comment is not counted.
String withoutComment(String line) {
  final int at = line.indexOf('//');
  return at < 0 ? line : line.substring(0, at);
}

/// Every .dart file under [folder], except [tokensFile].
List<File> dartFiles(String folder) {
  final Directory dir = Directory(folder);
  if (!dir.existsSync()) return <File>[];
  return <File>[
    for (final File file in dir.listSync(recursive: true).whereType<File>())
      if (file.path.endsWith('.dart') && !file.path.replaceAll(r'\', '/').endsWith(tokensFile)) file,
  ];
}

/// Every hand-typed colour under [folder] (the tokens file aside), as "file:line  what  the line".
List<String> findLiteralColours(String folder) {
  final List<String> found = <String>[];
  for (final File file in dartFiles(folder)) {
    final List<String> lines = file.readAsLinesSync();
    // The whole file at once (comments removed), so a call split over two lines is still seen.
    final String code = lines.map(withoutComment).join('\n');
    for (final (String name, RegExp pattern) in banned) {
      for (final RegExpMatch m in pattern.allMatches(code)) {
        final int line = '\n'.allMatches(code.substring(0, m.start)).length;
        found.add('${file.path}:${line + 1}  $name  ${lines[line].trim()}');
      }
    }
  }
  return found;
}

void main() {
  test('the checker itself works: it finds typed colours, and ignores a comment and a worked-out opacity', () {
    final Directory temp = Directory.systemTemp.createTempSync('lcm_colour_check');
    addTearDown(() => temp.deleteSync(recursive: true));
    File('${temp.path}/bad.dart').writeAsStringSync(
      'final c = Color(0xFF002F87);\n'
      'final d = Colors.red;\n'
      'final e = AppColors.ink.withValues(alpha: 0.35);\n'
      'final f = AppColors.white.withValues(\n  alpha: .5,\n);\n'
      'final g = Color(4278190080);\n'
      'final h = HSLColor.fromAHSL(1, 220, 1, 0.3);\n'
      'final i = AppColors.ink.withOpacity(0.2);\n',
    );
    File('${temp.path}/good.dart').writeAsStringSync(
      '// Color(0xFF002F87) is Lander blue\n'
      'final c = AppColors.brandBlue;\n'
      'final d = AppColors.shadowBase.withValues(alpha: strength);\n',
    );
    final List<String> found = findLiteralColours(temp.path);
    expect(found.length, 7, reason: found.join('\n'));
    expect(found.every((String f) => f.contains('bad.dart')), isTrue);
    // The split call is reported on the line where it starts.
    expect(found.where((String f) => f.contains('bad.dart:4 ')), hasLength(1));
  });

  test('there are files to check, main.dart and app.dart among them (so the rule below cannot pass by reading nothing)',
      () {
    final List<String> paths = <String>[for (final File f in dartFiles('lib')) f.path.replaceAll(r'\', '/')];
    expect(paths.where((String p) => p.contains('lib/features/')), isNotEmpty);
    expect(paths, contains('lib/main.dart'));
    expect(paths, contains('lib/app.dart'));
    expect(paths, isNot(contains(tokensFile)));
  });

  test('outside the tokens file, no file under lib/ makes a colour of its own', () {
    final List<String> found = findLiteralColours('lib');
    expect(found, isEmpty, reason: 'Use or add a token in $tokensFile instead:\n${found.join('\n')}');
  });
}
