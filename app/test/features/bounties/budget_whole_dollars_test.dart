// "The most you'd pay" takes whole dollars, and a dot is answered at once (export F, spec 4.9). It used to be dropped
// as it was typed, so 12.50 was posted as $1,250. On the phone and in a laptop window.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/widgets/error_line.dart';
import 'package:lcm/core/widgets/whole_dollars.dart';
import 'package:lcm/features/bounties/data/bounties_providers.dart';
import 'package:lcm/features/bounties/data/bounty_draft.dart';
import 'package:lcm/features/bounties/presentation/post_bounty_screen.dart';

import '../../support/dashboard_driver.dart' show laptopWindow, openAddress, testOnDesktop, useWindow;
import '../../support/pump_app.dart';
import '../../support/real_font.dart';

Finder _keyed(String key) => find.byKey(Key(key), skipOffstage: false);

Finder _box(String key) => find.descendant(
      of: _keyed(key),
      matching: find.byType(EditableText, skipOffstage: false),
      skipOffstage: false,
    );

String? _red(WidgetTester tester, String key) =>
    _keyed(key).evaluate().isEmpty ? null : tester.widget<ErrorLine>(_keyed(key)).message;

Future<void> _type(WidgetTester tester, String key, String words) async {
  await Scrollable.ensureVisible(tester.element(_keyed(key)), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.enterText(_box(key), words);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadRealFontOnPhone);

  test('FA 4.9: an amount with a dot is no amount, and has its own sentence', () {
    expect(const BountyDraft(budget: '12.50').budgetDollars, isNull);
    expect(const BountyDraft(budget: '12.50').problems()[BountyField.budget], wholeDollarsWords);
    expect(const BountyDraft(budget: '12').problems()[BountyField.budget], isNull);
    expect(const BountyDraft(budget: '0').problems()[BountyField.budget], isNull);
  });

  for (final bool laptop in <bool>[false, true]) {
    (laptop ? testOnDesktop : testOnPhone)(
        "FA 4.9: a dot in the most you'd pay is shown and said at once, and nothing is posted with it, "
        '${laptop ? 'in a laptop window' : 'on the phone'}', (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true);
      if (laptop) await useWindow(tester, laptopWindow);
      await openAddress(tester, RoutePaths.newBounty);
      final int before = containerOf(tester).read(openBountiesProvider).length;
      await _type(tester, 'bounty-budget', '12.50');
      expect(tester.widget<EditableText>(_box('bounty-budget')).controller.text, '12.50');
      expect(_red(tester, 'bounty-error-budget'), 'Whole dollars only, no cents.');
      // It answers what was just typed: no other field is red before the button is pressed.
      expect(_red(tester, 'bounty-error-title'), isNull);
      expect(_red(tester, 'bounty-error-kind'), isNull);

      // Everything else filled in: the button still posts nothing.
      await _type(tester, 'bounty-title', 'Shofar for Elul');
      await pickBountyCategory(tester, 'judaica');
      await _type(tester, 'bounty-details', "A ram's horn that is kosher.");
      await tester.tap(_keyed('bounty-submit'));
      await tester.pumpAndSettle();
      expect(find.byType(PostBountyScreen), findsOneWidget);
      expect(containerOf(tester).read(openBountiesProvider), hasLength(before));
      expect(_red(tester, 'bounty-error-budget'), 'Whole dollars only, no cents.');

      // Digits alone: the sentence goes, and it is posted at $12.
      await _type(tester, 'bounty-budget', '12');
      expect(_red(tester, 'bounty-error-budget'), isNull);
      await tester.tap(_keyed('bounty-submit'));
      await tester.pumpAndSettle();
      expect(containerOf(tester).read(openBountiesProvider).first.budget, 12);
      expect(tester.takeException(), isNull);
    });
  }
}
