// The practice copy's meaning engine (features/bounties/data/practice_meaning.dart), with a fake embedder whose vectors
// are fixed: it is used when the embedder answers, the strict word rule when it fails or is late, and the bars, the
// spread, the five, the order, "beside the point" and the floor are the server's. The cases are those of the server's
// lcm_server/test/integration/matching_test.dart and match_alerts_test.dart.
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/features/bounties/data/bounties_providers.dart';
import 'package:lcm/features/bounties/data/bounty.dart';
import 'package:lcm/features/bounties/data/bounty_suggestions.dart';
import 'package:lcm/features/bounties/data/practice_embedder.dart';
import 'package:lcm/features/bounties/data/practice_match_alerts.dart';
import 'package:lcm/features/bounties/data/practice_meaning.dart';
import 'package:lcm/features/bounties/data/practice_meaning_texts.dart';
import 'package:lcm/features/bounties/data/request_matches.dart';
import 'package:lcm/features/notifications/data/app_notification.dart';
import 'package:lcm/features/notifications/data/notifications_repository.dart';

import '../../support/pump_app.dart';

/// A vector whose closeness to a request is [closeness], and to the ordinary posts nothing.
List<double> at(double closeness) => <double>[closeness, math.sqrt(1 - closeness * closeness), 0];

/// Answers with the vector of the first of [close]'s words a text holds; every request is at 1, and what is not known
/// is far from everything a request is. The ordinary posts are [posts].
class FakeEmbedder implements PracticeEmbedder {
  FakeEmbedder(this.close, {this.posts = 0});

  final Map<String, double> close;
  final double posts;
  final List<String> asked = <String>[];
  bool down = false;
  Duration delay = Duration.zero;

  @override
  bool get configured => true;

  @override
  Future<List<List<double>>?> embed(List<String> texts) async {
    asked.addAll(texts);
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    if (down) return null;
    return <List<double>>[for (final String t in texts) _vector(t)];
  }

  List<double> _vector(String text) {
    if (text.startsWith(requestPrefix)) return at(1);
    if (ordinaryPosts.contains(text)) return <double>[posts, 0, math.sqrt(1 - posts * posts)];
    for (final MapEntry<String, double> e in close.entries) {
      if (text.contains(e.key)) return at(e.value);
    }
    return at(0);
  }
}

MatchCandidate thing(String title, {String details = 'Fine.', String? words}) => (
      suggestion: (id: title, title: title, detail: '', route: '/$title', score: 0, ownerId: 's1', ownerName: 'Moshe'),
      textParts: <String>[title, details],
      wordsTitle: words ?? title,
    );

Future<List<String>?> found(
  PracticeEmbedder embedder, {
  String title = 'zqrequest',
  BountyKind? kind = BountyKind.item,
  List<String> items = const <String>[],
  List<String> services = const <String>[],
}) async {
  final List<KindedSuggestion>? got = await PracticeMeaning(embedder).answersTo(
    title: title,
    details: 'Details.',
    kind: kind,
    items: <MatchCandidate>[for (final String t in items) thing(t)],
    services: <MatchCandidate>[for (final String t in services) thing(t)],
  );
  return got == null
      ? null
      : <String>[for (final KindedSuggestion s in got) '${s.kind.name} ${s.match.title} ${s.match.score}'];
}

void main() {
  group('the numbers and the words are the server\'s', () {
    String server(String path) => File('../lcm_server/lib/src/$path').readAsStringSync();

    test('the ordinary posts, word for word', () {
      final String source = server('matching/yardstick.dart');
      final String list = source.substring(source.indexOf('ordinaryPosts = ['), source.indexOf('\n];'));
      final List<String> posts = <String>[
        for (final RegExpMatch m in RegExp(r'''^  (?:'(.*)'|"(.*)"),$''', multiLine: true).allMatches(list))
          m.group(1) ?? m.group(2)!,
      ];
      expect(ordinaryPosts, posts);
      expect(posts, hasLength(48));
    });

    test('the bars', () {
      final String source = server('settings/settings_registry.dart');
      double number(String name) => double.parse(RegExp('const $name = ([0-9.]+);').firstMatch(source)!.group(1)!);
      expect(answerBar, number('defaultAnswerBar'));
      expect(sellerBar, number('defaultSellerBar'));
      expect(alertBar, number('defaultAlertBar'));
      expect(headStart, number('defaultCategoryHeadStart'));
      expect(answerSpread, number('defaultAnswerSpread'));
      expect(besidePenalty, number('defaultBesidePenalty'));
      expect(alertsPerDay, number('defaultAlertsPerDay'));
    });

    test('the texts: the instruction on a request only, and its title counted twice', () {
      expect(requestPrefix, contains('searching relevant passages'));
      expect(server('matching/embedding_texts.dart'), contains("'$requestPrefix'"));
      expect(thingText(<String>['Kettle', 'Boils.']), 'Kettle. Boils.');
      expect(thingText(<String>['Calc Clinic', 'Tutoring', 'One on one.']), 'Calc Clinic. Tutoring. One on one.');
      expect(requestTexts(' Kettle ', ' Any. '), <String>['${requestPrefix}Kettle', '${requestPrefix}Kettle. Any.']);
      expect(requestTexts('Kettle', ' '), <String>['${requestPrefix}Kettle']);
    });
  });

  group('"Is it already on LCM?" by meaning', () {
    final FakeEmbedder fake = FakeEmbedder(<String, double>{
      'zqnear': 0.9,
      'zqabove': answerBar + 0.03,
      'zqbelow': answerBar - 0.03,
    });

    test('a thing at the bar is shown and one under it is not, whatever its words', () async {
      expect(await found(fake, items: <String>['zqabove', 'zqbelow', 'zqrequest word for word']),
          <String>['item zqabove 24']);
      expect(await found(fake, items: <String>['zqbelow']), isEmpty);
    });

    test('best first whatever the kind, only those close to the best, at most five', () async {
      final FakeEmbedder many = FakeEmbedder(<String, double>{
        'aa': 0.60, 'bb': 0.59, 'cc': 0.58, 'dd': 0.57, 'ee': 0.56, 'ff': 0.55, 'gg': 0.50, //
      });
      expect(await found(many, kind: null, items: <String>['bb', 'dd', 'ff'], services: <String>['aa', 'cc', 'ee']),
          <String>['service aa 60', 'item bb 59', 'service cc 58', 'item dd 57', 'service ee 56']);
      expect(await found(many, items: <String>['gg', 'aa']), <String>['item aa 60'], reason: 'the spread');
    });

    test('the other kind of thing starts behind', () async {
      final FakeEmbedder even = FakeEmbedder(<String, double>{'thing': 0.40});
      expect(await found(even, items: <String>['thing'], services: <String>['thing']),
          <String>['item thing 40', 'service thing 35']);
      expect(await found(even, kind: BountyKind.service, items: <String>['thing'], services: <String>['thing']),
          <String>['service thing 40', 'item thing 35']);
    });

    test('a thing that only matches what the request is FOR is beside the point', () async {
      final FakeEmbedder close = FakeEmbedder(<String, double>{'AirPods': 0.9});
      expect(await found(close, title: 'Case for my AirPods', items: <String>['AirPods Pro']), isEmpty);
      expect(await found(close, title: 'Case for my AirPods', items: <String>['Case, fits AirPods']), hasLength(1));
      expect(await found(close, title: 'AirPods', items: <String>['AirPods Pro']), hasLength(1));
    });

    test('a request close to posts in general needs to be closer', () async {
      final Map<String, double> near = <String, double>{'thing': 0.45};
      expect(await found(FakeEmbedder(near), items: <String>['thing']), <String>['item thing 45']);
      expect(await found(FakeEmbedder(near, posts: 0.2), items: <String>['thing']), <String>['item thing 25']);
      expect(await found(FakeEmbedder(near, posts: 0.3), items: <String>['thing']), isEmpty);
    });

    test('no answer, or a late one, is no vectors; nothing is asked for twice', () async {
      expect(await found(FakeEmbedder(const <String, double>{})..down = true, items: <String>['zqnear']), isNull);
      expect(await found(const NoPracticeEmbedder(), items: <String>['zqnear']), isNull);
      final FakeEmbedder kept = FakeEmbedder(<String, double>{'zqnear': 0.9});
      final PracticeMeaning meaning = PracticeMeaning(kept);
      final List<MatchCandidate> items = <MatchCandidate>[thing('zqnear')];
      await meaning.warmUp(items);
      expect(kept.asked, hasLength(ordinaryPosts.length + 1));
      for (int i = 0; i < 2; i++) {
        final List<KindedSuggestion>? got = await meaning.answersTo(
          title: 'zqrequest', details: 'Details.', kind: null, items: items, services: const <MatchCandidate>[], //
        );
        expect(got, hasLength(1));
      }
      expect(kept.asked, hasLength(ordinaryPosts.length + 1 + 2), reason: 'the request\'s two texts, once');
    });

    test('an answer that is not vectors is none', () {
      expect(vectorsFrom('{"error":"x"}', 1), isNull);
      expect(vectorsFrom('[[1,2]]', 1), isNull, reason: 'not 768 numbers');
      final String row = '[${List<String>.filled(embeddingDimensions, '1').join(',')}]';
      expect(vectorsFrom('[$row]', 2), isNull, reason: 'one short');
      expect(vectorsFrom('[$row,$row]', 2), hasLength(2));
    });
  });

  group('the form', () {
    Future<void> fill(WidgetTester tester, PracticeEmbedder? embedder, String title) async {
      await pumpApp(
        tester,
        signedIn: true,
        overrides: <Override>[if (embedder != null) practiceEmbedderProvider.overrideWithValue(embedder)],
      );
      unawaited(containerOf(tester).read(appRouterProvider).push(RoutePaths.newBounty));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('bounty-kind-item')));
      final Finder boxes = find.byType(EditableText);
      await tester.enterText(boxes.at(0), title);
      await tester.enterText(boxes.at(1), 'For my room.');
      await tester.enterText(boxes.at(2), '40');
      await tester.pump();
    }

    Future<void> confirm(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('bounty-submit')));
      await tester.pump();
    }

    testOnPhone('shows what the meaning engine found, with no word in common', (WidgetTester tester) async {
      await fill(tester, FakeEmbedder(<String, double>{'Mini fridge': 0.5}), 'Compact refrigerator');
      await confirm(tester);
      await tester.pumpAndSettle();
      expect(find.textContaining('Mini fridge, 3.2'), findsOneWidget);
    });

    testOnPhone('the embedder down: the word rule answers', (WidgetTester tester) async {
      await fill(tester, FakeEmbedder(const <String, double>{})..down = true, 'Mini fridge');
      await confirm(tester);
      await tester.pumpAndSettle();
      expect(find.textContaining('Mini fridge, 3.2'), findsOneWidget);
    });

    testOnPhone('the embedder late: the button waits two seconds at most, then the word rule answers', (
      WidgetTester tester,
    ) async {
      await fill(tester, FakeEmbedder(const <String, double>{})..delay = const Duration(seconds: 30), 'Mini fridge');
      await confirm(tester);
      expect(find.textContaining('Sending'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1900));
      expect(find.textContaining('Mini fridge, 3.2'), findsNothing);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(find.textContaining('Mini fridge, 3.2'), findsOneWidget);
      await tester.pump(const Duration(seconds: 60));
    });

    testOnPhone('built without an address there is no embedder, and the word rule answers at once', (
      WidgetTester tester,
    ) async {
      await fill(tester, null, 'Mini fridge');
      expect(containerOf(tester).read(practiceEmbedderProvider), isA<NoPracticeEmbedder>());
      await confirm(tester);
      expect(find.textContaining('Sending'), findsNothing);
      await tester.pumpAndSettle();
      expect(find.textContaining('Mini fridge, 3.2'), findsOneWidget);
    });
  });

  group('a new listing against the open requests', () {
    AnswerableThing listing(String id, String title) =>
        (kind: BountyKind.item, id: id, title: title, details: 'Fine.');

    Future<ProviderContainer> open(WidgetTester tester, PracticeEmbedder embedder) async {
      await pumpApp(
        tester,
        signedIn: true,
        overrides: <Override>[practiceEmbedderProvider.overrideWithValue(embedder)],
      );
      return containerOf(tester);
    }

    List<AppNotification> notices(ProviderContainer c) => <AppNotification>[
          for (final AppNotification n in c.read(notificationsStoreProvider))
            if (n.title.startsWith('A new listing may match your request')) n,
        ];

    /// How many open requests for an item other students have.
    int items(ProviderContainer c) => requestsOpenTo(c.read(allBountiesProvider), ownerId: 'me', tenantId: 'lander')
        .where((Bounty b) => b.kind == BountyKind.item)
        .length;

    testOnPhone('the seller\'s list has its own bar, under the notice\'s', (WidgetTester tester) async {
      final ProviderContainer c = await open(
        tester,
        FakeEmbedder(<String, double>{'zqlist': sellerBar + 0.02, 'zqunder': sellerBar - 0.02}),
      );
      final List<RequestMatch> list = await c.read(requestMatchesProvider(listing('n1', 'zqlist')).future);
      expect(list, hasLength(math.min(maxRequestMatches, items(c))));
      expect(list.every((RequestMatch m) => m.request.kind == BountyKind.item), isTrue, reason: 'services start behind');
      expect(await c.read(requestMatchesProvider(listing('n2', 'zqunder')).future), isEmpty);
      await c.read(practiceMatchAlertsProvider).posted(listing('n1', 'zqlist'));
      expect(notices(c), isEmpty);
    });

    testOnPhone('one notice for one request and one thing, ever, never to the poster', (WidgetTester tester) async {
      final ProviderContainer c = await open(tester, FakeEmbedder(<String, double>{'zqtell': alertBar + 0.02}));
      await c.read(practiceMatchAlertsProvider).posted(listing('n1', 'zqtell'));
      final int once = notices(c).length;
      expect(once, items(c));
      expect(notices(c).any((AppNotification n) => n.recipientId == 'me'), isFalse);
      expect(notices(c).first.route, RoutePaths.listing('n1'));
      await c.read(practiceMatchAlertsProvider).posted(listing('n1', 'zqtell'));
      expect(notices(c), hasLength(once));
    });

    testOnPhone('at most the day\'s notices to one student', (WidgetTester tester) async {
      final ProviderContainer c = await open(tester, FakeEmbedder(<String, double>{'zqtell': alertBar + 0.02}));
      for (int i = 0; i < alertsPerDay + 3; i++) {
        await c.read(practiceMatchAlertsProvider).posted(listing('n$i', 'zqtell $i'));
      }
      final Map<String, int> each = <String, int>{};
      for (final AppNotification n in notices(c)) {
        each[n.recipientId] = (each[n.recipientId] ?? 0) + 1;
      }
      expect(each.values.toSet(), <int>{alertsPerDay});
    });

    testOnPhone('no embedder: no notice, and the list is the word rule\'s', (WidgetTester tester) async {
      final ProviderContainer c = await open(tester, const NoPracticeEmbedder());
      await c.read(practiceMatchAlertsProvider).posted(listing('n1', 'Hat box, black'));
      expect(notices(c), isEmpty);
      final List<RequestMatch> list = await c.read(requestMatchesProvider(listing('n1', 'Hat box, black')).future);
      expect(<String>[for (final RequestMatch m in list) m.request.title], <String>['Hat box for a black hat']);
    });
  });
}
