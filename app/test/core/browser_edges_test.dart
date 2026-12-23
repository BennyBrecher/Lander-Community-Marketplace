// The colours the app gives the browser's strips above and below the page (core/widgets/browser_edges.dart), read where
// they leave the app. What the page then does with them (web/index.html) runs only in a browser.
//
// Every page here is reached by TAPS: a page opened by its address starts afresh, and a fault that showed only when the
// tab's words changed was missed that way (2026-12-23).
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/browser_window.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/browser_edges.dart';
import 'package:lcm/core/widgets/confirm_sheet.dart';
import 'package:lcm/features/auth/data/session.dart';

import '../support/pump_app.dart';

const EdgeColours light = EdgeColours(AppColors.canvas, AppColors.canvas);
const EdgeColours board = EdgeColours(AppBoard.wallTop, AppBoard.wallBottom);
final EdgeColours gate = EdgeColours(AppGate.background.colors.first, AppGate.background.colors.last);

void main() {
  late List<EdgeColours> sent;
  setUp(() => sent = <EdgeColours>[]);

  List<Override> followed() => <Override>[
    followsPageEdgesProvider.overrideWithValue(true),
    browserEdgesSinkProvider.overrideWithValue(sent.add),
  ];

  Future<void> tap(WidgetTester tester, Finder what) async {
    await tester.tap(what);
    await tester.pumpAndSettle();
  }

  testOnPhone('from Home, every light page keeps the strips light, there and back', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true, overrides: followed());
    expect(sent, <EdgeColours>[light], reason: 'Home');
    for (final String name in <String>['Chats', 'Bookmarks']) {
      await tap(tester, tab(name));
      expect(sent, <EdgeColours>[light], reason: name);
      await tap(tester, tab('Home'));
      expect(sent, <EdgeColours>[light], reason: 'Home after $name');
    }
    for (final String door in <String>['shell-settings', 'shell-account', 'shell-notifications']) {
      await tap(tester, find.byKey(Key(door)));
      expect(find.byKey(Key(door)), findsNothing, reason: '$door opened a page');
      expect(sent, <EdgeColours>[light], reason: door);
      await tap(tester, find.bySemanticsLabel('Back'));
      expect(find.byKey(Key(door)), findsOneWidget, reason: 'back from $door');
      expect(sent, <EdgeColours>[light], reason: 'Home after $door');
    }
  });

  testOnPhone('the board gives its own two colours, and gets them back from a light page', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true, overrides: followed());
    await tap(tester, tab('Looking For'));
    expect(sent.last, board);
    await tap(tester, find.byKey(const Key('shell-settings')));
    expect(sent.last, light, reason: 'Settings');
    await tap(tester, find.bySemanticsLabel('Back'));
    expect(sent.last, board, reason: 'back from Settings');
    // A form lays its own frame, and says nothing: it is light all the same.
    await tap(tester, find.text("Post what you're looking for"));
    expect(find.text('Bounty Board'), findsNothing);
    expect(sent.last, light, reason: 'the form');
    await tap(tester, find.bySemanticsLabel('Cancel'));
    expect(titlePill('Bounty Board'), findsOneWidget);
    expect(sent.last, board, reason: 'back from the form');
    await tap(tester, tab('Services'));
    expect(sent.last, board, reason: 'Services');
    await tap(tester, tab('Home'));
    expect(sent.last, light, reason: 'Home');
  });

  testOnPhone('a sheet or a dialog over the board leaves the strips alone', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true, overrides: followed());
    await tap(tester, tab('Looking For'));
    final int before = sent.length;
    for (final bool dialog in <bool>[false, true]) {
      showConfirmSheet(
        tester.element(titlePill('Bounty Board')),
        title: 'Sure?',
        message: 'A question over the page.',
        confirmLabel: 'Yes',
        cancelLabel: 'No',
        notDone: 'Not done',
        onConfirm: () => const Succeeded(),
        asDialog: dialog,
      ).ignore();
      await tester.pumpAndSettle();
      expect(find.text('Sure?'), findsOneWidget);
      await tap(tester, find.text('No'));
      expect(find.text('Sure?'), findsNothing);
    }
    expect(sent.length, before);
    expect(sent.last, board);
  });

  testOnPhone('the sign-in page is a deeper blue at its top than at its foot', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true, overrides: followed());
    containerOf(tester).read(sessionProvider.notifier).signOut();
    await tester.pumpAndSettle();
    expect(sent.last, gate);
    expect(gate.top, isNot(gate.bottom));
    expect('$gate', '#011F55 #002F87', reason: 'as the page\'s head has it');
    final int before = sent.length;
    await tap(tester, find.text('Create an account'));
    expect(sent.length, before, reason: 'the sign-up steps have the same ground');
  });

  testOnPhone('a new name in the browser\'s tab changes nothing', (WidgetTester tester) async {
    final ValueNotifier<String> name = ValueNotifier<String>('One');
    addTearDown(name.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: followed(),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: BrowserEdgesWatcher(
            child: ValueListenableBuilder<String>(
              valueListenable: name,
              builder: (BuildContext context, String title, Widget? _) =>
                  Title(title: title, color: AppColors.brandBlue, child: Text(title)),
            ),
          ),
        ),
      ),
    );
    expect(sent, <EdgeColours>[light]);
    name.value = 'Two';
    await tester.pump();
    expect(find.text('Two'), findsOneWidget);
    expect(sent, <EdgeColours>[light]);
  });

  testOnPhone('where nobody follows the strips there is no watcher, and the clock is as it was', (
    WidgetTester tester,
  ) async {
    await pumpApp(
      tester,
      signedIn: true,
      overrides: <Override>[
        onWebsiteProvider.overrideWithValue(true),
        browserEdgesSinkProvider.overrideWithValue(sent.add),
      ],
    );
    await tap(tester, tab('Looking For'));
    expect(find.byType(AnnotatedRegion<EdgeColours>), findsNothing);
    expect(sent, isEmpty);
    expect(SystemChrome.latestStyle?.statusBarColor, isNull);
    expect(SystemChrome.latestStyle?.statusBarBrightness, Brightness.dark, reason: 'light digits on the board');
  });
}
