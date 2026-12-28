// The app's confirm sheet on a phone ends right under its last button (core/widgets/confirm_sheet.dart): one bottom
// margin, 24 points, from the button's bottom edge to the panel's, on phones from 375 to 440 wide, whatever the
// question's length. Before, the sheet was a fixed 360 points tall (the Account page's "Sign out of LCM?" 34 % of the
// screen), which left 90 to 130 points of empty panel under "Keep editing" on an iPhone 17 Pro Max.
//
// Measured for the five questions a student meets most: "Discard changes?", "Sign out of LCM?", "Delete this
// listing?", "Unlist <service>?" and "Take down <request>?"; as the solid stand-in a test draws by default AND as the
// glass sheet an iPhone draws (frosted here: the same sheet without the shader), whose panel is counted from the
// bottom of the screen. Also: nothing in the sheet scrolls or is cut, a larger text size keeps the same margin, and a
// failure's red sentence takes the grey sentence's place without moving a button or pushing one under the edge.
//
// The words are drawn in Roboto (support/real_font.dart), so the line counts are a reader's.
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/demo_network.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/glass/lcm_glass.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/widgets/confirm_sheet.dart';
import 'package:lcm/core/widgets/error_line.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/bounties/data/bounty_draft.dart';
import 'package:lcm/features/bounties/data/bounty.dart';
import 'package:lcm/features/bounties/data/bounty_writes.dart';

import '../support/dashboard_driver.dart' show openAddress;
import '../support/pump_app.dart';
import '../support/real_font.dart';

/// A phone: its size in points and the strips kept clear at its top and bottom.
typedef _Phone = ({Size size, double top, double bottom});

/// The iPhones from 375 to 440 wide: SE, 14, 15/16, 17, 14 Plus/15 Plus, 17 Pro Max.
const List<_Phone> _phones = <_Phone>[
  (size: Size(375, 667), top: 20, bottom: 0),
  (size: Size(390, 844), top: 47, bottom: 34),
  (size: Size(393, 852), top: 59, bottom: 34),
  (size: Size(402, 874), top: 62, bottom: 34),
  (size: Size(430, 932), top: 59, bottom: 34),
  (size: Size(440, 956), top: 62, bottom: 34),
];

/// The margin under a sheet's last button: the sheet's own bottom margin.
const double _margin = 24;

Finder _keyed(String key) => find.byKey(Key(key), skipOffstage: false);

Future<void> _usePhone(WidgetTester tester, _Phone phone, {double textScale = 1}) async {
  tester.view.physicalSize = phone.size * phonePixelRatio;
  tester.view.padding = FakeViewPadding(top: phone.top * phonePixelRatio, bottom: phone.bottom * phonePixelRatio);
  tester.view.viewPadding = tester.view.padding;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String key) async {
  await Scrollable.ensureVisible(tester.element(_keyed(key).last), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(_keyed(key).last);
  await tester.pumpAndSettle();
}

/// One of the five questions: who is signed in, how to open it, and its last button's key.
class _Question {
  const _Question(this.name, this.cancel, this.open, {this.who = demoStudentId});

  final String name;
  final String cancel;
  final String who;
  final Future<void> Function(WidgetTester tester) open;
}

final List<_Question> _questions = <_Question>[
  _Question('Discard changes?', 'discard-keep', (WidgetTester tester) async {
    await openAddress(tester, RoutePaths.postListing);
    await tester.enterText(find.descendant(of: _keyed('post-title'), matching: find.byType(EditableText)), 'Lamp');
    await tester.pumpAndSettle();
    await _tap(tester, 'post-cancel');
  }),
  _Question('Sign out of LCM?', 'sign-out-cancel', (WidgetTester tester) async {
    await openAddress(tester, RoutePaths.account);
    await _tap(tester, 'account-sign-out');
  }),
  _Question('Delete this listing?', 'delete-cancel', (WidgetTester tester) async {
    await openAddress(tester, RoutePaths.editListing('e8'));
    await _tap(tester, 'post-delete');
  }),
  _Question('Unlist a service?', 'service-delete-cancel', who: demoOwnerId, (WidgetTester tester) async {
    await openAddress(tester, RoutePaths.editService('p01'));
    await _tap(tester, 'service-delete');
  }),
  _Question('Take down a request?', 'bounty-take-down-cancel', (WidgetTester tester) async {
    final Outcome posted = containerOf(tester).read(bountyWritesProvider).post(
          const BountyDraft(
            title: 'A graphing calculator for the statistics final',
            kind: BountyKind.item, categoryId: 'other',
            details: 'For one week.',
            budget: '15',
          ),
        );
    await tester.pumpAndSettle();
    await openAddress(tester, RoutePaths.account);
    await _tap(tester, 'account-request-take-down-${(posted as Succeeded).id!}');
  }),
];

/// The bottom edge of the open sheet's panel. The solid sheet draws its panel in a rounded clip that can be found;
/// the glass sheet floats [lcmSheetFloat] above the bottom of the screen.
double _panelBottom(WidgetTester tester, _Phone phone, GlassMode mode, String insideKey) => mode == GlassMode.solid
    ? tester.getRect(find.ancestor(of: _keyed(insideKey), matching: find.byType(ClipRSuperellipse)).first).bottom
    : phone.size.height - lcmSheetFloat;

/// The open sheet's own scroll.
ScrollPosition _sheetScroll(WidgetTester tester, String insideKey) => tester
    .state<ScrollableState>(find.ancestor(of: _keyed(insideKey), matching: find.byType(Scrollable)).first)
    .position;

/// Every bit of text in the open sheet that ends cut.
List<String> _cut(WidgetTester tester, String insideKey) => <String>[
      for (final Element e in find
          .descendant(
            of: find.ancestor(of: _keyed(insideKey), matching: find.byType(SingleChildScrollView)).first,
            matching: find.byType(RichText),
          )
          .evaluate())
        if ((e.renderObject! as RenderParagraph).didExceedMaxLines) (e.widget as RichText).text.toPlainText(),
    ];

void main() {
  setUpAll(loadRealFontOnPhone);

  for (final GlassMode mode in <GlassMode>[GlassMode.solid, GlassMode.frosted]) {
    final String drawn = mode == GlassMode.solid ? 'solid' : 'glass';
    for (final _Question question in _questions) {
      testOnPhone('"${question.name}" ($drawn) ends $_margin points under its last button on every phone', (
        WidgetTester tester,
      ) async {
        for (final _Phone phone in _phones) {
          await pumpApp(tester, sessionId: question.who, mode: mode);
          await _usePhone(tester, phone);
          await question.open(tester);
          final String at = '${question.name} at ${phone.size.width.round()} wide';
          expect(_keyed(question.cancel), findsOneWidget, reason: at);
          final double gap = _panelBottom(tester, phone, mode, question.cancel) -
              tester.getRect(_keyed(question.cancel)).bottom;
          expect(gap, closeTo(_margin, 0.5), reason: '$at: the room under the last button');
          expect(_sheetScroll(tester, question.cancel).maxScrollExtent, 0, reason: '$at: nothing to scroll');
          expect(_cut(tester, question.cancel), isEmpty, reason: at);
          // Start again for the next phone.
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpAndSettle();
        }
      });
    }
  }

  testOnPhone('a larger text size keeps the same margin (the sheet is measured at the phone\'s text size)', (
    WidgetTester tester,
  ) async {
    for (final double scale in <double>[1.3, 1.6]) {
      for (final _Phone phone in <_Phone>[_phones.first, _phones.last]) {
        final _Question question = _questions[2];
        await pumpApp(tester, sessionId: question.who);
        await _usePhone(tester, phone, textScale: scale);
        await question.open(tester);
        final double gap = _panelBottom(tester, phone, GlassMode.solid, question.cancel) -
            tester.getRect(_keyed(question.cancel)).bottom;
        expect(gap, closeTo(_margin, 0.5), reason: 'text at $scale, ${phone.size.width.round()} wide');
        expect(_sheetScroll(tester, question.cancel).maxScrollExtent, 0);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      }
    }
  });

  testOnPhone('a failure says why in the grey sentence\'s place: no button moves, none goes under the edge', (
    WidgetTester tester,
  ) async {
    for (final _Phone phone in <_Phone>[_phones.first, _phones[2], _phones.last]) {
      await pumpApp(tester, signedIn: true);
      await _usePhone(tester, phone);
      await _questions[2].open(tester);
      final Rect confirmBefore = tester.getRect(_keyed('delete-confirm'));
      final Rect cancelBefore = tester.getRect(_keyed('delete-cancel'));
      final double panel = _panelBottom(tester, phone, GlassMode.solid, 'delete-cancel');
      expect(find.textContaining('It leaves Home and search at once.'), findsOneWidget);

      containerOf(tester).read(demoConnectionProvider.notifier).choose(DemoConnection.none);
      await tester.tap(_keyed('delete-confirm'));
      await tester.pumpAndSettle();
      final String at = 'at ${phone.size.width.round()} wide';
      expect(
        tester.widget<ErrorLine>(_keyed('confirm-problem')).message,
        "Not deleted: LCM can't reach its server from this network. Try again.",
      );
      expect(find.text('Try again'), findsOneWidget, reason: at);
      // The grey sentence gave its place to the red one: it is still laid out, to keep the place's height, but it is
      // neither drawn nor read out.
      expect(
        find.ancestor(
          of: find.textContaining('It leaves Home and search at once.'),
          matching: find.byWidgetPredicate((Widget w) => w is Visibility && !w.visible),
        ),
        findsOneWidget,
        reason: at,
      );
      expect(find.bySemanticsLabel(RegExp('It leaves Home and search')), findsNothing, reason: at);
      expect(tester.getRect(_keyed('delete-confirm')), confirmBefore, reason: 'the button stays put $at');
      expect(tester.getRect(_keyed('delete-cancel')), cancelBefore, reason: 'Keep it stays put $at');
      expect(panel - tester.getRect(_keyed('delete-cancel')).bottom, closeTo(_margin, 0.5), reason: at);
      expect(find.byType(ConfirmSheet), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    }
  });
}
