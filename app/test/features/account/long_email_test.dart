// A long school email on the Account page (export F, spec 4.11): when it does not fit on one line it breaks after the
// "@" and nowhere else. On a 375-wide iPhone it used to break inside a word ("...@student.touro.e" / "du"). Drawn in a
// real font, so "fits" means what a reader sees.
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/widgets/email_text.dart';
import 'package:lcm/features/auth/data/accounts_repository.dart';

import '../../support/accounts.dart';
import '../../support/dashboard_driver.dart' show openAddress, testOnDesktop, useWindow;
import '../../support/pump_app.dart';
import '../../support/real_font.dart';

const String _long = 'menachem-mendel.rosenfeldstein@student.touro.edu';
const String _short = 'yk@touro.edu';

/// The lines the address with [email] is drawn in, as the page breaks them.
List<String> _lines(WidgetTester tester, String email) {
  final Finder text = find.byWidgetPredicate((Widget w) => w is EmailText && w.email == email, skipOffstage: false);
  final RenderParagraph drawn = tester.renderObject<RenderParagraph>(
    find.descendant(of: text, matching: find.byType(RichText, skipOffstage: false), skipOffstage: false),
  );
  final String words = drawn.text.toPlainText();
  final List<String> lines = <String>[];
  int at = 0;
  while (at < words.length) {
    final double top = drawn.getOffsetForCaret(TextPosition(offset: at), Rect.zero).dy;
    int end = at + 1;
    while (end < words.length && drawn.getOffsetForCaret(TextPosition(offset: end), Rect.zero).dy == top) {
      end += 1;
    }
    lines.add(words.substring(at, end).trim());
    at = end;
  }
  return lines;
}

Future<void> _open(WidgetTester tester, String email, Size window) async {
  final StoredAccount student = testAccount(username: 'mendy_r', email: email);
  await pumpApp(tester, sessionId: student.account.id, stored: storedAccounts(<StoredAccount>[student]));
  await useWindow(tester, window);
  await openAddress(tester, RoutePaths.account);
  final Finder row = find.byKey(const Key('account-email'), skipOffstage: false);
  if (row.evaluate().isEmpty) {
    await tester.scrollUntilVisible(find.byKey(const Key('account-email')), 200,
        scrollable: find.byType(Scrollable).first);
  }
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadRealFontOnPhone);

  testOnPhone('FA 4.11: on a 375-wide phone a long email breaks after the "@" and nowhere else', (
    WidgetTester tester,
  ) async {
    await _open(tester, _long, const Size(375, 667));
    expect(_lines(tester, _long), <String>['menachem-mendel.rosenfeldstein@', 'student.touro.edu']);
    final Text drawn = tester.widget<Text>(
      find.descendant(
        of: find.byKey(const Key('account-email'), skipOffstage: false),
        matching: find.textContaining('rosenfeldstein', skipOffstage: false),
        skipOffstage: false,
      ),
    );
    expect(drawn.semanticsLabel, _long, reason: 'read out as it is, without the break');
    expect(tester.takeException(), isNull);
  });

  testOnPhone('FA 4.11: an email that fits stays on one line', (WidgetTester tester) async {
    await _open(tester, _short, const Size(375, 667));
    expect(_lines(tester, _short), <String>[_short]);
  });

  testOnDesktop('FA 4.11: in a laptop window it is on one line where the column has the room', (
    WidgetTester tester,
  ) async {
    await _open(tester, _long, const Size(1280, 800));
    expect(_lines(tester, _long).join(), _long);
    expect(_lines(tester, _long).length, lessThanOrEqualTo(2));
    expect(_lines(tester, _long).first, anyOf(_long, 'menachem-mendel.rosenfeldstein@'));
    expect(tester.takeException(), isNull);
  });
}
