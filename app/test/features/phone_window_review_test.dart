// The fixes from a review of the practice copy in a phone-size browser window (393 x 852, 375 x 667, 440 x 956),
// each measured here in a real font (support/real_font.dart) at the sizes the reviewer used.
import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/demo/demo_network.dart';
import 'package:lcm/core/widgets/error_line.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/bounties/presentation/bounty_board_screen.dart';
import 'package:lcm/features/businesses/data/business.dart';
import 'package:lcm/features/businesses/data/businesses_providers.dart';
import 'package:lcm/features/businesses/data/service_ratings_providers.dart';
import 'package:lcm/features/listings/data/category_catalog.dart';
import 'package:lcm/features/listings/data/category_providers.dart';
import 'package:lcm/features/listings/presentation/listing_card.dart';
import 'package:lcm/features/notifications/data/app_notification.dart';
import 'package:lcm/features/notifications/data/notifications_repository.dart';
import 'package:lcm/features/settings/data/notification_settings.dart';
import 'package:lcm/core/glass/glass_surface.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/inset_chip.dart';
import 'package:lcm/core/widgets/message_sheet.dart';
import 'package:lcm/features/bounties/data/bounty.dart';
import 'package:lcm/features/bounties/data/bounty_suggestions.dart';
import 'package:lcm/features/bounties/presentation/suggestions_sheet.dart';
import 'package:lcm/features/listings/data/home_feed.dart';
import 'package:lcm/features/messages/data/messages_repository.dart' show messageSendLatency;
import 'package:lcm/features/listings/data/listing_draft.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';

import '../support/dashboard_driver.dart' show openAddress;
import '../support/pump_app.dart';
import '../support/real_font.dart';

/// The phone-size windows the reviewer used: their size in points and the strips kept clear at top and bottom.
typedef _Window = ({Size size, double top, double bottom});

const _Window _w375 = (size: Size(375, 667), top: 20, bottom: 0);
const _Window _w393 = (size: Size(393, 852), top: 59, bottom: 34);
const _Window _w440 = (size: Size(440, 956), top: 62, bottom: 34);

Finder _keyed(String key) => find.byKey(Key(key), skipOffstage: false);

Future<void> _useWindow(WidgetTester tester, _Window window) async {
  tester.view.physicalSize = window.size * phonePixelRatio;
  tester.view.padding = FakeViewPadding(top: window.top * phonePixelRatio, bottom: window.bottom * phonePixelRatio);
  tester.view.viewPadding = tester.view.padding;
  await tester.pumpAndSettle();
}

/// Starts again for the next window.
Future<void> _reset(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpAndSettle();
}

/// Every bit of text under [of] that ends cut.
List<String> _cut(WidgetTester tester, Finder of) => <String>[
      for (final Element e in find.descendant(of: of, matching: find.byType(RichText)).evaluate())
        if ((e.renderObject! as RenderParagraph).didExceedMaxLines) (e.widget as RichText).text.toPlainText(),
    ];

/// The bottom edge of the open (solid) sheet's panel, found from something inside it.
double _panelBottom(WidgetTester tester, String insideKey) =>
    tester.getRect(find.ancestor(of: _keyed(insideKey), matching: find.byType(ClipRSuperellipse)).first).bottom;

Rect _panel(WidgetTester tester, String insideKey) =>
    tester.getRect(find.ancestor(of: _keyed(insideKey), matching: find.byType(ClipRSuperellipse)).first);

/// The room a sheet leaves under its last button: its own bottom margin.
const double _margin = 24;

/// [n] made-up suggestions, items and services in turn, with titles of one and two lines.
List<KindedSuggestion> _suggestions(int n) => <KindedSuggestion>[
      for (int i = 0; i < n; i++)
        (
          kind: i.isEven ? BountyKind.item : BountyKind.service,
          match: (
            id: 'x$i',
            title: i == 1 ? 'TI-84 Plus CE graphing calculator with its cable and a cover' : 'Desk lamp $i',
            detail: '\$${10 + i} · Like new',
            route: RoutePaths.listing('e$i'),
            score: 90 - i,
            ownerId: 's7',
            ownerName: 'Eitan Roth',
          ),
        ),
    ];

void main() {
  setUpAll(loadRealFontOnPhone);

  group('1. Home row 1 and its "See all" read one rule', () {
    testOnPhone('post a listing, open it, delete it: "See all" shows what Home shows, never "0 listings"', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, signedIn: true);
      await _useWindow(tester, _w393);
      final ListingWrites writes = containerOf(tester).read(listingWritesProvider);
      final Outcome posted = await writes.post(
        const ListingDraft(title: 'Desk lamp with a long arm', categorySlug: 'electronics', priceText: '12'),
      );
      await tester.pumpAndSettle();
      final String id = (posted as Succeeded).id!;
      await openAddress(tester, RoutePaths.listing(id));
      expect(containerOf(tester).read(viewingHistoryProvider), <String>[id]);
      expect(await writes.remove(id), isA<Succeeded>());
      await tester.pumpAndSettle();

      final int onHome = containerOf(tester)
          .read(homeRowsProvider)
          .firstWhere((HomeRow r) => r.kind == HomeRowKind.history)
          .listings
          .length;
      expect(onHome, greaterThan(0));
      await openAddress(tester, RoutePaths.listingRow('history'));
      final String count = tester.widget<Text>(_keyed('row-count')).data!;
      expect(count, isNot('0 listings'));
      expect(int.parse(count.split(' ').first), greaterThanOrEqualTo(onHome));
    });
  });

  group('2. "Is it already on LCM?" ends one margin under "Keep editing"', () {
    for (final _Window window in <_Window>[_w375, _w393, _w440]) {
      testOnPhone('at ${window.size.width.round()} x ${window.size.height.round()}, with 1 to 5 suggestions', (
        WidgetTester tester,
      ) async {
        for (int n = 1; n <= 5; n++) {
          await pumpApp(tester, signedIn: true);
          await _useWindow(tester, window);
          final BuildContext context = tester.element(find.byType(Navigator).first);
          unawaited(showSuggestionsSheet(context, suggestions: _suggestions(n)));
          await tester.pumpAndSettle();
          final String at = '$n at ${window.size.width.round()} wide';
          final double gap = _panelBottom(tester, 'bounty-keep-editing') -
              tester.getRect(_keyed('bounty-keep-editing')).bottom;
          expect(gap, closeTo(_margin, 1), reason: at);
          expect(_cut(tester, find.byType(SuggestionsSheet)).where((String t) => !t.startsWith('TI-84')), isEmpty,
              reason: at);
          // The last row's message button is all there, above the buttons, once scrolled to.
          await Scrollable.ensureVisible(tester.element(_keyed('message-suggestion-${n.isOdd ? 'item' : 'service'}'
              '-x${n - 1}')));
          await tester.pumpAndSettle();
          expect(
            tester.getRect(_keyed('message-suggestion-${n.isOdd ? 'item' : 'service'}-x${n - 1}')).bottom,
            lessThanOrEqualTo(tester.getRect(_keyed('bounty-post-anyway')).top),
            reason: at,
          );
          await _reset(tester);
        }
      });
    }
  });

  group('3. "Message sent" is as tall as the tick, its two lines and its buttons', () {
    for (final _Window window in <_Window>[_w375, _w393, _w440]) {
      testOnPhone('at ${window.size.width.round()} x ${window.size.height.round()}', (WidgetTester tester) async {
        await pumpApp(tester, signedIn: true);
        await _useWindow(tester, window);
        await openAddress(tester, RoutePaths.listing('e1'));
        await tester.tap(_keyed('detail-message'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(const Key('message-box')), 'Is it still there?');
        await tester.pumpAndSettle();
        await tester.tap(_keyed('message-send'));
        await tester.pump(messageSendLatency);
        await tester.pumpAndSettle();
        expect(find.text('Message sent'), findsOneWidget);
        final Rect panel = _panel(tester, 'sheet-done');
        final double below = panel.bottom - tester.getRect(_keyed('sheet-done')).bottom;
        final double above = tester.getRect(find.byIcon(AppIcons.done)).top - panel.top;
        final String at = '${window.size.width.round()} wide: panel ${panel.height}, $above above, $below below';
        expect(below, closeTo(_margin, 1), reason: at);
        expect(above, closeTo(AppSpace.s32 + AppSpace.s8, 1), reason: at);
        // Done closes it; the page is still there.
        await tester.tap(_keyed('sheet-done'));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('sheet-confirmation')), findsNothing);
        expect(find.byType(MessageSheet), findsNothing);
      });
    }
  });

  group('4. the "Demo connection" sheet ends one margin under its last choice', () {
    for (final _Window window in <_Window>[_w375, _w393, _w440]) {
      testOnPhone('at ${window.size.width.round()} x ${window.size.height.round()}', (WidgetTester tester) async {
        await pumpApp(tester, signedIn: true);
        await _useWindow(tester, window);
        await openAddress(tester, RoutePaths.settings);
        await tester.scrollUntilVisible(find.byKey(const Key('settings-demo-connection')), 200,
            scrollable: find.byType(Scrollable).first);
        await Scrollable.ensureVisible(tester.element(_keyed('settings-demo-connection')), alignment: 0.5);
        await tester.pumpAndSettle();
        await tester.tap(_keyed('settings-demo-connection'));
        await tester.pumpAndSettle();
        final double gap = _panelBottom(tester, 'connection-filtered') -
            tester.getRect(_keyed('connection-filtered')).bottom;
        expect(gap, closeTo(_margin, 1), reason: 'at ${window.size.width.round()} wide');
        expect(_cut(tester, find.ancestor(of: _keyed('connection-none'), matching: find.byType(SingleChildScrollView))),
            isEmpty);
      });
    }
  });

  group('5. the edit form\'s preview keeps the category and the title whole', () {
    Future<void> openPreview(WidgetTester tester, _Window window) async {
      await pumpApp(tester, signedIn: true);
      await _useWindow(tester, window);
      await openAddress(tester, RoutePaths.editListing('e8'));
      await Scrollable.ensureVisible(tester.element(_keyed('post-category-sports-hobbies-personal-care').last),
          alignment: 0.5);
      await tester.pumpAndSettle();
      await tester.tap(_keyed('post-category-sports-hobbies-personal-care').last);
      await tester.pumpAndSettle();
      await Scrollable.ensureVisible(tester.element(_keyed('post-preview')));
      await tester.pumpAndSettle();
    }

    List<RenderParagraph> paragraphs(WidgetTester tester, String key) => <RenderParagraph>[
          for (final Element e in find
              .descendant(of: _keyed(key), matching: find.byType(RichText, skipOffstage: false), matchRoot: true)
              .evaluate())
            e.renderObject! as RenderParagraph,
        ];

    for (final _Window window in <_Window>[_w375, _w393]) {
      testOnPhone('at ${window.size.width.round()} wide: "SPORTS, HOBBIES & PERSONAL CARE" and "Logitech MX Master 2S '
          'mouse" whole; the photo button under the line', (WidgetTester tester) async {
        await openPreview(tester, window);
        final String at = 'at ${window.size.width.round()} wide';
        final List<RenderParagraph> kicker = paragraphs(tester, 'post-preview-kicker');
        final String category = kicker.first.text.toPlainText();
        expect(category.replaceAll('\n', ' '), startsWith('SPORTS, HOBBIES & PERSONAL CARE'), reason: at);
        expect(kicker.any((RenderParagraph p) => p.didExceedMaxLines || p.text.toPlainText().contains('…')), isFalse,
            reason: at);
        final RenderParagraph title = paragraphs(tester, 'post-preview')
            .firstWhere((RenderParagraph p) => p.text.toPlainText().startsWith('Logitech'));
        expect(title.text.toPlainText(), 'Logitech MX Master 2S mouse', reason: at);
        expect(title.didExceedMaxLines, isFalse, reason: at);
        expect(tester.getRect(_keyed('post-photo-add')).top, greaterThanOrEqualTo(tester.getRect(_keyed('post-preview'))
            .bottom), reason: at);
        expect(tester.getSize(_keyed('post-preview-kicker')).width, greaterThan(160), reason: at);
      });
    }

    testOnPhone('at 440 wide nothing changes: the photo button beside the line, the words 133 points wide', (
      WidgetTester tester,
    ) async {
      await openPreview(tester, _w440);
      final Rect preview = tester.getRect(_keyed('post-preview'));
      expect(tester.getRect(_keyed('post-photo-add')).left, greaterThanOrEqualTo(preview.right));
      expect(preview.width, closeTo(269.3, 0.5));
    });
  });

  group('6. the tabs\' titles show whole in the top bar at 375 wide', () {
    testOnPhone('"Bounty Board" (and every other tab\'s title) has room for its words in Roboto', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, signedIn: true);
      await _useWindow(tester, _w375);
      for (final (String tabName, String title) in <(String, String)>[
        ('Services', 'Service Hub'),
        ('Looking For', 'Bounty Board'),
        ('Chats', 'Chat Archives'),
        ('Bookmarks', 'Bookmarks'),
      ]) {
        await tester.tap(tab(tabName));
        await tester.pumpAndSettle();
        // The bar's title asks for no font of its own, so a test draws it in the stand-in font: the words' width is
        // measured in Roboto, as a browser draws them, and set against the room inside the pill.
        final TextPainter painter = TextPainter(
          text: TextSpan(text: title, style: AppType.headline.copyWith(fontFamily: 'CupertinoSystemText')),
          textDirection: TextDirection.ltr,
        )..layout();
        final LcmGlassSurface pill = tester.widget(find.byKey(const Key('title-pill')));
        final double inside = tester.getSize(find.byKey(const Key('title-pill'))).width -
            (pill.padding! as EdgeInsets).horizontal;
        expect(inside, greaterThanOrEqualTo(painter.width), reason: '"$title" at 375 wide');
        painter.dispose();
      }
    });
  });

  group('7. "Post a request" from the meals line starts a meal request', () {
    testOnPhone('in the practice copy: an item, with a meal in the grey examples; the plain form is unchanged', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, signedIn: true);
      await _useWindow(tester, _w393);
      await openAddress(tester, RoutePaths.newMealRequest);
      // Since 2026-12-20 it starts with Meal chosen, on "Ask for a meal": no price, no request fields.
      expect(tester.widget<InsetChip>(_keyed('bounty-kind-meal')).selected, isTrue);
      expect(tester.widget<InsetChip>(_keyed('bounty-kind-item')).selected, isFalse);
      expect(_keyed('meal-mode-ask'), findsOneWidget);
      expect(_keyed('bounty-budget'), findsNothing);
      // Untouched, leaving asks nothing.
      await tester.tap(_keyed('bounty-cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsNothing);

      await openAddress(tester, RoutePaths.newBounty);
      expect(tester.widget<InsetChip>(_keyed('bounty-kind-item')).selected, isFalse);
      expect(find.text('Mini fridge for my dorm room'), findsOneWidget);
      expect(find.text('A lunch or a dinner today'), findsNothing);
    });
  });

  group('8. a listing posted without a pickup spot names none', () {
    testOnPhone('the form shows no spot chosen; the listing\'s page has no "Pickup spot" line', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, signedIn: true);
      await _useWindow(tester, _w393);
      await openAddress(tester, RoutePaths.postListing);
      for (final Element e in find.byWidgetPredicate((Widget w) => w is InsetChip &&
          w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('post-pickup-'),
          skipOffstage: false).evaluate()) {
        expect((e.widget as InsetChip).selected, isFalse, reason: '${e.widget.key} is not chosen');
      }
      final Outcome posted = await containerOf(tester).read(listingWritesProvider).post(
            const ListingDraft(title: 'Desk lamp with a long arm', categorySlug: 'electronics', priceText: '12'),
          );
      await tester.pumpAndSettle();
      final String id = (posted as Succeeded).id!;
      expect(containerOf(tester).read(listingByIdProvider(id))!.pickupSpot, '');
      await openAddress(tester, RoutePaths.listing(id));
      expect(_keyed('detail-pickup'), findsNothing);
      expect(find.text('Lander lobby'), findsNothing);
    });
  });

  group('9. "Mark all as read" moves no row', () {
    testOnPhone('at 393 the first notification stays where it was', (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true);
      await _useWindow(tester, _w393);
      final AppNotification note = containerOf(tester).read(notificationsStoreProvider.notifier).raise(
            recipientId: demoStudentId,
            kind: NotificationKind.bookmarks,
            title: 'Zalman Pearlstein bookmarked your listing',
            body: 'Logitech MX Master 2S mouse',
            route: RoutePaths.listing('e8'),
            banner: false,
          );
      await openAddress(tester, RoutePaths.notifications);
      final Rect before = tester.getRect(_keyed('notification-${note.id}'));
      await tester.tap(_keyed('notifications-read-all'));
      await tester.pumpAndSettle();
      expect(_keyed('notifications-read-all'), findsNothing);
      expect(tester.getRect(_keyed('notification-${note.id}')).top, before.top);
    });
  });

  // Round 9 F2 (2026-12-22): "This trade was canceled.. 2 minutes ago", in the laptop's list.
  group('a notice is spoken with one full stop where its words end one', () {
    for (final bool laptop in <bool>[false, true]) {
      testWidgets(laptop ? 'in the laptop\'s list' : 'in the phone\'s list', (WidgetTester tester) async {
        await pumpApp(tester, signedIn: true);
        if (laptop) {
          tester.view.physicalSize = const Size(1280, 800) * tester.view.devicePixelRatio;
          await tester.pumpAndSettle();
        }
        AppNotification raise(String body) => containerOf(tester).read(notificationsStoreProvider.notifier).raise(
              recipientId: demoStudentId,
              kind: NotificationKind.bookmarks,
              title: 'Eitan canceled the lunch trade',
              body: body,
              route: RoutePaths.home,
              banner: false,
            );
        final AppNotification closed = raise('This trade was canceled.');
        final AppNotification open = raise('Logitech MX Master 2S mouse');
        await openAddress(tester, RoutePaths.notifications);
        String said(AppNotification note) => tester.getSemantics(_keyed('notification-${note.id}')).label;
        expect(said(closed), 'New. Eitan canceled the lunch trade. This trade was canceled. just now.');
        expect(said(open), 'New. Eitan canceled the lunch trade. Logitech MX Master 2S mouse. just now.');
      }, variant: TargetPlatformVariant.only(laptop ? TargetPlatform.macOS : TargetPlatform.iOS));
    }
  });

  group('12. a phone banner\'s title takes a second line instead of being cut', () {
    for (final String title in <String>[
      'Zalman Pearlstein bookmarked your listing',
      'Meir Danziger claimed your Looking For request',
    ]) {
      testOnPhone('"$title" at 393', (WidgetTester tester) async {
        await pumpApp(tester, signedIn: true);
        await _useWindow(tester, _w393);
        containerOf(tester).read(notificationsStoreProvider.notifier).raise(
              recipientId: demoStudentId,
              kind: NotificationKind.bookmarks,
              title: title,
              body: 'Logitech MX Master 2S mouse',
              route: RoutePaths.listing('e8'),
            );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        final RenderParagraph drawn = tester.renderObject(
          find.descendant(of: _keyed('notification-banner-title'), matching: find.byType(RichText), matchRoot: true),
        );
        expect(drawn.text.toPlainText(), title);
        expect(drawn.didExceedMaxLines, isFalse);
        await tester.pump(const Duration(seconds: 6));
        await tester.pumpAndSettle();
      });
    }
  });

  group('14. Bookmarks\' Items grid leaves the search grid\'s room between its lines', () {
    for (final _Window window in <_Window>[_w375, _w393, _w440]) {
      testOnPhone('at ${window.size.width.round()} wide', (WidgetTester tester) async {
        await pumpApp(
          tester,
          signedIn: true,
          stored: <String, Object>{
            savedListingIdsKeyFor(demoStudentId): <String>['e2', 'e3', 'e4', 'e6'],
          },
        );
        await _useWindow(tester, window);
        await tester.tap(tab('Bookmarks'));
        await tester.pumpAndSettle();
        final List<Rect> cards = <Rect>[
          for (final String id in <String>['e2', 'e3', 'e4', 'e6'])
            if (_keyed('card-saved-$id').evaluate().isNotEmpty) tester.getRect(_keyed('card-saved-$id')),
        ]..sort((Rect a, Rect b) => a.top.compareTo(b.top));
        expect(cards, hasLength(4));
        // The left card of each line: the first line's and the second's.
        final Rect first = cards.first;
        final Rect next = cards.firstWhere((Rect r) => r.top > first.bottom);
        expect(next.top - first.bottom, closeTo(AppCards.gridStagger + AppSpace.s4, 0.5),
            reason: 'at ${window.size.width.round()} wide');
      });
    }
  });

  group('15. a grid card\'s small line ends at a word', () {
    for (final _Window window in <_Window>[_w393, _w440]) {
      testOnPhone('every card of "See all" at ${window.size.width.round()} wide', (WidgetTester tester) async {
        await pumpApp(tester, signedIn: true);
        await _useWindow(tester, window);
        await openAddress(tester, RoutePaths.listingRow('history'));
        final CategoryCatalog catalog = containerOf(tester).read(categoryCatalogProvider);
        final Finder scroll = find.byType(Scrollable).last;
        int checked = 0;
        int ended = 0;
        for (int step = 0; step < 40; step++) {
          for (final Element e in find.byType(ListingCard).evaluate()) {
            final ListingCard card = e.widget as ListingCard;
            final List<String> choices = kickerChoices(card.listing, catalog, showCategory: true);
            final List<String> shown = <String>[
              for (final Element t in find.descendant(of: find.byWidget(card), matching: find.byType(Text)).evaluate())
                if ((t.widget as Text).data case final String d when choices.contains(d) || d.endsWith('…') &&
                    choices.last.startsWith(d.substring(0, d.length - 1)))
                  d,
            ];
            expect(shown, hasLength(1), reason: '${card.listing.title}: $choices');
            final String line = shown.single;
            if (line.endsWith('…')) {
              ended++;
              final String kept = line.substring(0, line.length - 1);
              expect(choices.last.substring(kept.length), matches(RegExp('^[ ,]')),
                  reason: '"$line" ends after a whole word of "${choices.last}"');
            }
            checked++;
          }
          if (find.text('Free: General Chemistry textbook, older edition').evaluate().isNotEmpty && step > 4) break;
          await tester.drag(scroll, const Offset(0, -400));
          await tester.pumpAndSettle();
        }
        expect(checked, greaterThan(10));
        // At 393 a long category ("TEXTBOOKS & COURSE MATERIALS") does not fit whole: some cards end it early.
        if (window == _w393) expect(ended, greaterThan(0));
      });
    }
  });

  group('16. a note on the Bounty Board always shows the age whole', () {
    testOnPhone('at 375 wide every note\'s "· 16h ago" is whole; a long name gives way', (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true);
      await _useWindow(tester, _w375);
      await tester.tap(tab('Looking For'));
      await tester.pumpAndSettle();
      expect(find.byType(BountyBoardScreen), findsOneWidget);
      final Finder rows = find.byWidgetPredicate(
        (Widget w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('bounty-note-who-'),
      );
      expect(rows, findsWidgets);
      for (final Element row in rows.evaluate()) {
        final List<RenderParagraph> parts = <RenderParagraph>[
          for (final Element t in find.descendant(of: find.byWidget(row.widget), matching: find.byType(RichText))
              .evaluate())
            t.renderObject! as RenderParagraph,
        ];
        final RenderParagraph age = parts.last;
        // A meal note's name and age are one line that may wrap to a second (2026-12-20: a 20-letter username and
        // "just now" did not fit one line at 375): whole when nothing is cut.
        if (parts.length == 1) {
          // ("ago" is held to its number by a no-break space, 2026-12-21.)
          expect(age.text.toPlainText().replaceAll('\u00A0', ' '), matches(RegExp(r' · (.+ ago|just now)$')));
          expect(age.didExceedMaxLines, isFalse, reason: '"${age.text.toPlainText()}" is whole');
          continue;
        }
        expect(age.text.toPlainText(), matches(RegExp(r'^ · .+ ago$|^ · just now$|^ · ')));
        expect(age.didExceedMaxLines, isFalse);
        expect(age.size.width, closeTo(age.getMaxIntrinsicWidth(double.infinity), 0.5),
            reason: '"${age.text.toPlainText()}" is whole');
      }
    });
  });

  group('20. the sentences', () {
    testOnPhone('a failed delete says only that it was not deleted, and to try again', (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true);
      await _useWindow(tester, _w393);
      await openAddress(tester, RoutePaths.editListing('e8'));
      await tester.scrollUntilVisible(find.byKey(const Key('post-delete')), 200,
          scrollable: find.byType(Scrollable).first);
      await tester.tap(_keyed('post-delete'));
      await tester.pumpAndSettle();
      containerOf(tester).read(demoConnectionProvider.notifier).choose(DemoConnection.none);
      await tester.tap(_keyed('delete-confirm'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<ErrorLine>(_keyed('confirm-problem')).message,
        "Not deleted: LCM can't reach its server from this network. Try again.",
      );
    });

    testOnPhone('the seller is told "You did not add a description."; anyone else, that the seller did not', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, signedIn: true);
      await _useWindow(tester, _w393);
      final Outcome posted = await containerOf(tester).read(listingWritesProvider).post(
            const ListingDraft(title: 'Desk lamp with a long arm', categorySlug: 'electronics', priceText: '12'),
          );
      await tester.pumpAndSettle();
      await openAddress(tester, RoutePaths.listing((posted as Succeeded).id!));
      await tester.scrollUntilVisible(find.text('You did not add a description.'), 200,
          scrollable: find.byType(Scrollable).first);
      expect(find.text('The seller did not add a description.'), findsNothing);
    });

    testOnPhone('Settings no longer speaks of a salted hash, AWS Cognito or "no server yet"', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, signedIn: true);
      await _useWindow(tester, _w393);
      await openAddress(tester, RoutePaths.settings);
      final Finder scroll = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(find.byKey(const Key('settings-demo-server')), 200, scrollable: scroll);
      expect(find.textContaining('salted hash', findRichText: true), findsNothing);
      expect(find.textContaining('Cognito', findRichText: true), findsNothing);
      expect(
        find.textContaining('This practice copy has no server. Accounts stay on this phone', findRichText: true),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(find.byKey(const Key('settings-demo-connection')), -200, scrollable: scroll);
      await Scrollable.ensureVisible(tester.element(_keyed('settings-demo-connection')), alignment: 0.5);
      await tester.pumpAndSettle();
      await tester.tap(_keyed('settings-demo-connection'));
      await tester.pumpAndSettle();
      expect(find.textContaining('no server yet', findRichText: true), findsNothing);
      expect(find.textContaining('This practice copy has no server, so this stands in for the network.'),
          findsOneWidget);
    });
  });

  group('21. Bookmarks\' Services tab shows the Service Hub\'s rating line', () {
    testOnPhone('a bookmarked service that students rated shows its rating as the Hub\'s card does', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, signedIn: true);
      await _useWindow(tester, _w393);
      final List<Business> all = containerOf(tester).read(browsableBusinessesProvider);
      final Business rated =
          all.firstWhere((Business b) => containerOf(tester).read(shownServiceRatingProvider(b.id)) != null);
      final ShownServiceRating rating = containerOf(tester).read(shownServiceRatingProvider(rated.id))!;
      containerOf(tester).read(bookmarkedBusinessIdsProvider.notifier).toggle(rated.id);
      await tester.pumpAndSettle();
      await tester.tap(tab('Bookmarks'));
      await tester.pumpAndSettle();
      await tester.tap(_keyed('bookmarks-tab-services'));
      await tester.pumpAndSettle();
      expect(_keyed('bookmarked-service-rating-${rated.id}'), findsOneWidget);
      expect(
        find.descendant(of: _keyed('bookmarked-service-rating-${rated.id}'), matching: find.text(rating.cardWords)),
        findsOneWidget,
      );
      expect(_cut(tester, _keyed('bookmarked-service-${rated.id}')), isEmpty);
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
    });
  });
}
