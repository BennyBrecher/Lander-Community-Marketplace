// The DEMO build's service ratings (features/businesses/data/demo_service_ratings.dart), with no screen: the made-up
// ratings and the notifications that tell of them agree; each state "Rate this service" can be in for each demo
// sign-in; rating (one voice, the entries, the refusals, the owner told); reporting; and the spotlight's rule. The
// rules were approved on 2026-12-14.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/demo_network.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/ratings.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/businesses/data/businesses_providers.dart';
import 'package:lcm/features/businesses/data/demo_service_ratings.dart';
import 'package:lcm/features/businesses/data/service_ratings.dart';
import 'package:lcm/features/businesses/data/service_ratings_providers.dart';
import 'package:lcm/features/messages/data/demo_conversations.dart';
import 'package:lcm/features/notifications/data/app_notification.dart';
import 'package:lcm/features/notifications/data/demo_rating_notifications.dart';
import 'package:lcm/features/notifications/data/notifications_repository.dart';
import 'package:lcm/features/notifications/data/rating_notifications.dart';
import 'package:lcm/features/settings/data/notification_settings.dart';

import '../../support/test_container.dart';

Future<ProviderContainer> _as(String accountId) => makeContainer(stored: <String, Object>{sessionKey: accountId});

ServiceRatingsApi _api(ProviderContainer c) => c.read(serviceRatingsApiProvider);

Future<ServiceRatingsPage> _page(ProviderContainer c, String serviceId) async =>
    (await _api(c).load(serviceId) as ServiceRatingsLoaded).page;

void main() {
  group('the made-up ratings', () {
    test('Calc Clinic is the spotlight with 4.9 from 7 students; the counts are the shown ratings only', () async {
      final ProviderContainer c = await _as(demoStudentId);
      expect(c.read(serviceRatingSummaryProvider('b20'))!.words, '4.9 from 7 students');
      expect(c.read(featuredBusinessProvider)!.name, 'Calc Clinic');
      // Late Night Deli Run: four shown, the demo student's removed one not counted.
      expect(c.read(serviceRatingSummaryProvider('b09'))!.words, '4.5 from 4 students');
      expect(c.read(serviceRatingSummaryProvider('b24')), isNull, reason: 'nobody rated it');
      // One voice, and nobody rates their own service.
      final List<DemoServiceRating> all = c.read(demoServiceRatingsProvider);
      expect(all.map((DemoServiceRating r) => '${r.raterId} ${r.serviceId}').toSet(), hasLength(all.length));
      for (final DemoServiceRating r in all) {
        expect(c.read(allBusinessesProvider).singleWhere((b) => b.id == r.serviceId).ownerId, isNot(r.raterId));
        expect(r.createdAt.isBefore(testNow), isTrue, reason: r.id);
      }
      // One reported (by the demo business owner, on his own service) and one removed (the demo student's).
      expect(all.where((DemoServiceRating r) => r.openReport).single.serviceId, 'p01');
      final DemoServiceRating removed = all.where((DemoServiceRating r) => r.removed).single;
      expect(removed.raterId, demoStudentId);
      expect(removed.removedReason, demoRemovedReason);
    });

    test('the made-up rating notifications agree with the ratings and the chats they tell of', () async {
      final ProviderContainer c = await _as(demoOwnerId);
      final List<AppNotification> notes = demoRatingNotifications(testNow);
      expect(notes.every((AppNotification n) => n.kind == NotificationKind.ratings), isTrue);
      final List<AppNotification> owners = <AppNotification>[
        for (final AppNotification n in notes)
          if (n.recipientId == demoOwnerId) n,
      ];
      expect(owners, hasLength(2));
      // The demo student is told staff removed his rating of Late Night Deli Run, with the reason staff gave it.
      // (His other one, the ask to rate a seller, is checked with the practice sales: sale_ratings_test.dart.)
      final AppNotification removed =
          notes.singleWhere((AppNotification n) => n.recipientId == demoStudentId && n.title == ratingRemovedTitle);
      final DemoServiceRating his = c.read(demoServiceRatingsProvider.notifier).between(demoStudentId, 'b09')!;
      expect(his.removed, isTrue);
      expect(removed.title, ratingRemovedTitle);
      expect(removed.body, ratingRemovedBody('Late Night Deli Run', his.removedReason!));
      expect(demoRatingRemovedReason, demoRemovedReason);
      expect(removed.at, his.removedAt);
      expect(removed.route, RoutePaths.serviceRatings('b09'));
      // Told a student rated his Dorm Room Haircuts: the newest made-up rating of it, and never by whom.
      final AppNotification rated = notes.singleWhere((AppNotification n) => n.title == serviceRatedTitle);
      final DemoServiceRating newest = c
          .read(demoServiceRatingsProvider)
          .where((DemoServiceRating r) => r.serviceId == 'p01')
          .reduce((DemoServiceRating a, DemoServiceRating b) => a.createdAt.isAfter(b.createdAt) ? a : b);
      expect(rated.body, 'Dorm Room Haircuts · ${starsInWords(newest.stars)}');
      expect(rated.at, newest.createdAt);
      expect(rated.actorId, isNull);
      // Asked to rate the service of his made-up chat as a customer, a day after it began.
      final AppNotification ask = notes.singleWhere((AppNotification n) => n.route == RoutePaths.rateService('b01'));
      expect(ask.title, 'How was $demoCustomerServiceName?');
      expect(demoCustomerServiceId, 'b01');
      final DateTime began = demoCustomerConversations(testNow).single.startedAt;
      expect(ask.at.difference(began), askAfter);
      expect(ask.read, isFalse);
      // His two start in his bell.
      expect(
        c.read(notificationsStoreProvider).where(
              (AppNotification n) => n.kind == NotificationKind.ratings && n.recipientId == demoOwnerId,
            ),
        hasLength(owners.length),
      );
    });
  });

  group('"Rate this service", for each demo sign-in', () {
    test('the demo student, no chat yet: chat first; reading shows stars, words and dates, never a name', () async {
      final ProviderContainer c = await _as(demoStudentId);
      final ServiceRatingsPage page = await _page(c, 'b20');
      expect(page.summary!.words, '4.9 from 7 students');
      expect(page.ratings, hasLength(7));
      for (int i = 1; i < page.ratings.length; i++) {
        expect(page.ratings[i].createdAt.isAfter(page.ratings[i - 1].createdAt), isFalse, reason: 'newest first');
      }
      expect(page.mine, isNull);
      expect(page.mayRate, isFalse);
      expect(page.refusal, RateRefusal.chatFirst);
      expect(page.mayReport, isFalse);
      expect(page.ratings.any((ServiceRating r) => r.reported), isFalse, reason: 'only the owner is told of a report');
      final Outcome refused = await _api(c).rate('b20', stars: 5);
      expect((refused as NotAllowed).reason, rateRefusalWords(RateRefusal.chatFirst));
    });

    test('the demo student and the service staff removed his rating of: he cannot rate it again', () async {
      final ProviderContainer c = await _as(demoStudentId);
      final ServiceRatingsPage page = await _page(c, 'b09');
      expect(page.refusal, RateRefusal.removed);
      expect(page.mine, isNull);
      expect(page.mayRate, isFalse);
      // He is told why, in staff's words, and that it is final.
      expect(page.removedReason, demoRemovedReason);
      expect(
        removedRatingWords(page.removedReason),
        'Staff removed your rating of this service: $demoRemovedReason You cannot rate it again.',
      );
      final Outcome refused = await _api(c).rate('b09', stars: 4);
      expect((refused as NotAllowed).reason, 'Staff removed your rating of this service, so you cannot rate it again.');
    });

    test('the demo owner, after his chat with Fade Street: may rate; one voice; its owner is told', () async {
      final ProviderContainer c = await _as(demoOwnerId);
      ServiceRatingsPage page = await _page(c, 'b01');
      expect(page.mayRate, isTrue);
      expect(page.refusal, isNull);
      expect(page.summary!.words, '4.6 from 5 students');

      // The entries first: stars out of range, and a text past 300 characters.
      expect(((await _api(c).rate('b01', stars: 0)) as Invalid).problems, <String, String>{
        ratingStarsField: chooseStarsWords,
      });
      expect(((await _api(c).rate('b01', stars: 4, body: 'a' * 301)) as Invalid).problems, <String, String>{
        ratingBodyField: ratingTextTooLongWords,
      });

      expect(await _api(c).rate('b01', stars: 5, body: '  Fast and friendly.  '), isA<Succeeded>());
      page = await _page(c, 'b01');
      expect(page.mine!.stars, 5);
      expect(page.mine!.body, 'Fast and friendly.');
      expect(page.summary!.count, 6);
      expect(page.ratings.first.id, page.mine!.id, reason: 'newest first');
      final AppNotification told = c.read(notificationsStoreProvider).last;
      expect(told.recipientId, 'owner-b01');
      expect(told.title, serviceRatedTitle);
      expect(told.body, 'Fade Street · 5 stars, Excellent');
      expect(told.actorId, isNull, reason: 'the owner is never told who rated');

      // Rating again replaces: still six ratings, and the text is gone when none is given.
      expect(await _api(c).rate('b01', stars: 3), isA<Succeeded>());
      page = await _page(c, 'b01');
      expect(page.summary!.count, 6);
      expect(page.mine!.stars, 3);
      expect(page.mine!.body, isNull);
      expect(page.mine!.updatedAt.isAfter(page.mine!.createdAt) || page.mine!.updatedAt == page.mine!.createdAt,
          isTrue);
    });

    test('the demo owner on his own service: no rating, but Report on each one; Reported once sent', () async {
      final ProviderContainer c = await _as(demoOwnerId);
      ServiceRatingsPage page = await _page(c, 'p01');
      expect(page.refusal, RateRefusal.ownService);
      expect(page.mayRate, isFalse);
      expect(page.mayReport, isTrue);
      expect(page.summary!.words, '3.7 from 3 students');
      expect(page.ratings.where((ServiceRating r) => r.reported), hasLength(1));
      expect((await _api(c).rate('p01', stars: 5) as NotAllowed).reason, "You can't rate your own service.");

      final ServiceRating open = page.ratings.firstWhere((ServiceRating r) => !r.reported);
      expect(await _api(c).report(open.id), isA<Succeeded>());
      page = await _page(c, 'p01');
      expect(page.ratings.where((ServiceRating r) => r.reported), hasLength(2));
      // Reporting it again changes nothing.
      expect(await _api(c).report(open.id), isA<Succeeded>());
    });

    test('another student may not report a rating of a service that is not theirs', () async {
      final ProviderContainer c = await _as(demoStudentId);
      final ServiceRatingsPage page = await _page(c, 'b20');
      expect((await _api(c).report(page.ratings.first.id) as NotAllowed).reason, noSuchServiceRatingWords);
    });

    test('college staff read a service\'s ratings but rate nothing; the pretend connection stops every call', () async {
      final ProviderContainer c = await _as(demoStaffId);
      final ServiceRatingsPage page = await _page(c, 'b20');
      expect(page.mayRate, isFalse);
      expect(page.refusal, isNull, reason: 'nothing to say: the flyer shows staff no rating block');
      expect((await _api(c).rate('b20', stars: 4) as NotAllowed).reason, demoAdminsRateNothingWords);

      c.read(demoConnectionProvider.notifier).choose(DemoConnection.none);
      final ServiceRatingsAnswer down = await _api(c).load('b20');
      expect((down as ServiceRatingsNotLoaded).problem.canRetry, isTrue);
      expect(await _api(c).rate('b20', stars: 4), isA<Failed>());
    });
  });

  group('the ask (rule 9)', () {
    test('it is not raised twice for the same service', () async {
      final ProviderContainer c = await _as(demoOwnerId);
      c.read(demoServiceRatingsProvider.notifier).askWhenDue();
      final Iterable<AppNotification> asks = c
          .read(notificationsStoreProvider)
          .where((AppNotification n) => isRatingAsk(n, RoutePaths.rateService('b01')));
      expect(asks, hasLength(1));
    });

    test('rating the service takes its ask away, and it is not raised again', () async {
      final ProviderContainer c = await _as(demoOwnerId);
      bool asked() => c
          .read(notificationsStoreProvider)
          .any((AppNotification n) => isRatingAsk(n, RoutePaths.rateService('b01')));
      expect(asked(), isTrue);
      expect(await _api(c).rate('b01', stars: 4), isA<Succeeded>());
      expect(asked(), isFalse);
      c.read(demoServiceRatingsProvider.notifier).askWhenDue();
      expect(asked(), isFalse);
    });
  });

  group('one page at a time', () {
    test('a page holds at most 20; the next page starts where it ended', () async {
      final ProviderContainer c = await _as(demoOwnerId);
      // 25 more made-up raters for Fade Street (directly in the store, as no screen could make so many chats).
      final DemoServiceRatingsStore store = c.read(demoServiceRatingsProvider.notifier);
      for (int i = 0; i < 25; i++) {
        store.rate(serviceId: 'b02', raterId: 'many-$i', stars: 1 + i % 5);
      }
      final ServiceRatingsPage first = await _page(c, 'b02');
      expect(first.ratings, hasLength(serviceRatingsPageSize));
      expect(first.nextCursor, isNotNull);
      final ServiceRatingsPage second =
          (await _api(c).load('b02', cursor: first.nextCursor) as ServiceRatingsLoaded).page;
      expect(second.ratings, hasLength(5));
      expect(second.nextCursor, isNull);
      expect(first.summary!.count, 25);
    });
  });

  test('the store never holds a rating twice for one student and one service', () async {
    final ProviderContainer c = await _as(demoStudentId);
    final DemoServiceRatingsStore store = c.read(demoServiceRatingsProvider.notifier);
    store.rate(serviceId: 'b05', raterId: 'z1', stars: 2);
    store.rate(serviceId: 'b05', raterId: 'z1', stars: 4, body: 'Better the second time.');
    final List<DemoServiceRating> mine =
        c.read(demoServiceRatingsProvider).where((DemoServiceRating r) => r.raterId == 'z1').toList();
    expect(mine, hasLength(1));
    expect(mine.single.stars, 4);
    expect(c.read(ratingSummaryProvider(demoStudentId))!.words, '4.7 from 3 students',
        reason: "a service's ratings never touch a person's");
  });
}
