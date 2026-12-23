// The SERVER build's bell (features/notifications/data/server_notifications.dart, server_notification_words.dart and
// serverpod_notifications.dart), against a stand-in for the generated client's Notifications endpoint (and its
// LookingFor endpoint, for whose post a claim is about): each kind's sentence and destination, both cases of
// "bounty_claim" and the sentence true of both, a subject whose title is gone, no raw kind word or number shown,
// paging (older pages as the student scrolls, a refresh that keeps them, a failed refresh that keeps everything),
// the bell's count from the server, marking one and all read with a refusal put back, the banner for what a refresh
// brings, and the page itself while it loads, when it did not load, empty and full, on a 390-wide phone and in 1024-
// and 1280-wide laptop windows, in a real font. Run with the command in README.md.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lcm/core/backend/backend.dart';
import 'package:lcm/core/backend/server_bookmarks.dart';
import 'package:lcm/core/backend/sign_in_gateway.dart';
import 'package:lcm/core/demo/demo_clock.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/storage/preferences.dart';
import 'package:lcm/core/widgets/toast.dart';
import 'package:lcm/features/admin/data/admin_providers.dart';
import 'package:lcm/features/admin/data/demo_admin_api.dart';
import 'package:lcm/features/auth/data/account.dart';
import 'package:lcm/features/auth/data/server_session.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/bounties/data/server_bounties.dart';
import 'package:lcm/features/businesses/data/my_business_providers.dart';
import 'package:lcm/features/businesses/data/server_services.dart';
import 'package:lcm/features/listings/data/server_listings.dart';
import 'package:lcm/features/messages/data/conversation.dart';
import 'package:lcm/features/messages/data/messages_repository.dart';
import 'package:lcm/features/messages/data/server_chat.dart';
import 'package:lcm/features/notifications/data/app_notification.dart';
import 'package:lcm/features/notifications/data/notifications_repository.dart';
import 'package:lcm/features/notifications/data/rating_notifications.dart';
import 'package:lcm/features/notifications/data/server_notification_words.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';
import 'package:lcm/features/notifications/data/server_notifications.dart';
import 'package:lcm/features/notifications/presentation/notifications_screen.dart';
import 'package:lcm/features/notifications/data/serverpod_notifications.dart';
import 'package:lcm/features/notifications/presentation/notification_banner.dart';
import 'package:lcm/features/settings/data/notification_settings.dart';
import 'package:lcm_client/lcm_client.dart' as api;
import 'package:shared_preferences/shared_preferences.dart';

import '../test/support/dashboard_driver.dart' show useWindow;
import '../test/support/pump_app.dart';
import '../test/support/real_font.dart';
import '../test/support/test_prefs.dart';
import 'connected_fakes.dart';
import 'fakes.dart';
import 'looking_for_fakes.dart';

/// Stands where the network would be: the fake endpoint never reaches it, and says so if it ever did.
class _NoNetwork implements api.EndpointCaller {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('a fake endpoint tried to reach the network: ${invocation.memberName}');
}

/// Serverpod's Notifications endpoint: [all] is every notification of the student's, newest first, served [perPage]
/// at a time with the server's own cursor (the last id of the page). [asked] notes every call, in order.
class _FakeNotifications extends api.EndpointNotifications {
  _FakeNotifications(this.all) : super(_NoNetwork());

  List<api.NotificationView> all;
  int perPage = 30;
  final List<String> asked = <String>[];

  /// The list did not load (the server's "try again later").
  bool down = false;

  /// While set, the list waits for it: what the page says while it waits.
  Completer<void>? hold;

  /// The answers to the two marks.
  api.OutcomeCode markOne = api.OutcomeCode.success;
  api.OutcomeCode markAll = api.OutcomeCode.success;

  @override
  Future<api.NotificationListResult> listMyNotifications({String? cursor, int pageSize = 30}) async {
    asked.add('list ${cursor ?? '-'}');
    final Completer<void>? waiting = hold;
    if (waiting != null) await waiting.future;
    if (down) {
      return api.NotificationListResult(
        outcome: no(api.OutcomeCode.temporary_failure, 'Down'),
        items: <api.NotificationView>[],
        unreadCount: 0,
      );
    }
    final int? before = cursor == null ? null : int.parse(cursor);
    final List<api.NotificationView> rows = <api.NotificationView>[
      for (final api.NotificationView v in all)
        if (before == null || v.id < before) v,
    ];
    final List<api.NotificationView> shown = rows.take(perPage).toList();
    return api.NotificationListResult(
      outcome: ok(),
      items: shown,
      nextCursor: rows.length > shown.length ? '${shown.last.id}' : null,
      unreadCount: all.where((api.NotificationView v) => v.readAt == null).length,
    );
  }

  @override
  Future<api.ActionResult> markNotificationRead(int notificationId) async {
    asked.add('read $notificationId');
    if (markOne != api.OutcomeCode.success) return api.ActionResult(outcome: no(markOne, 'No.'));
    all = <api.NotificationView>[
      for (final api.NotificationView v in all) v.id == notificationId ? v.copyWith(readAt: serverNow) : v,
    ];
    return api.ActionResult(outcome: ok());
  }

  @override
  Future<api.ActionResult> markAllMyNotificationsRead() async {
    asked.add('read all');
    if (markAll != api.OutcomeCode.success) return api.ActionResult(outcome: no(markAll, 'Down'));
    all = <api.NotificationView>[for (final api.NotificationView v in all) v.copyWith(readAt: serverNow)];
    return api.ActionResult(outcome: ok());
  }
}

/// One notification as the server sends it. Made-up usernames and titles.
api.NotificationView _view(
  int id,
  api.NotificationKind kind,
  api.NotificationSubjectKind about,
  int subject, {
  String? title,
  int? actor,
  String? actorName,
  bool read = false,
  int ageMinutes = 0,
  int? chat,
}) =>
    api.NotificationView(
      id: id,
      kind: kind,
      subjectKind: about,
      subjectId: subject,
      subjectTitle: title,
      actorId: actor,
      actorUsername: actorName,
      createdAt: serverNow.subtract(Duration(minutes: ageMinutes + id)),
      readAt: read ? serverNow : null,
      conversationId: chat,
    );

const api.NotificationSubjectKind _listing = api.NotificationSubjectKind.listing;
const api.NotificationSubjectKind _service = api.NotificationSubjectKind.service;
const api.NotificationSubjectKind _post = api.NotificationSubjectKind.looking_for;
const api.NotificationSubjectKind _chat = api.NotificationSubjectKind.conversation;
const api.NotificationSubjectKind _auction = api.NotificationSubjectKind.auction;

/// The app's notification for [v], sent to student 12.
AppNotification _say(api.NotificationView v, {ClaimRole? role}) =>
    notificationFromServer(v, recipientId: '12', role: role);

// ─── A container of the server build ─────────────────────────────────────────

/// The student signed in: id 12. A made-up name.
const Account _me = Account(
  id: '12',
  username: 'student_a',
  tenantId: 'college-1',
  email: 'student.a@example.test',
  major: '',
);

/// A messages store that starts with nothing and never asks the server.
class _Held extends MessagesStore {
  @override
  List<Conversation> build() => const <Conversation>[];
}

Future<ProviderContainer> _container(_FakeNotifications fake, {FakeLookingFor? lookingFor}) async {
  final SharedPreferences prefs = await emptyTestPrefs();
  final ProviderContainer c = ProviderContainer(
    overrides: <Override>[
      sharedPreferencesProvider.overrideWithValue(prefs),
      wallClockProvider.overrideWithValue(() => serverNow.toLocal()),
      demoClockProvider.overrideWithValue(() => serverNow.toLocal()),
      currentAccountProvider.overrideWithValue(_me),
      mealsApiProvider.overrideWithValue(NoMeals()),
      notificationsApiProvider.overrideWithValue(ServerpodNotificationsApi(fake, lookingFor ?? FakeLookingFor())),
      messagesStoreProvider.overrideWith(_Held.new),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

/// Lets everything already queued run (the first fetch starts just after the provider is built).
Future<void> _settle() async {
  for (int i = 0; i < 20; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

/// Keeps the bell's list alive the way the shell watching its count does, and lets the first fetch answer.
Future<void> _watch(ProviderContainer c) async {
  c.listen<int>(unreadNotificationCountProvider, (_, _) {});
  c.listen<List<AppNotification>>(myNotificationsProvider, (_, _) {});
  await _settle();
}

List<String> _ids(ProviderContainer c) => <String>[for (final AppNotification n in c.read(myNotificationsProvider)) n.id];

ServerNotifications _bell(ProviderContainer c) => c.read(serverNotificationsProvider.notifier);

// ─── The app around the page ──────────────────────────────────────────────────

final DateTime _now = serverNow.toLocal();

List<Override> _fakes(_FakeNotifications fake, FakeLookingFor lf) => <Override>[
      signInGatewayProvider.overrideWithValue(FakeGateway(remembered: sara)),
      profileServiceProvider.overrideWithValue(FakeProfiles()),
      listingsApiProvider.overrideWithValue(FakeListings()),
      chatApiProvider.overrideWithValue(FakeChat()),
      mealsApiProvider.overrideWithValue(NoMeals()),
      notificationsApiProvider.overrideWithValue(ServerpodNotificationsApi(fake, lf)),
      servicesApiProvider.overrideWithValue(NoServices()),
      myBusinessApiProvider.overrideWithValue(NoBusiness()),
      bookmarksApiProvider.overrideWithValue(NoBookmarks()),
      lookingForApiProvider.overrideWithValue(NoLookingFor()),
      adminApiProvider.overrideWithValue(
        DemoAdminApi.as(const DemoCaller(role: AccountRole.student, id: '12', username: 'sara_k'), clock: () => _now),
      ),
    ];

/// The screens the page is checked on.
enum _Screen {
  phone390(Size(390, 844)),
  laptop1024(Size(1024, 768)),
  laptop1280(Size(1280, 800));

  const _Screen(this.size);

  final Size size;

  bool get laptop => this != _Screen.phone390;
}

Future<void> _start(WidgetTester tester, _FakeNotifications fake, _Screen screen, {FakeLookingFor? lf}) async {
  await pumpApp(tester, now: _now, overrides: _fakes(fake, lf ?? FakeLookingFor()));
  if (screen.laptop) {
    await useWindow(tester, screen.size);
  } else {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = screen.size * 3;
    tester.view.padding = const FakeViewPadding(top: 47 * 3, bottom: 34 * 3);
    tester.view.viewPadding = tester.view.padding;
    await tester.pumpAndSettle();
  }
}

void _onEachScreen(String description, Future<void> Function(WidgetTester tester, _Screen screen) body) {
  for (final _Screen screen in _Screen.values) {
    testWidgets(
      '${screen.name}: $description',
      (WidgetTester tester) => body(tester, screen),
      variant: TargetPlatformVariant.only(screen.laptop ? TargetPlatform.macOS : TargetPlatform.iOS),
    );
  }
}

/// The address of the page in front (what a browser's address bar shows).
String _at(WidgetTester tester) {
  final GoRouter router = containerOf(tester).read(appRouterProvider);
  return router.routeInformationParser.restoreRouteInformation(router.routerDelegate.currentConfiguration)!.uri
      .toString();
}

Future<void> _open(WidgetTester tester, String address) async {
  unawaited(containerOf(tester).read(appRouterProvider).push(address));
  await tester.pumpAndSettle();
}

/// The number on the bell: on the phone's header, or on the laptop rail's Notifications line. 0 when none shows.
String? _bellNumber(WidgetTester tester, _Screen screen) {
  final Finder holder = screen.laptop
      ? find.byKey(const Key('rail-count-notifications'))
      : find.byKey(const Key('shell-notifications'));
  if (holder.evaluate().isEmpty) return null;
  final Iterable<Text> texts = tester.widgetList<Text>(
    find.descendant(of: holder, matching: find.byType(Text), matchRoot: true),
  );
  for (final Text t in texts) {
    if (t.data != null && RegExp(r'^\d+\+?$').hasMatch(t.data!)) return t.data;
  }
  return null;
}

Finder _keyed(String key) => find.byKey(Key(key), skipOffstage: false);

/// Three notifications for the page: a message (new), a bookmark (new), a review (read).
List<api.NotificationView> _three() => <api.NotificationView>[
      _view(303, api.NotificationKind.message, _chat, 90, title: 'Desk lamp', actor: 31, actorName: 'covy'),
      _view(302, api.NotificationKind.bookmark, _listing, 40, title: 'Desk lamp', actor: 32, actorName: 'dov'),
      _view(301, api.NotificationKind.service_reviewed, _service, 7, title: 'Dorm Room Haircuts', actor: 2,
          actorName: 'staff_one', read: true),
    ];

void main() {
  // A meal notice that opens Home (a meal its claimer released) is GONE to, never pushed: pushing a tab's own address
  // over the Notifications page left two copies of the tabs, and the app stopped answering (2026-12-21).
  testWidgets('phone390: a notice that opens Home goes to the Home tab, and the app still answers', (
    WidgetTester tester,
  ) async {
    final _FakeNotifications fake = _FakeNotifications(<api.NotificationView>[
      _view(1, api.NotificationKind.meal_released, _chat, 77, title: 'Lunch, Tue 15 Dec', actor: 31, actorName: 'covy'),
    ]);
    await _start(tester, fake, _Screen.phone390);
    await _open(tester, RoutePaths.notifications);
    await tester.tap(_keyed('notification-1'));
    await tester.pumpAndSettle();
    expect(_at(tester), RoutePaths.home);
    final List<RouteMatchBase> pages =
        containerOf(tester).read(appRouterProvider).routerDelegate.currentConfiguration.matches;
    expect(pages, hasLength(1), reason: 'only the tabs, nothing over them');
    await tester.tap(find.byKey(const Key('tab-bookmarks')).hitTestable());
    await tester.pumpAndSettle();
    expect(_at(tester), RoutePaths.bookmarks);
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  TestWidgetsFlutterBinding.ensureInitialized();

  test('these tests are compiled as the server build (see README.md for the command)', () {
    expect(usesServer, isTrue);
  });

  group('each kind: the practice copy\'s sentence and destination', () {
    test('a message: who wrote, the chat it is in, and the chat', () {
      final AppNotification n =
          _say(_view(1, api.NotificationKind.message, _chat, 90, title: 'Desk lamp', actor: 31, actorName: 'covy'));
      expect(n.kind, NotificationKind.messages);
      expect(n.title, 'covy');
      expect(n.body, 'Wrote to you about “Desk lamp”');
      expect(n.route, RoutePaths.chat('90'));
      expect(n.conversationId, '90', reason: 'opening that chat reads it, as in the practice copy');
      expect(_say(_view(1, api.NotificationKind.message, _chat, 90, actorName: 'covy')).body, 'Wrote to you');
    });

    test('a bookmark: on a listing or a service, and its page', () {
      final AppNotification listing =
          _say(_view(1, api.NotificationKind.bookmark, _listing, 40, title: 'Desk lamp', actorName: 'dov'));
      expect(listing.kind, NotificationKind.bookmarks);
      expect(listing.title, 'dov bookmarked your listing');
      expect(listing.body, 'Desk lamp');
      expect(listing.route, RoutePaths.listing('40'));
      final AppNotification service =
          _say(_view(1, api.NotificationKind.bookmark, _service, 7, title: 'Dorm Room Haircuts', actorName: 'dov'));
      expect(service.title, 'dov bookmarked your service');
      expect(service.body, 'Dorm Room Haircuts');
      expect(service.route, RoutePaths.service('7'));
      expect(_say(_view(1, api.NotificationKind.bookmark, _listing, 40, actorName: 'dov')).body, goneWords);
    });

    test('a review of a service: staff reviewed it, and its page says what they decided', () {
      final AppNotification n = _say(_view(1, api.NotificationKind.service_reviewed, _service, 7,
          title: 'Dorm Room Haircuts', actorName: 'staff_one'));
      expect(n.kind, NotificationKind.approvals);
      expect(n.title, serviceReviewedTitle);
      expect(n.body, 'Dorm Room Haircuts: open it to see what they decided.');
      expect(n.route, RoutePaths.service('7'));
      expect(n.title, isNot(contains('staff_one')), reason: 'which staff member is not said, as in the practice copy');
    });

    test('a claim: claimed your post, settled theirs with you, or the sentence true of both; the post', () {
      final api.NotificationView claim =
          _view(1, api.NotificationKind.bounty_claim, _post, 5, title: 'Calc tutor', actorName: 'eitan');
      expect(_say(claim, role: ClaimRole.requester).title, 'eitan claimed your Looking For post');
      expect(_say(claim, role: ClaimRole.claimer).title, 'eitan settled their Looking For post with you');
      expect(_say(claim, role: ClaimRole.unknown).title, 'News from eitan on a Looking For post');
      expect(_say(claim).title, 'News from eitan on a Looking For post');
      for (final ClaimRole role in ClaimRole.values) {
        final AppNotification n = _say(claim, role: role);
        expect(n.kind, NotificationKind.lookingFor);
        expect(n.body, 'Calc tutor');
        expect(n.route, RoutePaths.bounty('5'));
      }
    });

    test('a student rated your service: its page with the ratings open', () {
      final AppNotification n =
          _say(_view(1, api.NotificationKind.service_rated, _service, 7, title: 'Dorm Room Haircuts'));
      expect(n.kind, ratingsKind);
      expect(n.title, serviceRatedTitle);
      expect(n.body, 'Dorm Room Haircuts');
      expect(n.route, RoutePaths.serviceRatings('7'));
    });

    test('a student rated you: what for, and the ratings about you', () {
      expect(_say(_view(1, api.NotificationKind.student_rated, _post, 5, title: 'Calc tutor')).body,
          'For “Calc tutor”');
      expect(_say(_view(1, api.NotificationKind.student_rated, _listing, 40, title: 'Desk lamp')).body,
          'For the sale of “Desk lamp”');
      final AppNotification gone = _say(_view(1, api.NotificationKind.student_rated, _listing, 40));
      expect(gone.title, studentRatedTitle);
      expect(gone.body, 'Open it to see the rating.');
      expect(gone.route, RoutePaths.myRatings);
    });

    test('staff removed your rating: of what, and where it was', () {
      final AppNotification service =
          _say(_view(1, api.NotificationKind.rating_removed, _service, 7, title: 'Late Night Deli Run'));
      expect(service.title, ratingRemovedTitle);
      expect(service.body, 'Your rating of Late Night Deli Run');
      expect(service.route, RoutePaths.serviceRatings('7'));
      expect(showsWholeBody(service), isTrue);
      final AppNotification post = _say(_view(1, api.NotificationKind.rating_removed, _post, 5, title: 'Calc tutor'));
      expect(post.body, 'Your rating for “Calc tutor”');
      expect(post.route, RoutePaths.bounty('5'));
      final AppNotification sale = _say(_view(1, api.NotificationKind.rating_removed, _listing, 40, title: 'Lamp'));
      expect(sale.body, 'Your rating for the sale of “Lamp”');
      expect(sale.route, RoutePaths.listing('40'));
      final AppNotification auction = _say(_view(1, api.NotificationKind.rating_removed, _auction, 3));
      expect(auction.body, 'One of your ratings');
      expect(auction.route, isEmpty, reason: 'auctions have no page yet');
    });

    test('the ask to rate: a service with its rating sheet, or the chat about the listing bought with its sheet', () {
      final AppNotification service =
          _say(_view(1, api.NotificationKind.rating_ask, _service, 7, title: 'Fade Street'));
      expect(service.title, 'How was Fade Street?');
      expect(service.body, ratingAskBody);
      expect(service.route, RoutePaths.rateService('7'));
      expect(_say(_view(1, api.NotificationKind.rating_ask, _service, 7)).title, ratingAskNoNameTitle);
      final AppNotification sale =
          _say(_view(1, api.NotificationKind.rating_ask, _listing, 40, title: 'Mini fridge', chat: 9));
      expect(sale.title, '“Mini fridge” was sold to you');
      expect(sale.body, saleAskBody);
      // A sold listing's page is gone; the chat about it opens with the rating sheet up, as in the practice copy.
      expect(sale.route, RoutePaths.chatRateSeller('9', '40'));
      expect(sale.route, '/chats/9?rateSeller=40');
      // Only when the server found no chat (it should not happen) does it fall back to the listing's page.
      expect(_say(_view(1, api.NotificationKind.rating_ask, _listing, 40)).route, RoutePaths.listing('40'));
      expect(_say(_view(1, api.NotificationKind.rating_ask, _listing, 40)).title, 'An item was sold to you');
    });

    test('bidding, not on LCM yet: a plain true sentence, and nothing to open', () {
      final Map<api.NotificationKind, String> titles = <api.NotificationKind, String>{
        api.NotificationKind.outbid: outbidTitle,
        api.NotificationKind.auction_won: auctionWonTitle,
        api.NotificationKind.auction_closed: auctionClosedTitle,
        api.NotificationKind.auction_canceled: auctionCanceledTitle,
      };
      for (final MapEntry<api.NotificationKind, String> e in titles.entries) {
        final AppNotification n = _say(_view(1, e.key, _auction, 3, title: 'Graphing calculator', actorName: 'covy'));
        expect(n.title, e.value);
        expect(n.body, 'Graphing calculator');
        expect(n.route, isEmpty);
      }
    });

    test('no kind word, no number, no blank line, in any kind about anything, with or without a title', () {
      for (final api.NotificationKind kind in api.NotificationKind.values) {
        for (final api.NotificationSubjectKind about in api.NotificationSubjectKind.values) {
          for (final String? title in <String?>[null, 'Desk lamp']) {
            for (final ClaimRole role in ClaimRole.values) {
              final AppNotification n =
                  _say(_view(8642, kind, about, 9753, title: title, actor: 31, actorName: 'covy'), role: role);
              for (final String line in <String>[n.title, n.body]) {
                expect(line.trim(), isNotEmpty, reason: '${kind.name} about ${about.name}');
                expect(line, isNot(matches(RegExp(r'[a-z]+_[a-z]+'))), reason: '${kind.name}: "$line"');
                expect(line, isNot(contains(kind.name == 'outbid' ? 'outbid' : '\u0000')));
                expect(line, isNot(contains('9753')));
                expect(line, isNot(contains('8642')));
                expect(line, isNot(contains('null')));
              }
              expect(n.id, '8642');
              expect(n.read, isFalse);
            }
          }
        }
      }
    });
  });

  group('the list', () {
    test('the first page, newest first; older pages on request; the count is the server\'s', () async {
      final _FakeNotifications fake = _FakeNotifications(<api.NotificationView>[
        for (int id = 8; id >= 1; id--) _view(id, api.NotificationKind.bookmark, _listing, 40, title: 'Lamp', read: id < 3),
      ])
        ..perPage = 3;
      final ProviderContainer c = await _container(fake);
      await _watch(c);
      expect(_ids(c), <String>['8', '7', '6']);
      expect(c.read(unreadNotificationCountProvider), 6, reason: 'the server counts unread rows not fetched yet');
      expect(c.read(serverNotificationsProvider).nextCursor, '6');

      await _bell(c).loadMore();
      expect(_ids(c), <String>['8', '7', '6', '5', '4', '3']);
      await _bell(c).loadMore();
      expect(_ids(c), <String>['8', '7', '6', '5', '4', '3', '2', '1']);
      expect(c.read(serverNotificationsProvider).nextCursor, isNull);
      expect(fake.asked, <String>['list -', 'list 6', 'list 3']);
    });

    test('a refresh fetches the first page and keeps the older pages under it', () async {
      final _FakeNotifications fake = _FakeNotifications(<api.NotificationView>[
        for (int id = 5; id >= 1; id--) _view(id, api.NotificationKind.bookmark, _listing, 40, title: 'Lamp'),
      ])
        ..perPage = 2;
      final ProviderContainer c = await _container(fake);
      await _watch(c);
      await _bell(c).loadMore();
      expect(_ids(c), <String>['5', '4', '3', '2']);
      fake.all = <api.NotificationView>[
        _view(6, api.NotificationKind.bookmark, _listing, 40, title: 'Lamp'),
        ...fake.all,
      ];
      await _bell(c).refresh();
      expect(_ids(c), <String>['6', '5', '4', '3', '2'], reason: 'the new first page is 6 and 5; 4, 3 and 2 stay');
      expect(c.read(serverNotificationsProvider).nextCursor, '2', reason: 'the older pages held go on from 2');
      expect(c.read(unreadNotificationCountProvider), 6);
    });

    test('a refresh that fails keeps the list and the count; the next one that comes replaces them', () async {
      final _FakeNotifications fake = _FakeNotifications(_three());
      final ProviderContainer c = await _container(fake);
      await _watch(c);
      expect(_ids(c), <String>['303', '302', '301']);
      fake.down = true;
      await _bell(c).refresh();
      expect(_ids(c), <String>['303', '302', '301']);
      expect(c.read(unreadNotificationCountProvider), 2);
      expect(c.read(serverNotificationsProvider).failure, isNotNull);
      fake.down = false;
      fake.all = <api.NotificationView>[fake.all.first];
      await _bell(c).refresh();
      expect(_ids(c), <String>['303'], reason: 'with no older pages, the first page is every row there is');
      expect(c.read(serverNotificationsProvider).failure, isNull);
    });

    test('nobody signed in: nothing asked, nothing shown', () async {
      final _FakeNotifications fake = _FakeNotifications(_three());
      final SharedPreferences prefs = await emptyTestPrefs();
      final ProviderContainer c = ProviderContainer(
        overrides: <Override>[
          sharedPreferencesProvider.overrideWithValue(prefs),
          currentAccountProvider.overrideWithValue(null),
          mealsApiProvider.overrideWithValue(NoMeals()),
          notificationsApiProvider.overrideWithValue(ServerpodNotificationsApi(fake, FakeLookingFor())),
        ],
      );
      addTearDown(c.dispose);
      await _watch(c);
      expect(c.read(myNotificationsProvider), isEmpty);
      expect(c.read(unreadNotificationCountProvider), 0);
      expect(fake.asked, isEmpty);
    });
  });

  group('a claim: whose post it is', () {
    List<api.NotificationView> claims() => <api.NotificationView>[
          _view(12, api.NotificationKind.bounty_claim, _post, 5, title: 'Calc tutor', actor: 31, actorName: 'eitan'),
          _view(11, api.NotificationKind.bounty_claim, _post, 8, title: 'Ride to Newark', actor: 40, actorName: 'dov'),
        ];

    test('the student\'s own post was claimed; another\'s was settled with them', () async {
      final FakeLookingFor lf = FakeLookingFor()..mine = <api.RequestCard>[requestCard(5, 'Calc tutor', requester: 12)];
      final _FakeNotifications fake = _FakeNotifications(claims());
      final ProviderContainer c = await _container(fake, lookingFor: lf);
      await _watch(c);
      final List<AppNotification> notes = c.read(myNotificationsProvider);
      expect(notes[0].title, 'eitan claimed your Looking For post');
      expect(notes[1].title, 'dov settled their Looking For post with you');
      expect(lf.asked, <String>['mine']);

      // Nothing new: the posts are not asked for again.
      await _bell(c).refresh();
      expect(lf.asked, <String>['mine']);

      // A new claim on a post made since: asked again, and it is the student's.
      lf.mine = <api.RequestCard>[...lf.mine, requestCard(9, 'Mini fridge', requester: 12)];
      fake.all = <api.NotificationView>[
        _view(13, api.NotificationKind.bounty_claim, _post, 9, title: 'Mini fridge', actor: 33, actorName: 'yoni'),
        ...fake.all,
      ];
      await _bell(c).refresh();
      expect(lf.asked, <String>['mine', 'mine']);
      expect(c.read(myNotificationsProvider).first.title, 'yoni claimed your Looking For post');
    });

    test('while the student\'s posts did not load, the sentence true of both', () async {
      final FakeLookingFor lf = FakeLookingFor()..mineDown = true;
      final ProviderContainer c = await _container(_FakeNotifications(claims()), lookingFor: lf);
      await _watch(c);
      expect(
        <String>[for (final AppNotification n in c.read(myNotificationsProvider)) n.title],
        <String>['News from eitan on a Looking For post', 'News from dov on a Looking For post'],
      );
    });
  });

  group('marking read', () {
    test('one: read and counted at once, then on the server', () async {
      final _FakeNotifications fake = _FakeNotifications(_three());
      final ProviderContainer c = await _container(fake);
      await _watch(c);
      final Future<Outcome> marking = _bell(c).markRead('302');
      expect(c.read(myNotificationsProvider)[1].read, isTrue);
      expect(c.read(unreadNotificationCountProvider), 1);
      expect(await marking, isA<Succeeded>());
      expect(fake.asked.last, 'read 302');
      await _bell(c).refresh();
      expect(c.read(unreadNotificationCountProvider), 1);
      expect(c.read(myNotificationsProvider)[1].read, isTrue);
    });

    test('one, refused: put back as it was', () async {
      final _FakeNotifications fake = _FakeNotifications(_three())..markOne = api.OutcomeCode.temporary_failure;
      final ProviderContainer c = await _container(fake);
      await _watch(c);
      final Future<Outcome> marking = _bell(c).markRead('303');
      expect(c.read(myNotificationsProvider).first.read, isTrue);
      expect(c.read(unreadNotificationCountProvider), 1);
      expect(await marking, isA<Failed>());
      expect(c.read(myNotificationsProvider).first.read, isFalse);
      expect(c.read(unreadNotificationCountProvider), 2);
    });

    test('a read one, or one not held, asks nothing', () async {
      final _FakeNotifications fake = _FakeNotifications(_three());
      final ProviderContainer c = await _container(fake);
      await _watch(c);
      await _bell(c).markRead('301');
      await _bell(c).markRead('999');
      expect(fake.asked, <String>['list -']);
    });

    test('all: read and the count 0 at once, then on the server; refused: every one put back', () async {
      final _FakeNotifications fake = _FakeNotifications(_three())..markAll = api.OutcomeCode.temporary_failure;
      final ProviderContainer c = await _container(fake);
      await _watch(c);
      final Future<Outcome> marking = _bell(c).markAllRead();
      expect(c.read(myNotificationsProvider).every((AppNotification n) => n.read), isTrue);
      expect(c.read(unreadNotificationCountProvider), 0);
      expect(await marking, isA<Failed>());
      expect(<bool>[for (final AppNotification n in c.read(myNotificationsProvider)) n.read], <bool>[false, false, true]);
      expect(c.read(unreadNotificationCountProvider), 2);

      fake.markAll = api.OutcomeCode.success;
      expect(await _bell(c).markAllRead(), isA<Succeeded>());
      expect(c.read(unreadNotificationCountProvider), 0);
      await _bell(c).refresh();
      expect(c.read(unreadNotificationCountProvider), 0);
      expect(fake.asked.where((String a) => a == 'read all'), hasLength(2));
    });
  });

  group('the banner', () {
    test('not for what the first fetch finds; the newest new one a refresh brings, one card', () async {
      final _FakeNotifications fake = _FakeNotifications(_three());
      final ProviderContainer c = await _container(fake);
      await _watch(c);
      expect(c.read(notificationBannerProvider), isNull, reason: 'the history is not news');
      fake.all = <api.NotificationView>[
        _view(305, api.NotificationKind.bookmark, _service, 7, title: 'Dorm Room Haircuts', actorName: 'dov'),
        _view(304, api.NotificationKind.message, _chat, 91, title: 'Mini fridge', actorName: 'yoni'),
        ...fake.all,
      ];
      await _bell(c).refresh();
      final AppNotification? card = c.read(notificationBannerProvider);
      expect(card?.id, '305');
      expect(card?.title, 'dov bookmarked your service');
      expect(card?.recipientId, '12', reason: 'the banner shows only the student signed in their own');
    });

    test('not for a kind switched off, nor for a message in the chat on screen, nor for one already read', () async {
      final _FakeNotifications fake = _FakeNotifications(_three());
      final ProviderContainer c = await _container(fake);
      await _watch(c);
      c.read(notificationSwitchProvider(NotificationKind.bookmarks).notifier).set(on: false);
      fake.all = <api.NotificationView>[
        _view(305, api.NotificationKind.bookmark, _service, 7, title: 'Dorm Room Haircuts', actorName: 'dov'),
        ...fake.all,
      ];
      await _bell(c).refresh();
      expect(c.read(notificationBannerProvider), isNull);

      c.read(messagesStoreProvider.notifier).viewing = '91';
      fake.all = <api.NotificationView>[
        _view(306, api.NotificationKind.message, _chat, 91, title: 'Mini fridge', actorName: 'yoni'),
        ...fake.all,
      ];
      await _bell(c).refresh();
      expect(c.read(notificationBannerProvider), isNull);

      fake.all = <api.NotificationView>[
        _view(307, api.NotificationKind.message, _chat, 92, title: 'Lamp', actorName: 'yoni', read: true),
        ...fake.all,
      ];
      await _bell(c).refresh();
      expect(c.read(notificationBannerProvider), isNull);

      c.read(messagesStoreProvider.notifier).viewing = null;
      fake.all = <api.NotificationView>[
        _view(308, api.NotificationKind.message, _chat, 92, title: 'Lamp', actorName: 'yoni'),
        ...fake.all,
      ];
      await _bell(c).refresh();
      expect(c.read(notificationBannerProvider)?.title, 'yoni');
      expect(c.read(notificationBannerProvider)?.body, 'Wrote to you about “Lamp”');
    });
  });

  group('the page', () {
    setUpAll(loadRealFontOnPhone);

    _onEachScreen('opens on the server\'s list, with the bell\'s count from the server', (tester, screen) async {
      final _FakeNotifications fake = _FakeNotifications(_three());
      await _start(tester, fake, screen);
      expect(_bellNumber(tester, screen), '2');
      await _open(tester, RoutePaths.notifications);
      expect(find.byKey(const Key('notifications-not-connected')), findsNothing);
      expect(find.text('covy'), findsOneWidget);
      expect(find.text('Wrote to you about “Desk lamp”'), findsOneWidget);
      expect(find.text('dov bookmarked your listing'), findsOneWidget);
      expect(find.text(serviceReviewedTitle), findsOneWidget);
      expect(find.text('Dorm Room Haircuts: open it to see what they decided.'), findsOneWidget);
      expect(find.byKey(const Key('notifications-read-all')), findsOneWidget);
      expect(fake.asked.where((String a) => a == 'list -').length, greaterThanOrEqualTo(2),
          reason: 'asked when the student signed in, and again when the list opened');
    });

    _onEachScreen('opening one marks it read and goes where it leads; the count drops', (tester, screen) async {
      final _FakeNotifications fake = _FakeNotifications(_three());
      await _start(tester, fake, screen);
      await _open(tester, RoutePaths.notifications);
      await tester.tap(_keyed('notification-302'));
      await tester.pumpAndSettle();
      expect(_at(tester), RoutePaths.listing('40'));
      expect(fake.asked, contains('read 302'));
      expect(containerOf(tester).read(unreadNotificationCountProvider), 1);
    });

    _onEachScreen('mark all as read: the count goes; refused, it comes back and a toast says so', (tester, screen) async {
      final _FakeNotifications fake = _FakeNotifications(_three())..markAll = api.OutcomeCode.temporary_failure;
      await _start(tester, fake, screen);
      await _open(tester, RoutePaths.notifications);
      await tester.tap(_keyed('notifications-read-all'));
      await tester.pumpAndSettle();
      expect(find.text('Not marked as read. LCM did not answer. Try again in a moment.'), findsOneWidget);
      expect(_bellNumber(tester, screen), screen.laptop ? '2' : null,
          reason: 'the phone\'s header is under the page; the laptop rail shows the count put back');
      expect(containerOf(tester).read(unreadNotificationCountProvider), 2);
      await tester.pump(toastMinimum);
      await tester.pumpAndSettle();

      fake.markAll = api.OutcomeCode.success;
      await tester.tap(_keyed('notifications-read-all'));
      await tester.pumpAndSettle();
      expect(containerOf(tester).read(unreadNotificationCountProvider), 0);
      expect(find.text('Not marked as read. LCM did not answer. Try again in a moment.'), findsNothing);
    });

    _onEachScreen('a notification about an auction opens nothing', (tester, screen) async {
      final _FakeNotifications fake = _FakeNotifications(<api.NotificationView>[
        _view(401, api.NotificationKind.auction_won, _auction, 3, title: 'Graphing calculator'),
      ]);
      await _start(tester, fake, screen);
      await _open(tester, RoutePaths.notifications);
      await tester.tap(_keyed('notification-401'));
      await tester.pumpAndSettle();
      expect(_at(tester), RoutePaths.notifications);
      expect(fake.asked, contains('read 401'));
    });

    _onEachScreen('while the first answer is on its way, then when it did not come, then Try again', (
      tester,
      screen,
    ) async {
      final _FakeNotifications fake = _FakeNotifications(_three())
        ..hold = Completer<void>()
        ..down = true;
      await _start(tester, fake, screen);
      await _open(tester, RoutePaths.notifications);
      expect(find.byKey(const Key('notifications-loading')), findsOneWidget);
      expect(find.text('Loading your notifications…'), findsOneWidget);
      fake.hold!.complete();
      fake.hold = null;
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('notifications-failed')), findsOneWidget);
      expect(find.text('Notifications did not load'), findsOneWidget);
      fake.down = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('notifications-failed')), findsNothing);
      expect(find.text('dov bookmarked your listing'), findsOneWidget);
      expect(_bellNumber(tester, screen), screen.laptop ? '2' : null);
    });

    _onEachScreen('nothing yet: the calm empty page', (tester, screen) async {
      await _start(tester, _FakeNotifications(<api.NotificationView>[]), screen);
      expect(_bellNumber(tester, screen), isNull);
      await _open(tester, RoutePaths.notifications);
      expect(find.byKey(const Key('notifications-empty')), findsOneWidget);
      expect(find.byKey(const Key('notifications-read-all')), findsNothing);
    });

    _onEachScreen('older pages come as the student scrolls to the end', (tester, screen) async {
      final _FakeNotifications fake = _FakeNotifications(<api.NotificationView>[
        for (int id = 30; id >= 1; id--)
          _view(id, api.NotificationKind.bookmark, _listing, 40, title: 'Desk lamp number $id', actorName: 'dov',
              read: true),
      ])
        ..perPage = 10;
      await _start(tester, fake, screen);
      await _open(tester, RoutePaths.notifications);
      for (int i = 0; i < 6 && containerOf(tester).read(serverNotificationsProvider).nextCursor != null; i++) {
        await tester.drag(find.byType(Scrollable).last, const Offset(0, -2000));
        await tester.pumpAndSettle();
      }
      expect(containerOf(tester).read(myNotificationsProvider), hasLength(30));
      expect(_keyed('notification-1'), findsOneWidget);
      expect(fake.asked, containsAll(<String>['list 21', 'list 11']));
      expect(find.byKey(const Key('notifications-loading-more')), findsNothing);
    });

    // Browser run of 2026-12-17: with the list open, a new notice raised the bell's count, but the list stayed.
    _onEachScreen('the open list takes a new notice when it arrives, with the bell', (tester, screen) async {
      final _FakeNotifications fake = _FakeNotifications(_three());
      await _start(tester, fake, screen);
      await _open(tester, RoutePaths.notifications);
      expect(find.text(serviceRatedTitle), findsNothing);
      fake.all = <api.NotificationView>[
        _view(310, api.NotificationKind.service_rated, _service, 7, title: 'Dorm Room Haircuts'),
        ...fake.all,
      ];
      await tester.pump(notificationsRefreshEvery);
      await tester.pumpAndSettle();
      expect(containerOf(tester).read(unreadNotificationCountProvider), 3, reason: 'the bell');
      expect(find.descendant(of: find.byType(NotificationsScreen), matching: find.text(serviceRatedTitle)),
          findsOneWidget, reason: 'the new notice is in the open list');
      await tester.pump(bannerStay);
      await tester.pumpAndSettle();
    });

    _onEachScreen('what a refresh brings raises the card; opening it marks it read and goes there', (
      tester,
      screen,
    ) async {
      final _FakeNotifications fake = _FakeNotifications(_three());
      await _start(tester, fake, screen);
      fake.all = <api.NotificationView>[
        _view(310, api.NotificationKind.service_rated, _service, 7, title: 'Dorm Room Haircuts'),
        ...fake.all,
      ];
      await containerOf(tester).read(serverNotificationsProvider.notifier).refresh();
      await tester.pumpAndSettle();
      expect(find.text(serviceRatedTitle), findsOneWidget);
      expect(_bellNumber(tester, screen), '3');
      await tester.tap(find.byKey(const Key('notification-banner')));
      await tester.pumpAndSettle();
      expect(_at(tester), RoutePaths.serviceRatings('7'));
      expect(fake.asked, contains('read 310'));
      expect(containerOf(tester).read(unreadNotificationCountProvider), 2);
      await tester.pump(bannerStay);
      await tester.pumpAndSettle();
    });
  });
}
