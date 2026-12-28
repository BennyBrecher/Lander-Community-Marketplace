// The developer dashboard's Matching card (features/admin/presentation/dashboard_matching.dart): whether an embedder
// is set up and answering, its model, how many listings, services and Looking For posts have a vector that is up to
// date, out of date or missing, and "Embed what is missing", which says it is running and then what it did.
//
// Four parts:
//   - the practice copy's stand-in (data/demo_admin_api.dart): its counts, what a run does to them, the log line, a
//     server with no embedder, an embedder that does not answer, and who may ask;
//   - the words (data/admin_words.dart) and the translation of the server's two answers (serverpod_admin_api.dart);
//   - the card on a phone, 375 to 440 wide, in the Health section under Health;
//   - the panel in a laptop's window, 1024 to 1440 wide, among the Health page's panels.
// The words are drawn in Roboto (support/real_font.dart), so "cut" and "fits" mean what a reader would see.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/demo_network.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_desktop_parts.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_parts.dart';
import 'package:lcm/core/widgets/error_line.dart';
import 'package:lcm/features/admin/data/admin_models.dart';
import 'package:lcm/features/admin/data/admin_providers.dart';
import 'package:lcm/features/admin/data/admin_words.dart';
import 'package:lcm/features/admin/data/demo_admin_api.dart';
import 'package:lcm/features/admin/data/serverpod_admin_api.dart';
import 'package:lcm/features/admin/presentation/dashboard_desktop.dart';
import 'package:lcm/features/admin/presentation/dashboard_matching.dart';
import 'package:lcm/features/admin/presentation/dashboard_screen.dart';
import 'package:lcm/features/auth/data/account.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm_client/lcm_client.dart' as api;

import '../../support/dashboard_driver.dart';
import '../../support/developer_entry.dart';
import '../../support/pump_app.dart';
import '../../support/real_font.dart';

Finder _keyed(String key) => find.byKey(Key(key), skipOffstage: false);

/// Every bit of text under [where] that ends cut ("…" or lines left out).
List<String> _cutIn(Finder where) => <String>[
      for (final Element e in find.descendant(of: where, matching: find.byType(RichText)).evaluate())
        if ((e.renderObject! as RenderParagraph).didExceedMaxLines) (e.widget as RichText).text.toPlainText(),
    ];

/// The words of the cell at [column] (0 is the row's name, 1 to 3 its numbers) of the counts row with [key].
String _cell(WidgetTester tester, String key, int column) => tester
    .widgetList<Text>(find.descendant(of: _keyed(key), matching: find.byType(Text)))
    .elementAt(column)
    .data!;

/// The stand-in, holding a run of "Embed what is missing" back until the test lets it go.
class _HeldRun extends DemoAdminApi {
  _HeldRun({required super.clock, required super.caller}) {
    matchingFillTakes = Duration.zero;
  }

  Completer<void> mayFinish = Completer<void>();
  int runs = 0;

  @override
  Future<AdminAnswer<MatchingFill>> runMatchingFill() async {
    runs += 1;
    await mayFinish.future;
    return super.runMatchingFill();
  }
}

/// The stand-in, holding Health's answer back, so the page can be seen before it arrives.
class _HeldHealth extends DemoAdminApi {
  _HeldHealth({required super.clock, required super.caller});

  final Completer<void> mayAnswer = Completer<void>();

  @override
  Future<AdminAnswer<SystemHealth>> health() async {
    await mayAnswer.future;
    return super.health();
  }
}

const DemoCaller _developer = DemoCaller(role: AccountRole.developer);

Future<void> _usePhone(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size * phonePixelRatio;
  await tester.pumpAndSettle();
}

/// Brings the card into view on the phone's page.
Future<void> _showCard(WidgetTester tester, [String key = 'dash-matching-fill']) async {
  await Scrollable.ensureVisible(tester.element(_keyed(key)), alignment: 0.5);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadRealFontOnPhone);
  setUp(() => dashNow = DateTime(2026, 12, 2, 12));

  group('the practice copy\'s stand-in', () {
    DemoAdminApi developer() => DemoAdminApi.as(_developer, clock: () => dashNow)..matchingFillTakes = Duration.zero;

    test('an embedder that answers, its model, and counts with a little left for the button to do', () async {
      final DemoAdminApi stand = developer();
      final MatchingStatus status = (await stand.matchingStatus()).valueOrNull!;
      expect(status.configured, isTrue);
      expect(status.answering, isTrue);
      expect(status.model, demoEmbeddingModel);
      expect(<MatchingKind>[for (final MatchingCount k in status.kinds) k.kind], MatchingKind.values);
      final Map<MatchingKind, MatchingCount> by = <MatchingKind, MatchingCount>{
        for (final MatchingCount k in status.kinds) k.kind: k,
      };
      // Two listings and one Looking For post have no vector yet; one service's is out of date.
      expect((by[MatchingKind.listings]!.outOfDate, by[MatchingKind.listings]!.missing), (0, 2));
      expect((by[MatchingKind.services]!.outOfDate, by[MatchingKind.services]!.missing), (1, 0));
      expect((by[MatchingKind.requests]!.outOfDate, by[MatchingKind.requests]!.missing), (0, 1));
      expect(status.due, 4);
      // Every count is of what matching can search: listings on the board, services on the Hub, open posts.
      final int listed = (await stand.findListings(listed: true)).valueOrNull!.total;
      final int onTheHub = (await stand.findServices(state: ServiceState.available)).valueOrNull!.total;
      final int open = (await stand.findRequests(state: RequestState.open)).valueOrNull!.total;
      MatchingCount of(MatchingKind kind) => by[kind]!;
      expect(of(MatchingKind.listings).current + of(MatchingKind.listings).due, listed);
      expect(of(MatchingKind.services).current + of(MatchingKind.services).due, onTheHub);
      expect(of(MatchingKind.requests).current + of(MatchingKind.requests).due, open);
    });

    test('a run embeds what was missing and what was out of date, says so, and is written to the log', () async {
      final DemoAdminApi stand = developer();
      final MatchingFill fill = (await stand.runMatchingFill()).valueOrNull!;
      expect(fill.ran, isTrue);
      expect(<(MatchingKind, int, int)>[for (final MatchingFillLine k in fill.kinds) (k.kind, k.embedded, k.failed)], <
        (MatchingKind, int, int)
      >[
        (MatchingKind.listings, 2, 0),
        (MatchingKind.services, 1, 0),
        (MatchingKind.requests, 1, 0),
      ]);
      expect(fill.embedded, 4);
      expect(fill.failed, 0);
      expect(fill.milliseconds, greaterThan(0));
      final MatchingStatus after = (await stand.matchingStatus()).valueOrNull!;
      expect(after.due, 0);
      for (int i = 0; i < 3; i++) {
        expect(after.kinds[i].current, fill.kinds[i].checked, reason: 'everything it looked at is up to date');
      }
      final AuditEntry line = (await stand.auditLog()).valueOrNull!.first;
      expect(line.action, 'matching.fill');
      expect(line.detail, 'Embedded what was missing or out of date: 4 vectors made.');
      expect(auditActionWords(line.action), 'Embedded what was missing');
      // A second run finds nothing to do.
      final MatchingFill again = (await stand.runMatchingFill()).valueOrNull!;
      expect((again.ran, again.embedded, again.failed), (true, 0, 0));
    });

    test('a listing taken off the board is no longer counted', () async {
      final DemoAdminApi stand = developer();
      final int before = (await stand.matchingStatus()).valueOrNull!.kinds.first.missing;
      expect(await stand.setListingListed('item-1', listed: false, reason: 'The photos are not of this item.'), isNull);
      expect((await stand.matchingStatus()).valueOrNull!.kinds.first.missing, before - 1);
    });

    test('a server with no embedder says so, and a run tries nothing', () async {
      final DemoAdminApi stand = developer()..embedderSetUp = false;
      final MatchingStatus status = (await stand.matchingStatus()).valueOrNull!;
      expect((status.configured, status.answering), (false, false));
      final MatchingFill fill = (await stand.runMatchingFill()).valueOrNull!;
      expect(fill.ran, isFalse);
      expect(fill.kinds, isEmpty);
      expect((await stand.matchingStatus()).valueOrNull!.due, 4, reason: 'nothing changed');
      expect(
        (await stand.auditLog()).valueOrNull!.first.detail,
        'Embedded nothing: no embedder is set up.',
      );
    });

    test('an embedder that does not answer: a run makes nothing and says how many it could not make', () async {
      final DemoAdminApi stand = developer()..embedderAnswers = false;
      final MatchingStatus status = (await stand.matchingStatus()).valueOrNull!;
      expect((status.configured, status.answering), (true, false));
      final MatchingFill fill = (await stand.runMatchingFill()).valueOrNull!;
      expect((fill.ran, fill.embedded, fill.failed), (true, 0, 4));
      expect((await stand.matchingStatus()).valueOrNull!.due, 4);
      expect(
        (await stand.auditLog()).valueOrNull!.first.detail,
        'Embedded what was missing or out of date: 0 vectors made, 4 not made (the embedder did not answer).',
      );
    });

    test('only a developer may ask or run it', () async {
      for (final DemoCaller who in const <DemoCaller>[
        DemoCaller(role: AccountRole.collegeStaff, id: demoStaffId, username: 'lander.staff'),
        DemoCaller(role: AccountRole.student, id: demoStudentId, username: 'yoni.adler'),
        DemoCaller(role: AccountRole.developer, tokenHasDeveloperRole: false),
      ]) {
        final DemoAdminApi stand = DemoAdminApi.as(who, clock: () => dashNow)..matchingFillTakes = Duration.zero;
        expect((await stand.matchingStatus()).problemOrNull!.kind, AdminProblemKind.notAllowed);
        expect((await stand.runMatchingFill()).problemOrNull!.kind, AdminProblemKind.notAllowed);
      }
    });
  });

  group('the words', () {
    test('the embedder\'s state in a word or two', () {
      MatchingStatus status({required bool configured, required bool answering}) => MatchingStatus(
            configured: configured,
            answering: answering,
            model: 'a-model',
            kinds: const <MatchingCount>[],
          );
      expect(embedderStateWords(status(configured: true, answering: true)), 'Answering');
      expect(embedderStateWords(status(configured: true, answering: false)), 'Not answering');
      expect(embedderStateWords(status(configured: false, answering: false)), 'Not set up');
    });

    test('how long a run took', () {
      expect(tookWords(0), 'under a second');
      expect(tookWords(999), 'under a second');
      expect(tookWords(1000), '1 second');
      expect(tookWords(1140), '1.1 seconds');
      expect(tookWords(2000), '2 seconds');
      expect(tookWords(12400), '12 seconds');
      expect(tookWords(89000), '89 seconds');
      expect(tookWords(120000), '2 minutes');
    });

    test('what a run did, in one sentence', () {
      MatchingFill fill(List<(MatchingKind, int, int)> lines, {bool ran = true, int ms = 1140}) => MatchingFill(
            ran: ran,
            milliseconds: ms,
            kinds: <MatchingFillLine>[
              for (final (MatchingKind kind, int made, int failed) in lines)
                MatchingFillLine(kind: kind, checked: 10, embedded: made, failed: failed),
            ],
          );
      expect(
        matchingFillWords(
          fill(<(MatchingKind, int, int)>[
            (MatchingKind.listings, 2, 0),
            (MatchingKind.services, 1, 0),
            (MatchingKind.requests, 1, 0),
          ]),
        ),
        'Embedded 4 in 1.1 seconds: 2 listings, 1 service and 1 Looking For post.',
      );
      expect(
        matchingFillWords(
          fill(<(MatchingKind, int, int)>[(MatchingKind.listings, 0, 0), (MatchingKind.requests, 3, 0)], ms: 400),
        ),
        'Embedded 3 in under a second: 3 Looking For posts.',
      );
      expect(
        matchingFillWords(fill(<(MatchingKind, int, int)>[(MatchingKind.listings, 0, 0)])),
        'Nothing was missing: every listing, service and Looking For post already has an up-to-date vector.',
      );
      expect(
        matchingFillWords(fill(const <(MatchingKind, int, int)>[], ran: false)),
        'Nothing was embedded: no embedder is set up on this server.',
      );
      final MatchingFill partly = fill(<(MatchingKind, int, int)>[(MatchingKind.listings, 2, 1)]);
      expect(matchingFillWords(partly), 'Embedded 2 in 1.1 seconds: 2 listings.');
      expect(
        matchingFillFailedWords(partly),
        '1 could not be embedded: the embedder did not answer. Press the button to try it again.',
      );
      final MatchingFill none = fill(<(MatchingKind, int, int)>[(MatchingKind.listings, 0, 4)]);
      expect(matchingFillWords(none), 'Nothing was embedded.');
      expect(
        matchingFillFailedWords(none),
        '4 could not be embedded: the embedder did not answer. Press the button to try them again.',
      );
      expect(matchingFillFailedWords(fill(<(MatchingKind, int, int)>[(MatchingKind.listings, 2, 0)])), isNull);
    });

    test('a row of counts in words', () {
      expect(
        matchingCountWords(const MatchingCount(kind: MatchingKind.listings, current: 10, outOfDate: 0, missing: 2)),
        '10 vectors up to date, 0 out of date, 2 missing.',
      );
      expect(
        matchingCountWords(const MatchingCount(kind: MatchingKind.requests, current: 1, outOfDate: 1, missing: 1)),
        '1 vector up to date, 1 out of date, 1 missing.',
      );
    });
  });

  group('the server\'s two answers', () {
    test('become the card\'s own values, kind by kind', () {
      final MatchingStatus status = matchingStatusFromApi(
        api.MatchingStatus(
          configured: true,
          answering: false,
          model: 'mdbr-leaf-ir@4262131b',
          kinds: <api.MatchingKindCount>[
            api.MatchingKindCount(kind: api.EmbeddingKind.listing, current: 40, outOfDate: 2, missing: 3),
            api.MatchingKindCount(kind: api.EmbeddingKind.service, current: 9, outOfDate: 0, missing: 0),
            api.MatchingKindCount(kind: api.EmbeddingKind.looking_for, current: 5, outOfDate: 1, missing: 0),
          ],
        ),
      );
      expect((status.configured, status.answering, status.model), (true, false, 'mdbr-leaf-ir@4262131b'));
      expect(<(MatchingKind, int, int, int)>[
        for (final MatchingCount k in status.kinds) (k.kind, k.current, k.outOfDate, k.missing),
      ], <(MatchingKind, int, int, int)>[
        (MatchingKind.listings, 40, 2, 3),
        (MatchingKind.services, 9, 0, 0),
        (MatchingKind.requests, 5, 1, 0),
      ]);
      expect(status.due, 6);

      final MatchingFill fill = matchingFillFromApi(
        api.MatchingFillReport(
          ran: true,
          milliseconds: 2300,
          kinds: <api.MatchingKindFill>[
            api.MatchingKindFill(kind: api.EmbeddingKind.listing, checked: 45, embedded: 4, failed: 1),
            api.MatchingKindFill(kind: api.EmbeddingKind.looking_for, checked: 6, embedded: 1, failed: 0),
          ],
        ),
      );
      expect((fill.ran, fill.milliseconds, fill.embedded, fill.failed), (true, 2300, 5, 1));
      expect(fill.kinds.last.kind, MatchingKind.requests);
      expect(matchingFillWords(fill), 'Embedded 5 in 2.3 seconds: 4 listings and 1 Looking For post.');
    });
  });

  group('on a phone', () {
    for (final Size size in const <Size>[Size(375, 667), Size(393, 852), Size(440, 956)]) {
      final int wide = size.width.round();
      testOnPhone('$wide wide: the card sits under Health, says what it is for, and shows the counts in columns', (
        WidgetTester tester,
      ) async {
        await openDeveloperPhone(tester);
        await _usePhone(tester, size);
        await _showCard(tester);
        // In the Health section, under Health.
        expect(find.byType(MatchingCard), findsOneWidget);
        expect(tester.getRect(_keyed('dash-matching')).top, greaterThan(tester.getRect(_keyed('dash-health')).bottom));
        expect(find.text('MATCHING'), findsOneWidget);
        expect(tester.widget<DashQuiet>(_keyed('dash-matching-purpose')).text, matchingPurposeWords);
        expect(find.text(matchingNoteWords), findsOneWidget);
        // The embedder and its model.
        expect(find.descendant(of: _keyed('dash-matching-embedder'), matching: find.text('Answering')), findsOneWidget);
        expect(
          find.descendant(of: _keyed('dash-matching-model'), matching: find.text(demoEmbeddingModel)),
          findsOneWidget,
        );
        // The counts: a heading row, then a row a kind.
        expect(
          <String>[for (int i = 0; i < 4; i++) _cell(tester, 'dash-matching-head', i)],
          <String>['Vectors', 'Up to date', 'Out of date', 'Missing'],
        );
        expect(_cell(tester, 'dash-matching-listings', 0), 'Listings');
        expect(<String>[for (int i = 1; i < 4; i++) _cell(tester, 'dash-matching-listings', i)].sublist(1), <String>[
          '0',
          '2',
        ]);
        expect(_cell(tester, 'dash-matching-services', 2), '1');
        expect(_cell(tester, 'dash-matching-requests', 0), 'Looking For posts');
        expect(_cell(tester, 'dash-matching-requests', 3), '1');
        // Each number ends under its heading, and every heading takes two lines at most (since the simulator review
        // of 2026-12-17 a heading keeps 12 points from the one before it on a phone, and may wrap to do so).
        final List<Element> heads =
            find.descendant(of: _keyed('dash-matching-head'), matching: find.byType(Text)).evaluate().toList();
        for (final String row in <String>['listings', 'services', 'requests']) {
          final List<Element> cells =
              find.descendant(of: _keyed('dash-matching-$row'), matching: find.byType(Text)).evaluate().toList();
          for (int i = 1; i < 4; i++) {
            expect(
              tester.getRect(find.byWidget(cells[i].widget)).right,
              closeTo(tester.getRect(find.byWidget(heads[i].widget)).right, 0.01),
              reason: '$row, column $i at $wide wide',
            );
          }
        }
        for (final Element e
            in find.descendant(of: _keyed('dash-matching-head'), matching: find.byType(RichText)).evaluate()) {
          final RenderParagraph heading = e.renderObject! as RenderParagraph;
          expect(heading.size.height, lessThan(40), reason: '"${heading.text.toPlainText()}" in two lines at $wide');
        }
        // A screen reader hears a row as one sentence.
        expect(
          find.bySemanticsLabel('Listings: ${_cell(tester, 'dash-matching-listings', 1)} vectors up to date, 0 out '
              'of date, 2 missing.'),
          findsOneWidget,
        );
        // Nothing is cut, and the card keeps inside the page.
        expect(_cutIn(_keyed('dash-matching')), isEmpty);
        final Rect card = tester.getRect(_keyed('dash-matching'));
        expect(card.left, greaterThanOrEqualTo(0));
        expect(card.right, lessThanOrEqualTo(size.width));
        expect(tester.takeException(), isNull);
      });
    }

    testOnPhone('"Embed what is missing" says it is running, then what it did, and the counts follow', (
      WidgetTester tester,
    ) async {
      late _HeldRun stand;
      await openDeveloperPhone(
        tester,
        overrides: <Override>[
          demoAdminApiProvider.overrideWith((ref) => stand = _HeldRun(clock: () => dashNow, caller: () => _developer)),
        ],
      );
      await _usePhone(tester, const Size(393, 852));
      await _showCard(tester);
      expect(
        find.descendant(of: _keyed('dash-matching-fill'), matching: find.text('Embed what is missing or out of date')),
        findsOneWidget,
      );
      expect(_keyed('dash-matching-result'), findsNothing);

      await tester.tap(_keyed('dash-matching-fill'));
      await tester.pump();
      // Running: the button says so and cannot be pressed twice, and a line says what is happening.
      expect(find.descendant(of: _keyed('dash-matching-fill'), matching: find.text('Embedding…')), findsOneWidget);
      expect(tester.widget<DashAction>(_keyed('dash-matching-fill')).onTap, isNull);
      expect(tester.widget<DashAction>(_keyed('dash-matching-refresh')).onTap, isNull);
      expect(tester.widget<DashLoading>(_keyed('dash-matching-running')).words, matchingFillRunningWords);
      await tester.tap(_keyed('dash-matching-fill'), warnIfMissed: false);
      await tester.pump();
      expect(stand.runs, 1);

      stand.mayFinish.complete();
      await tester.pump();
      await tester.pump();
      await tester.pumpAndSettle();
      // Done: what it did, in a sentence that stays; the counts as the run left them.
      expect(_keyed('dash-matching-running'), findsNothing);
      expect(
        tester.widget<Text>(_keyed('dash-matching-result')).data,
        'Embedded 4 in 1.1 seconds: 2 listings, 1 service and 1 Looking For post.',
      );
      expect(_keyed('dash-matching-result-failed'), findsNothing);
      for (final String row in <String>['listings', 'services', 'requests']) {
        expect(<String>[_cell(tester, 'dash-matching-$row', 2), _cell(tester, 'dash-matching-$row', 3)], <String>[
          '0',
          '0',
        ]);
      }
      expect(
        find.descendant(of: _keyed('dash-matching-fill'), matching: find.text('Embed what is missing or out of date')),
        findsOneWidget,
      );
      expect(tester.widget<DashAction>(_keyed('dash-matching-fill')).onTap, isNotNull);
      expect(_cutIn(_keyed('dash-matching')), isEmpty);

      // Pressed again with nothing left to do: it says so.
      stand.mayFinish = Completer<void>()..complete();
      await _showCard(tester);
      await tester.tap(_keyed('dash-matching-fill'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(_keyed('dash-matching-result')).data,
        'Nothing was missing: every listing, service and Looking For post already has an up-to-date vector.',
      );
      // And the run is in the activity log, in words.
      await openSection(tester, DashSection.log);
      expect(find.text('Embedded what was missing'), findsWidgets);
      expect(find.textContaining('Embedded what was missing or out of date: 4 vectors made.'), findsOneWidget);
    });

    testOnPhone('the practice copy\'s own run takes a moment, so "Embedding…" can be seen', (
      WidgetTester tester,
    ) async {
      await openDeveloperPhone(tester);
      await _showCard(tester);
      await tester.tap(_keyed('dash-matching-fill'));
      await tester.pump();
      expect(_keyed('dash-matching-running'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 400));
      expect(_keyed('dash-matching-running'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(_keyed('dash-matching-running'), findsNothing);
      expect(tester.widget<Text>(_keyed('dash-matching-result')).data, startsWith('Embedded 4 in '));
    });

    testOnPhone('no embedder set up: the card says what LCM does instead, and the button is grey', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, sessionId: demoDeveloperId, clock: () => dashNow);
      demoApi(tester).embedderSetUp = false;
      await openDeveloperEntry(tester);
      await _showCard(tester);
      expect(find.descendant(of: _keyed('dash-matching-embedder'), matching: find.text('Not set up')), findsOneWidget);
      expect(tester.widget<DashQuiet>(_keyed('dash-matching-off')).text, matchingNotSetUpWords);
      expect(tester.widget<DashAction>(_keyed('dash-matching-fill')).onTap, isNull);
      // The counts still show: nothing has a vector it can use, and the card says how many that is.
      expect(_keyed('dash-matching-listings'), findsOneWidget);
      expect(_cutIn(_keyed('dash-matching')), isEmpty);
    });

    testOnPhone('an embedder that does not answer: said in red; a run says how many it could not embed', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, sessionId: demoDeveloperId, clock: () => dashNow);
      demoApi(tester)
        ..embedderAnswers = false
        ..matchingFillTakes = Duration.zero;
      await openDeveloperEntry(tester);
      await _showCard(tester);
      expect(
        find.descendant(of: _keyed('dash-matching-embedder'), matching: find.text('Not answering')),
        findsOneWidget,
      );
      expect(tester.widget<ErrorLine>(_keyed('dash-matching-silent')).message, matchingNotAnsweringWords);
      await tester.tap(_keyed('dash-matching-fill'));
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(_keyed('dash-matching-result')).data, 'Nothing was embedded.');
      expect(
        tester.widget<ErrorLine>(_keyed('dash-matching-result-failed')).message,
        '4 could not be embedded: the embedder did not answer. Press the button to try them again.',
      );
      expect(_cell(tester, 'dash-matching-listings', 3), '2', reason: 'still missing');
    });

    testOnPhone('a run that does not get through says why, with Try again', (WidgetTester tester) async {
      await openDeveloperPhone(tester);
      demoApi(tester).matchingFillTakes = Duration.zero;
      await _showCard(tester);
      containerOf(tester).read(demoConnectionProvider.notifier).choose(DemoConnection.none);
      await tester.tap(_keyed('dash-matching-fill'));
      await tester.pumpAndSettle();
      expect(_keyed('dash-matching-fill-problem'), findsOneWidget);
      expect(_keyed('dash-matching-result'), findsNothing);
      containerOf(tester).read(demoConnectionProvider.notifier).choose(DemoConnection.normal);
      await _showCard(tester, 'dash-matching-fill-retry');
      await tester.tap(_keyed('dash-matching-fill-retry'));
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(_keyed('dash-matching-result')).data, startsWith('Embedded 4 in '));
    });

    testOnPhone('at 200 % text the counts are sentences, a row a kind, and nothing overflows', (
      WidgetTester tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await openDeveloperPhone(tester);
      await _usePhone(tester, const Size(393, 852));
      await _showCard(tester, 'dash-matching-listings');
      expect(_keyed('dash-matching-head'), findsNothing);
      final String listings =
          tester.widgetList<Text>(find.descendant(of: _keyed('dash-matching-listings'), matching: find.byType(Text)))
              .map((Text t) => t.data)
              .join(' | ');
      expect(listings, matches(RegExp(r'^Listings \| \d+ vectors up to date, 0 out of date, 2 missing\.$')));
      expect(_cutIn(_keyed('dash-matching')), isEmpty);
      expect(tester.takeException(), isNull);
    });
  });

  group('in a laptop\'s window', () {
    for (final Size size in const <Size>[Size(1024, 768), Size(1280, 800), Size(1440, 900)]) {
      final int wide = size.width.round();
      testOnDesktop('$wide wide: Matching is a panel of the Health page, with its state as a chip', (
        WidgetTester tester,
      ) async {
        await openDeveloperDesktop(tester, size: size);
        await go(tester, DeskSection.health);
        expect(
          find.text('Whether the server, its database, the sign-in server, the certificate and matching are well.'),
          findsOneWidget,
        );
        final Finder panel = _keyed('dash-matching');
        expect(panel, findsOneWidget);
        expect(tester.widget(panel), isA<DeskPanel>());
        expect(find.descendant(of: _keyed('dash-health'), matching: panel), findsOneWidget);
        // In two columns (1024) one of the page's panels: as wide as the others, clear of them. From three columns
        // up (1280, 1440) the row under the other three, as wide as the three together (2026-12-17: in a third of
        // the row its table wrapped, with two thirds of the room empty beside it).
        final List<Rect> panels = <Rect>[
          for (final Element e
              in find.descendant(of: _keyed('dash-health'), matching: find.byType(DeskPanel)).evaluate())
            tester.getRect(find.byWidget(e.widget)),
        ];
        expect(panels, hasLength(4));
        final Rect mine = tester.getRect(panel);
        final List<Rect> others = <Rect>[for (final Rect other in panels) if (other != mine) other];
        for (final Rect other in others) {
          expect(other.overlaps(mine), isFalse, reason: 'no panel lies on another at $wide');
          if (wide == 1024) {
            expect(other.width, closeTo(mine.width, 0.01), reason: 'one column width at $wide');
          } else {
            expect(mine.top, greaterThan(other.bottom), reason: 'the row under the others at $wide');
          }
        }
        if (wide != 1024) {
          expect(mine.left, closeTo(others.map((Rect r) => r.left).reduce(math.min), 0.01));
          expect(mine.right, closeTo(others.map((Rect r) => r.right).reduce(math.max), 0.01));
        }
        expect(chipWords(tester, 'dash-matching-chip'), 'Answering');
        expect(tester.widget<DashChip>(_keyed('dash-matching-chip')).tone, DashTone.good);
        expect(find.descendant(of: panel, matching: find.text('Matching')), findsOneWidget);
        expect(tester.widget<DashQuiet>(_keyed('dash-matching-purpose')).text, matchingPurposeWords);
        expect(find.descendant(of: panel, matching: find.text(matchingNoteWords)), findsOneWidget);
        // The counts, inside the panel, each number under its heading.
        expect(
          <String>[for (int i = 0; i < 4; i++) _cell(tester, 'dash-matching-head', i)],
          <String>['Vectors', 'Up to date', 'Out of date', 'Missing'],
        );
        final List<Element> heads =
            find.descendant(of: _keyed('dash-matching-head'), matching: find.byType(Text)).evaluate().toList();
        for (final String row in <String>['listings', 'services', 'requests']) {
          final Rect line = tester.getRect(_keyed('dash-matching-$row'));
          expect(line.left, greaterThanOrEqualTo(mine.left), reason: row);
          expect(line.right, lessThanOrEqualTo(mine.right), reason: row);
          final List<Element> cells =
              find.descendant(of: _keyed('dash-matching-$row'), matching: find.byType(Text)).evaluate().toList();
          for (int i = 1; i < 4; i++) {
            expect(
              tester.getRect(find.byWidget(cells[i].widget)).right,
              closeTo(tester.getRect(find.byWidget(heads[i].widget)).right, 0.01),
              reason: '$row, column $i at $wide wide',
            );
          }
        }
        for (final Element e
            in find.descendant(of: _keyed('dash-matching-head'), matching: find.byType(RichText)).evaluate()) {
          final RenderParagraph heading = e.renderObject! as RenderParagraph;
          expect(heading.size.height, lessThan(18), reason: '"${heading.text.toPlainText()}" on one line at $wide');
        }
        // The buttons are a mouse's: as wide as their words, inside the panel.
        final Finder fill = find.descendant(of: _keyed('dash-matching-fill'), matching: find.byType(DeskButton));
        final Rect button = tester.getRect(fill);
        expect(button.width, inInclusiveRange(190, 280), reason: 'as wide as "Embed what is missing or out of date"');
        expect(button.right, lessThanOrEqualTo(mine.right));
        expect(_cutIn(panel), isEmpty);
        expect(tester.takeException(), isNull);
      });
    }

    testOnDesktop('the run in a laptop\'s window: running, then what it did', (WidgetTester tester) async {
      late _HeldRun stand;
      await openDeveloperDesktop(
        tester,
        size: const Size(1280, 800),
        overrides: <Override>[
          demoAdminApiProvider.overrideWith((ref) => stand = _HeldRun(clock: () => dashNow, caller: () => _developer)),
        ],
      );
      await go(tester, DeskSection.health);
      final Finder fill = find.descendant(of: _keyed('dash-matching-fill'), matching: find.byType(DeskButton));
      await tester.ensureVisible(fill);
      await tester.pumpAndSettle();
      await tester.tap(fill);
      await tester.pump();
      expect(tester.widget<DeskButton>(fill).label, 'Embedding…');
      expect(tester.widget<DeskButton>(fill).onTap, isNull);
      expect(_keyed('dash-matching-running'), findsOneWidget);
      stand.mayFinish.complete();
      await tester.pump();
      await tester.pump();
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(_keyed('dash-matching-result')).data,
        'Embedded 4 in 1.1 seconds: 2 listings, 1 service and 1 Looking For post.',
      );
      expect(tester.widget<DeskButton>(fill).label, 'Embed what is missing or out of date');
      expect(_cutIn(_keyed('dash-matching')), isEmpty);
      final Rect panel = tester.getRect(_keyed('dash-matching'));
      final Rect result = tester.getRect(_keyed('dash-matching-result'));
      expect(result.left, greaterThanOrEqualTo(panel.left));
      expect(result.right, lessThanOrEqualTo(panel.right));
    });

    testOnDesktop('the button can be reached and pressed with the keyboard', (WidgetTester tester) async {
      await openDeveloperDesktop(tester, size: const Size(1280, 800));
      demoApi(tester).matchingFillTakes = Duration.zero;
      await go(tester, DeskSection.health);
      bool onFill() {
        final BuildContext? focused = FocusManager.instance.primaryFocus?.context;
        if (focused == null) return false;
        bool inside = false;
        focused.visitAncestorElements((Element e) {
          if (e.widget.key == const Key('dash-matching-fill')) inside = true;
          return !inside;
        });
        return inside;
      }

      int presses = 0;
      while (!onFill() && presses < 60) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        presses += 1;
      }
      expect(onFill(), isTrue, reason: 'Tab reaches "Embed what is missing"');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(_keyed('dash-matching-result')).data, startsWith('Embedded 4 in '));
    });

    testOnDesktop('Matching shows while Health is still on its way', (WidgetTester tester) async {
      late _HeldHealth stand;
      await pumpApp(
        tester,
        sessionId: demoDeveloperId,
        clock: () => dashNow,
        overrides: <Override>[
          demoAdminApiProvider.overrideWith(
            (ref) => stand = _HeldHealth(clock: () => dashNow, caller: () => _developer),
          ),
        ],
      );
      await useWindow(tester, const Size(1280, 800));
      await showDeveloperEntry(tester);
      // While Health is held back something on the page is always turning, so frames are drawn one by one.
      Future<void> frames() async {
        for (int i = 0; i < 12; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      await tester.tap(developerEntry);
      await frames();
      await tester.tap(_keyed('dash-nav-health'));
      await frames();
      expect(_keyed('dash-health-loading'), findsOneWidget);
      expect(_keyed('dash-matching'), findsOneWidget);
      expect(_keyed('dash-matching-listings'), findsOneWidget);
      final State<StatefulWidget> before = tester.state(find.byType(MatchingCard));
      stand.mayAnswer.complete();
      await tester.pump();
      await tester.pumpAndSettle();
      expect(_keyed('dash-health-loading'), findsNothing);
      expect(_keyed('dash-health-build'), findsOneWidget);
      // The same panel, with the reading it already had: it did not start again.
      expect(tester.state(find.byType(MatchingCard)), same(before));
    });
  });
}
