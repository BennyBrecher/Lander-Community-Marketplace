// Hefker meals in the SERVER build, against fakes (README.md in this folder): the meals interface filled in over
// Serverpod's Meals endpoint (ids, days, people, the server's own "now", a give tried again with the same request
// ID), Home's "Meals today" row and the pass on the server's answers (the pass's clock is the SERVER's, not the
// phone's), the server's status line drawn in the chat and kept out of "You: ..." in Chat Archives, a chat about a
// meal, and the three notices about meals in the practice copy's words.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/backend.dart';
import 'package:lcm/core/backend/server_bookmarks.dart';
import 'package:lcm/core/backend/sign_in_gateway.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:go_router/go_router.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/storage/preferences.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/corkboard/board_desk.dart' show ClosesOnEscape;
import 'package:lcm/features/auth/data/server_session.dart';
import 'package:lcm/features/bounties/data/server_bounties.dart';
import 'package:lcm/features/businesses/data/my_business_providers.dart';
import 'package:lcm/features/businesses/data/server_services.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/server_listings.dart';
import 'package:lcm/features/listings/meals/data/college_time.dart';
import 'package:lcm/features/listings/meals/data/meal.dart';
import 'package:lcm/features/listings/meals/data/meal_words.dart';
import 'package:lcm/features/listings/meals/data/meals_api.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';
import 'package:lcm/features/listings/meals/data/serverpod_meals.dart';
import 'package:lcm/features/listings/meals/presentation/meal_pass_screen.dart';
import 'package:lcm/features/listings/meals/presentation/meal_pass_ticket.dart';
import 'package:lcm/features/listings/presentation/home_screen.dart';
import 'package:lcm/features/messages/data/chat_message.dart';
import 'package:lcm/features/messages/data/conversation.dart';
import 'package:lcm/features/messages/data/server_chat.dart';
import 'package:lcm/features/messages/data/serverpod_chat_api.dart';
import 'package:lcm/features/messages/presentation/conversation_screen.dart';
import 'package:lcm/features/notifications/data/app_notification.dart';
import 'package:lcm/features/notifications/data/server_notification_words.dart';
import 'package:lcm/features/notifications/data/server_notifications.dart';
import 'package:lcm/features/notifications/presentation/notifications_screen.dart';
import 'package:lcm/features/settings/data/notification_settings.dart';
import 'package:lcm_client/lcm_client.dart' as api;

import '../test/support/pump_app.dart';
import '../test/support/real_font.dart';
import '../test/support/test_prefs.dart';
import 'connected_fakes.dart';
import 'fakes.dart';

Finder keyed(String key) => find.byKey(Key(key), skipOffstage: false);

/// Finds [words] as a reader sees them: a space a line never breaks at (which keeps a time or a name on one line) is
/// a space.
Finder said(String words) => find.byWidgetPredicate(
      (Widget w) => w is Text && (w.data ?? '').replaceAll('\u00A0', ' ') == words,
      description: 'the words "$words"',
    );

/// Stands where the network would be: the fake endpoints never reach it, and say so if they ever did.
class _NoNetwork implements api.EndpointCaller {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('a fake endpoint tried to reach the network: ${invocation.memberName}');
}

api.Outcome _ok() => api.Outcome(code: api.OutcomeCode.success);

api.Outcome _refusal(String reason) => api.Outcome(code: api.OutcomeCode.forbidden, reason: reason);

/// Tuesday 15 December 2026 at [hour]:[minute] on the college's clock (New York), as the server sends moments.
DateTime at(int hour, [int minute = 0, int second = 0]) => collegeInstant(2026, 12, 15, hour, minute, second);

const String _tuesday = '2026-12-15';

/// The student signed in (sara_k, id 12) and another one (covy, id 31).
const int _me = 12;
const int _covy = 31;

/// Serverpod's Meals endpoint, as far as the app can tell: a small pretend server for one college's Tuesday, with a
/// clock the test sets. It keeps every meal whole and answers each call with what student 12 may see, as the real
/// one does. It notes what it was asked.
class _Meals extends api.EndpointMeals {
  _Meals(this.now) : super(_NoNetwork());

  /// The server's clock.
  DateTime now;
  final List<String> asked = <String>[];
  final List<String> requestIds = <String>[];
  final Map<int, api.MealOfferView> rows = <int, api.MealOfferView>{};
  final Map<String, int> _givenBy = <String, int>{};
  int _nextId = 900;
  int _nextChat = 500;

  /// Set to make the next call throw this (a request that never got an answer).
  Object? failNext;

  /// Set to make the next write answer this refusal.
  String? refuseNext;

  /// Puts a meal on the "server".
  void put({
    required int id,
    api.MealType type = api.MealType.lunch,
    int giver = _covy,
    String giverName = 'covy',
    int? claimer,
    String? claimerName,
    DateTime? claimedAt,
    int? conversation,
    DateTime? postedAt,
  }) =>
      rows[id] = api.MealOfferView(
        id: id,
        type: type,
        day: _tuesday,
        giverId: giver,
        giverUsername: giverName,
        postedAt: postedAt ?? at(10, 45),
        releaseAt: type == api.MealType.lunch ? at(16, 30) : at(22, 30),
        state: api.MealOfferState.open,
        claimerId: claimer,
        claimerUsername: claimerName,
        claimedAt: claimedAt,
        conversationId: conversation,
      );

  /// [row] as student 12 sees it now: its state by the clock, and who holds it only when 12 is one of the two.
  api.MealOfferView _seen(api.MealOfferView row) {
    final bool party = row.giverId == _me || row.claimerId == _me;
    final api.MealOfferState state = row.state == api.MealOfferState.withdrawn
        ? api.MealOfferState.withdrawn
        : !now.isBefore(row.releaseAt)
            ? api.MealOfferState.over
            : (row.claimerId == null ? api.MealOfferState.open : api.MealOfferState.claimed);
    return api.MealOfferView(
      id: row.id,
      type: row.type,
      day: row.day,
      giverId: row.giverId,
      giverUsername: row.giverUsername,
      postedAt: row.postedAt,
      releaseAt: row.releaseAt,
      state: state,
      claimerId: party ? row.claimerId : null,
      claimerUsername: party ? row.claimerUsername : null,
      claimedAt: party ? row.claimedAt : null,
      conversationId: party ? row.conversationId : null,
    );
  }

  void _maybeFail() {
    final Object? failure = failNext;
    failNext = null;
    if (failure != null) throw failure;
  }

  api.MealOfferResult? _maybeRefuse() {
    final String? reason = refuseNext;
    refuseNext = null;
    return reason == null ? null : api.MealOfferResult(outcome: _refusal(reason), now: now);
  }

  @override
  Future<api.MealsTodayResult> getMealsToday() async {
    asked.add('today');
    _maybeFail();
    final List<api.MealOfferView> seen = <api.MealOfferView>[for (final api.MealOfferView r in rows.values) _seen(r)];
    return api.MealsTodayResult(
      outcome: _ok(),
      now: now,
      day: _tuesday,
      periods: <api.MealPeriodView>[
        api.MealPeriodView(type: api.MealType.lunch, releaseAt: at(16, 30), open: now.isBefore(at(16, 30))),
        api.MealPeriodView(type: api.MealType.dinner, releaseAt: at(22, 30), open: now.isBefore(at(22, 30))),
      ],
      offers: <api.MealOfferView>[
        for (final api.MealOfferView r in seen)
          if (r.giverId != _me && r.state == api.MealOfferState.open) r,
      ],
      myOffers: <api.MealOfferView>[
        for (final api.MealOfferView r in seen)
          if (r.giverId == _me) r,
      ],
      myClaims: <api.MealOfferView>[
        for (final api.MealOfferView r in seen)
          if (r.claimerId == _me) r,
      ],
      // The next meal time still ahead, as the server works it out: today's, or after dinner Wednesday's lunch.
      nextMealType: now.isBefore(at(16, 30))
          ? api.MealType.lunch
          : now.isBefore(at(22, 30))
              ? api.MealType.dinner
              : api.MealType.lunch,
      nextMealDay: now.isBefore(at(22, 30)) ? _tuesday : '2026-12-16',
    );
  }

  @override
  Future<api.MealOfferResult> offerMeal(api.MealType type, String requestId, {int? dishId}) async {
    asked.add('offer ${type.name}');
    requestIds.add(requestId);
    // A repeated request ID gets the first answer, whether or not that answer ever arrived.
    final int id = _givenBy.putIfAbsent(requestId, () {
      final int made = _nextId++;
      put(id: made, type: type, giver: _me, giverName: 'sara_k', postedAt: now);
      return made;
    });
    _maybeFail();
    return _maybeRefuse() ?? api.MealOfferResult(outcome: _ok(), now: now, offer: _seen(rows[id]!));
  }

  @override
  Future<api.MealOfferResult> withdrawMeal(int offerId) async {
    asked.add('withdraw $offerId');
    _maybeFail();
    final api.MealOfferResult? refused = _maybeRefuse();
    if (refused != null) return refused;
    rows[offerId] = rows[offerId]!.copyWith(state: api.MealOfferState.withdrawn);
    return api.MealOfferResult(outcome: _ok(), now: now, offer: _seen(rows[offerId]!));
  }

  @override
  Future<api.MealOfferResult> claimMeal(int offerId) async {
    asked.add('claim $offerId');
    _maybeFail();
    final api.MealOfferResult? refused = _maybeRefuse();
    if (refused != null) return refused;
    final api.MealOfferView row = rows[offerId]!;
    rows[offerId] = api.MealOfferView(
      id: row.id,
      type: row.type,
      day: row.day,
      giverId: row.giverId,
      giverUsername: row.giverUsername,
      postedAt: row.postedAt,
      releaseAt: row.releaseAt,
      state: row.state,
      claimerId: _me,
      claimerUsername: 'sara_k',
      claimedAt: now,
      conversationId: row.conversationId ?? _nextChat++,
    );
    return api.MealOfferResult(outcome: _ok(), now: now, offer: _seen(rows[offerId]!));
  }

  @override
  Future<api.MealOfferResult> releaseMeal(int offerId) async {
    asked.add('release $offerId');
    _maybeFail();
    final api.MealOfferResult? refused = _maybeRefuse();
    if (refused != null) return refused;
    final api.MealOfferView row = rows[offerId]!;
    put(id: row.id, type: row.type, giver: row.giverId, giverName: row.giverUsername, postedAt: row.postedAt);
    return api.MealOfferResult(outcome: _ok(), now: now, offer: _seen(rows[offerId]!));
  }

  @override
  Future<api.MealPassResult> getMealPass(int offerId) async {
    asked.add('pass $offerId');
    _maybeFail();
    final api.MealOfferView? row = rows[offerId];
    final bool party = row != null && (row.giverId == _me || row.claimerId == _me);
    if (row == null || !party || row.claimerId == null) {
      return api.MealPassResult(outcome: _refusal('This meal pass is not yours to open.'), now: now);
    }
    return api.MealPassResult(
      outcome: _ok(),
      now: now,
      pass: api.MealPassView(
        offerId: row.id,
        giverId: row.giverId,
        giverUsername: row.giverUsername,
        receiverId: row.claimerId!,
        receiverUsername: row.claimerUsername!,
        type: row.type,
        day: row.day,
        claimedAt: row.claimedAt!,
        goodUntil: row.releaseAt,
      ),
    );
  }
}

/// The bell's list for sara: one notice, covy released her lunch 77, carrying the meal as the server shows it NOW
/// (as the real list does), so its second line says where the meal stands.
class _MealNotices implements NotificationsApi {
  _MealNotices(this.meals);

  final _Meals meals;

  @override
  Future<NotificationsPage> page({String? cursor}) async => NotificationsPage.page(<api.NotificationView>[
        _notice(
          api.NotificationKind.meal_released,
          api.NotificationSubjectKind.conversation,
          500,
          title: 'Lunch, Tue 15 Dec',
          meal: meals._seen(meals.rows[77]!),
        ),
      ], unread: 1);

  @override
  Future<Outcome> markRead(int id) async => const Succeeded();

  @override
  Future<Outcome> markAllRead() async => const Succeeded();

  @override
  Future<List<api.NotificationKind>?> kindsOff() async => const <api.NotificationKind>[];

  @override
  Future<Outcome> setSwitch(api.NotificationKind kind, {required bool on}) async => const Succeeded();
}

/// Serverpod's Chat endpoint, for the translation of what it sends: one page of conversations and of messages.
class _ChatEndpoint extends api.EndpointChat {
  _ChatEndpoint() : super(_NoNetwork());

  List<api.ConversationView> conversations = <api.ConversationView>[];
  List<api.MessageView> messages = <api.MessageView>[];
  final List<String> asked = <String>[];

  @override
  Future<api.ConversationListResult> listMyConversations({String? cursor, required int pageSize}) async =>
      api.ConversationListResult(outcome: _ok(), items: conversations);

  @override
  Future<api.MessagesResult> getMessages(
    int conversationId, {
    String? cursor,
    int? afterMessageId,
    required int pageSize,
  }) async =>
      api.MessagesResult(outcome: _ok(), messages: messages);

  @override
  Future<api.StartConversationResult> startConversation(
    api.ConversationContextKind contextKind,
    int contextId,
    String text,
    String requestId,
  ) async {
    asked.add('start ${contextKind.name}');
    return api.StartConversationResult(outcome: _ok());
  }
}

/// The generated client, with only its Chat endpoint standing.
class _Client implements api.Client {
  _Client(this.chat);

  @override
  final api.EndpointChat chat;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('the fake client was asked for more than chat: ${invocation.memberName}');
}

/// The meal chat between covy and sara, as the app's own chat interface would hand it over: opened by LCM's status
/// line (its sender is sara, whose claim it reports; nobody typed it).
const ChatSubject _mealSubject = ChatSubject(
  kind: ChatSubjectKind.other,
  id: '77',
  title: 'Lunch, Tue 15 Dec',
  route: '/meal/77',
  label: 'Meal',
  icon: AppIcons.mealPass,
);

const String _claimedWords = "covy gave Tuesday's lunch to sara_k. Claimed 12:00 PM.";

/// The fake chat, counting how often its list of conversations is read.
class _CountingChat extends FakeChat {
  int listed = 0;

  @override
  Future<List<ChatSummary>?> conversations() {
    listed += 1;
    return super.conversations();
  }
}

_CountingChat _chatWithStatusLine() => _CountingChat()
  ..list = <ChatSummary>[
    ChatSummary(
      id: '500',
      peerId: '31',
      peerName: 'covy',
      subject: _mealSubject,
      lastAt: at(12),
      lastText: _claimedWords,
      lastSenderId: '12',
      lastIsStatusLine: true,
      unread: 0,
      pinned: false,
    ),
  ]
  ..saved['500'] = <ChatMessage>[
    ChatMessage(id: '1', senderId: '12', text: _claimedWords, at: at(12), statusLine: true),
    ChatMessage(id: '2', senderId: '31', text: 'Enjoy it!', at: at(12, 1)),
  ];

List<Override> _fakes(_Meals meals, {FakeChat? chat, NotificationsApi? notifications}) => <Override>[
      signInGatewayProvider.overrideWithValue(FakeGateway(remembered: sara)),
      profileServiceProvider.overrideWithValue(FakeProfiles()),
      listingsApiProvider.overrideWithValue(FakeListings(<Listing>[lamp()])),
      chatApiProvider.overrideWithValue(chat ?? FakeChat()),
      notificationsApiProvider.overrideWithValue(notifications ?? NoNotifications()),
      servicesApiProvider.overrideWithValue(NoServices()),
      myBusinessApiProvider.overrideWithValue(NoBusiness()),
      bookmarksApiProvider.overrideWithValue(NoBookmarks()),
      lookingForApiProvider.overrideWithValue(NoLookingFor()),
      // The real translation, over the pretend Meals endpoint.
      mealsApiProvider.overrideWithValue(ServerpodMealsApi(meals)),
    ];

/// The screens the pages are tried on.
typedef _Screen = ({String name, Size size, bool laptop});

const _Screen _phone = (name: 'phone 393 x 852', size: Size(393, 852), laptop: false);
const _Screen _narrowPhone = (name: 'phone 375 x 812', size: Size(375, 812), laptop: false);
const _Screen _laptop = (name: 'laptop 1280 x 800', size: Size(1280, 800), laptop: true);

void _onEach(List<_Screen> screens, String description, Future<void> Function(WidgetTester tester, _Screen s) body) {
  for (final _Screen screen in screens) {
    testWidgets(
      '$description (${screen.name})',
      (WidgetTester tester) => body(tester, screen),
      variant: TargetPlatformVariant.only(screen.laptop ? TargetPlatform.macOS : TargetPlatform.iOS),
    );
  }
}

/// The phone's own clock in these tests: a variable the test moves. It starts three minutes BEHIND the server's, so
/// a time taken from the wrong clock shows.
class _PhoneClock {
  _PhoneClock(this.now);
  DateTime now;
}

Future<void> _open(WidgetTester tester, _Screen screen, _Meals meals, _PhoneClock phone, {FakeChat? chat}) async {
  await pumpApp(tester, now: phone.now, clock: () => phone.now, overrides: _fakes(meals, chat: chat));
  final double ratio = screen.laptop ? 1 : 3;
  tester.view.devicePixelRatio = ratio;
  tester.view.physicalSize = screen.size * ratio;
  tester.view.padding = screen.laptop ? FakeViewPadding.zero : const FakeViewPadding(top: 59 * 3, bottom: 34 * 3);
  tester.view.viewPadding = tester.view.padding;
  await tester.pumpAndSettle();
  // With only its empty line the row waits lower (in a laptop's window under Home's second row, a turn of the
  // wheel down): it is brought into view. With a meal to show it is first, and this moves nothing.
  if (keyed('meals-today').evaluate().isNotEmpty) {
    await Scrollable.ensureVisible(tester.element(keyed('meals-today')), alignment: 0.5);
    await tester.pumpAndSettle();
  }
}

Future<void> _tap(WidgetTester tester, String key) async {
  await Scrollable.ensureVisible(tester.element(keyed(key).last), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(keyed(key).last);
  await tester.pumpAndSettle();
}

/// Every word under [where], as drawn (an icon is a letter of an icon font: left out).
/// (Read with ordinary spaces: a clock time is held on one line with a no-break space, 2026-12-21.)
List<String> _words(Finder where) => <String>[
      for (final Element e in find.descendant(of: where, matching: find.byType(RichText)).evaluate())
        if (!((e.widget as RichText).text.style?.fontFamily ?? '').contains('Icons') &&
            // A card's small label (Free, Trade, Wanted, 2026-12-20) is not one of its words here.
            !<String>{'FREE', 'TRADE', 'WANTED'}.contains((e.widget as RichText).text.toPlainText()))
          (e.widget as RichText).text.toPlainText().replaceAll('\u00A0', ' '),
    ];

api.NotificationView _notice(
  api.NotificationKind kind,
  api.NotificationSubjectKind about,
  int subjectId, {
  String? title,
  api.MealOfferView? meal,
}) =>
    api.NotificationView(
      id: 1,
      kind: kind,
      subjectKind: about,
      subjectId: subjectId,
      subjectTitle: title,
      actorId: _covy,
      actorUsername: 'covy',
      createdAt: at(12),
      meal: meal,
    );

void main() {
  setUpAll(loadRealFontOnPhone);

  test('these tests are compiled as the server build (see README.md for the command)', () {
    expect(usesServer, isTrue, reason: 'run with --dart-define=LCM_BACKEND=server');
  });

  test("the server build's meals are Serverpod's, on the app's one client", () async {
    final ProviderContainer c = ProviderContainer(
      overrides: <Override>[
        sharedPreferencesProvider.overrideWithValue(await emptyTestPrefs()),
        signInGatewayProvider.overrideWithValue(FakeGateway()),
      ],
    );
    addTearDown(c.dispose);
    expect(c.read(mealsApiProvider), isA<ServerpodMealsApi>());
  });

  group('the meals interface over Serverpod', () {
    test('"today": ids as text, the college\'s day, people by username, and the server\'s own now', () async {
      final _Meals server = _Meals(at(12, 5))
        ..put(id: 77)
        ..put(id: 78, type: api.MealType.dinner, giver: _me, giverName: 'sara_k')
        ..put(
          id: 79,
          giver: 40,
          giverName: 'dov_b',
          claimer: _me,
          claimerName: 'sara_k',
          claimedAt: at(11, 50),
          conversation: 500,
        )
        // Someone else's claimed meal: not shown to 12 at all.
        ..put(id: 80, giver: 41, giverName: 'avi', claimer: 42, claimerName: 'zev', claimedAt: at(11), conversation: 9);
      final MealsToday today = (await ServerpodMealsApi(server).today()).value!;
      expect(today.now, at(12, 5));
      expect(today.day, const MealDay(2026, 12, 15));
      expect(
        <String>[for (final MealPeriod p in today.periods) '${p.type.name} ${mealClock(p.releaseAt)} ${p.open}'],
        <String>['lunch 4:30 PM true', 'dinner 10:30 PM true'],
      );
      final MealOffer covys = today.offers.single;
      expect(covys.id, '77');
      expect(covys.giver, const MealPerson(id: '31', name: 'covy'));
      expect(covys.type, MealType.lunch);
      expect(covys.state, MealOfferState.open);
      expect(covys.postedAt, at(10, 45));
      expect(covys.releaseAt, at(16, 30));
      expect(covys.claimer, isNull);
      expect(today.myOffers.single.id, '78');
      expect(today.myOffers.single.type, MealType.dinner);
      final MealOffer held = today.myClaims.single;
      expect(held.id, '79');
      expect(held.state, MealOfferState.claimed);
      expect(held.claimer, const MealPerson(id: '12', name: 'sara_k'));
      expect(held.claimedAt, at(11, 50));
      expect(held.conversationId, '500');
      expect(mealsRowShows(today), isTrue);
    });

    test('a day the app cannot read falls back to the day of the moment; every state has its own', () {
      expect(mealDayFromApi('2026-12-15'), const MealDay(2026, 12, 15));
      expect(mealDayFromApi('15 Dec'), isNull);
      final _Meals server = _Meals(at(12))..put(id: 77);
      final MealOffer odd = mealOfferFromApi(server.rows[77]!.copyWith(day: 'Tuesday'));
      expect(odd.day, const MealDay(2026, 12, 15));
      expect(
        <MealOfferState>[for (final api.MealOfferState s in api.MealOfferState.values) mealStateFromApi(s)],
        MealOfferState.values,
      );
      expect(<MealType>[for (final api.MealType t in api.MealType.values) mealTypeFromApi(t)], MealType.values);
      expect(<api.MealType>[for (final MealType t in MealType.values) mealTypeToApi(t)], api.MealType.values);
    });

    test('a request that never got an answer is a failure, and a refusal keeps the server\'s sentence', () async {
      final _Meals server = _Meals(at(12))
        ..put(id: 77)
        ..failNext = TimeoutException('no answer');
      final ServerpodMealsApi meals = ServerpodMealsApi(server);
      final MealsAnswer<MealsToday> none = await meals.today();
      expect(none.value, isNull);
      expect(none.problem, isA<Failed>());
      server.refuseNext = 'Someone claimed it a moment before you.';
      final Outcome refused = await meals.claim('77');
      expect((refused as NotAllowed).reason, 'Someone claimed it a moment before you.');
      server.failNext = TimeoutException('no answer');
      expect(await meals.release('77'), isA<Failed>());
    });

    test('giving: Succeeded carries the new meal\'s id; a try after a lost answer repeats the request ID', () async {
      final _Meals server = _Meals(at(12));
      final ServerpodMealsApi meals = ServerpodMealsApi(server);
      // The answer is lost on the way back: the server made the meal, the app was told nothing.
      server.failNext = TimeoutException('no answer');
      expect(await meals.offer(MealType.lunch), isA<Failed>());
      expect(server.rows, hasLength(1));
      // "Try again" sends the same ID, so the server answers with the meal it already made: no second one.
      final Outcome gave = await meals.offer(MealType.lunch);
      expect((gave as Succeeded).id, '900');
      expect(server.requestIds, hasLength(2));
      expect(server.requestIds[1], server.requestIds[0]);
      expect(server.rows, hasLength(1));
      // Another meal is another request; and once a give was answered, the next give of that meal is a new one.
      expect(((await meals.offer(MealType.dinner)) as Succeeded).id, '901');
      expect(server.requestIds[2], isNot(server.requestIds[0]));
      server.refuseNext = "You already gave today's lunch.";
      expect(((await meals.offer(MealType.lunch)) as NotAllowed).reason, "You already gave today's lunch.");
      expect(server.requestIds[3], isNot(server.requestIds[0]));
      await meals.offer(MealType.lunch);
      expect(server.requestIds[4], isNot(server.requestIds[3]), reason: 'a refusal is an answer: it ends that give');
      expect(server.requestIds.every((String id) => RegExp(r'^[0-9a-f]{32}$').hasMatch(id)), isTrue);
    });

    test('taking back, claiming and releasing go by the meal\'s number; an id that is no number asks nobody', () async {
      final _Meals server = _Meals(at(12))
        ..put(id: 77)
        ..put(id: 78, giver: _me, giverName: 'sara_k');
      final ServerpodMealsApi meals = ServerpodMealsApi(server);
      expect(((await meals.claim('77')) as Succeeded).id, '77');
      expect(await meals.release('77'), isA<Succeeded>());
      expect(await meals.withdraw('78'), isA<Succeeded>());
      expect(server.asked, <String>['claim 77', 'release 77', 'withdraw 78']);
      expect(((await meals.claim('meal-1')) as NotAllowed).reason, 'This meal is no longer on LCM.');
      expect((await meals.pass('meal-1')).problem, isA<NotAllowed>());
      expect(server.asked, hasLength(3));
    });

    test('the pass: both students, the meal, the day, claimed at, good until, and the server\'s now', () async {
      final _Meals server = _Meals(at(12))..put(id: 77, type: api.MealType.dinner);
      final ServerpodMealsApi meals = ServerpodMealsApi(server);
      // Unclaimed: no pass, in the server's words.
      expect(((await meals.pass('77')).problem! as NotAllowed).reason, 'This meal pass is not yours to open.');
      server.now = at(18, 12);
      await meals.claim('77');
      server.now = at(18, 14, 7);
      final MealPass pass = (await meals.pass('77')).value!;
      expect(pass.offerId, '77');
      expect(pass.giver, const MealPerson(id: '31', name: 'covy'));
      expect(pass.receiver, const MealPerson(id: '12', name: 'sara_k'));
      expect(pass.type, MealType.dinner);
      expect(pass.day, const MealDay(2026, 12, 15));
      expect(pass.claimedAt, at(18, 12));
      expect(pass.goodUntil, at(22, 30));
      expect(pass.now, at(18, 14, 7));
      expect(passSentence(pass, pass.now), "covy gave tonight's dinner to sara_k.");
    });
  });

  group('Home and the pass on the server\'s answers', () {
    _onEach(<_Screen>[_narrowPhone, _phone, _laptop], 'the row, Claim, and a pass whose clock is the server\'s',
        (WidgetTester tester, _Screen screen) async {
      final _Meals server = _Meals(at(12))..put(id: 77);
      // The phone's clock is three minutes behind the server's.
      final _PhoneClock phone = _PhoneClock(at(11, 57));
      await _open(tester, screen, server, phone);
      expect(_words(keyed('meal-stub-77')), <String>['Lunch from covy', 'until 4:30 PM', 'Claim']);
      await _tap(tester, 'meal-claim-77');
      expect(server.asked, contains('claim 77'));
      expect(find.byType(MealPassScreen), findsOneWidget);
      expect(tester.widget<Text>(keyed('meal-pass-meal')).data, 'Lunch');
      expect(tester.widget<Text>(keyed('meal-pass-day')).data, 'Tuesday, December 15');
      expect(_words(keyed('meal-pass-giver')), <String>['C', 'covy', 'gives']);
      expect(_words(keyed('meal-pass-receiver')), <String>['SK', 'sara_k', 'receives']);
      expect(tester.widget<Text>(keyed('meal-pass-sentence')).data, "covy gave today's lunch to sara_k.");
      expect(_words(keyed('meal-pass-claimed-at')), <String>['Claimed at', '12:00 PM']);
      expect(_words(keyed('meal-pass-good-until')), <String>['Good until', '4:30 PM today']);
      // THE SERVER'S TIME, not the phone's 11:57, and it moves on from there.
      expect(_words(keyed('meal-pass-now')).last, '12:00:00 PM');
      phone.now = at(11, 57, 9);
      await tester.pump(const Duration(seconds: 1));
      expect(_words(keyed('meal-pass-now')).last, '12:00:09 PM');
      expect(tester.widget<Text>(keyed('meal-pass-state')).data, 'Claimed');
      // By the SERVER's clock it is 4:30 PM while the phone still says 4:27: the pass is over.
      phone.now = at(16, 27);
      await tester.pump(const Duration(seconds: 1));
      expect(tester.widget<Text>(keyed('meal-pass-state')).data, 'Over');
      expect(_words(keyed('meal-pass-good-until')), <String>['Ended at', '4:30 PM']);
      expect(screen.laptop ? keyed('meal-pass-dialog') : keyed('meal-pass-page'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    _onEach(<_Screen>[_phone, _laptop], 'giving, the server\'s refusal in its own words, and releasing',
        (WidgetTester tester, _Screen screen) async {
      final _Meals server = _Meals(at(12))..put(id: 77);
      final _PhoneClock phone = _PhoneClock(at(12));
      await _open(tester, screen, server, phone);
      // Give my lunch: two taps.
      // "Give, ask or trade", then its first choice (2026-12-20).
      await _tap(tester, 'meals-give');
      await _tap(tester, 'meal-action-give');
      expect(_words(keyed('give-lunch')), <String>['Lunch', 'Free for everyone at 4:30 PM']);
      await _tap(tester, 'give-lunch');
      await _tap(tester, 'give-confirm');
      expect(server.asked, contains('offer lunch'));
      expect(said('Your lunch is up until 4:30 PM.'), findsOneWidget);
      expect(_words(keyed('meal-stub-900')), <String>['Your lunch', 'Up until 4:30 PM', 'Take back']);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      // Someone was faster: the server says so, and the toast says what the server said.
      server.refuseNext = 'Someone claimed it a moment before you.';
      await _tap(tester, 'meal-claim-77');
      expect(said('Someone claimed it a moment before you.'), findsOneWidget);
      expect(find.byType(MealPassScreen), findsNothing);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      // Claimed, then released from the pass: it is up again.
      await _tap(tester, 'meal-claim-77');
      expect(find.byType(MealPassTicket), findsOneWidget);
      await _tap(tester, 'meal-release');
      await _tap(tester, 'meal-release-confirm');
      expect(server.asked, contains('release 77'));
      expect(find.byType(MealPassScreen), findsNothing);
      expect(_words(keyed('meal-stub-77')), <String>['Lunch from covy', 'until 4:30 PM', 'Claim']);
    });

    // Browser run of 2026-12-17: after Release, "No pass to show / This meal is no longer on LCM." flashed while the
    // pass faded out (releasing changed "today", the pass was asked for again, and the server refused it).
    _onEach(<_Screen>[_phone, _laptop], 'released by its claimer, the pass fades out as the pass, never as "No pass '
        'to show"', (WidgetTester tester, _Screen screen) async {
      final _Meals server = _Meals(at(12))
        ..put(id: 77, claimer: _me, claimerName: 'sara_k', claimedAt: at(12), conversation: 500);
      await _open(tester, screen, server, _PhoneClock(at(12, 2)));
      await _tap(tester, 'meal-show-pass-77');
      await _tap(tester, 'meal-release');
      await tester.tap(keyed('meal-release-confirm'));
      bool flashed = false;
      for (int frame = 0; frame < 120 && find.byType(MealPassScreen).evaluate().isNotEmpty; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        flashed = flashed || keyed('meal-pass-none').evaluate().isNotEmpty;
      }
      expect(server.asked, contains('release 77'));
      expect(find.byType(MealPassScreen), findsNothing, reason: 'the pass closed');
      expect(flashed, isFalse, reason: 'the server\'s refusal of a pass just released never replaced it');
      await tester.pumpAndSettle();
      expect(_words(keyed('meal-stub-77')), <String>['Lunch from covy', 'until 4:30 PM', 'Claim']);
    });

    _onEach(<_Screen>[_phone, _laptop], 'a release the server refuses keeps the pass, and a later refusal of the pass '
        'still shows', (WidgetTester tester, _Screen screen) async {
      final _Meals server = _Meals(at(12))
        ..put(id: 77, claimer: _me, claimerName: 'sara_k', claimedAt: at(12), conversation: 500);
      await _open(tester, screen, server, _PhoneClock(at(12, 2)));
      await _tap(tester, 'meal-show-pass-77');
      server.refuseNext = 'This meal is already over.';
      await _tap(tester, 'meal-release');
      await _tap(tester, 'meal-release-confirm');
      expect(find.byType(MealPassTicket), findsOneWidget, reason: 'not released: the pass stays');
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      // The meal is taken from the claimer some other way: the pass says so, as before.
      server.rows[77] = server.rows[77]!.copyWith(state: api.MealOfferState.withdrawn, claimerId: 40);
      await tester.pump(mealsRefreshEvery);
      await tester.pumpAndSettle();
      expect(keyed('meal-pass-none'), findsOneWidget);
    });

    // Audit of 2026-12-17: Close, Escape and a click on the dimmed page each closed the pass, so a second one while it
    // faded closed the page under it too.
    _onEach(<_Screen>[_laptop], 'the pass closes once: a second close while it fades leaves the page under it open',
        (WidgetTester tester, _Screen screen) async {
      final _Meals server = _Meals(at(12))
        ..put(id: 77, claimer: _me, claimerName: 'sara_k', claimedAt: at(12), conversation: 500);
      await _open(tester, screen, server, _PhoneClock(at(12, 2)));
      final GoRouter router = containerOf(tester).read(appRouterProvider);
      unawaited(router.push(RoutePaths.notifications));
      await tester.pumpAndSettle();
      unawaited(router.push('/meal/77'));
      await tester.pumpAndSettle();
      expect(find.byType(MealPassTicket), findsOneWidget);
      expect(find.byType(NotificationsScreen), findsOneWidget);
      // Close, then Escape while the pass fades out. (In a widget test Flutter itself already keeps a second click or
      // key press from a page that is leaving, so the page's own Escape handler is called as the browser called it.)
      final VoidCallback escape = tester.widget<ClosesOnEscape>(find.byType(ClosesOnEscape).last).onClose;
      await tester.tap(keyed('meal-pass-close'));
      await tester.pump(const Duration(milliseconds: 50));
      escape();
      await tester.pumpAndSettle();
      expect(find.byType(MealPassScreen), findsNothing);
      expect(find.byType(NotificationsScreen), findsOneWidget, reason: 'the notices are still open under the pass');
    });

    // Browser run of 2026-12-17: with a pass open over Home in a laptop's window, each of Home's 20-second checks
    // asked the server for the pass again.
    _onEach(<_Screen>[_laptop], 'an open pass asks for itself again only when its own meal changed',
        (WidgetTester tester, _Screen screen) async {
      final _Meals server = _Meals(at(12))
        ..put(id: 78, giver: _me, giverName: 'sara_k', claimer: _covy, claimerName: 'covy', claimedAt: at(12),
            conversation: 500)
        ..put(id: 77);
      await _open(tester, screen, server, _PhoneClock(at(12, 2)));
      await _tap(tester, 'meal-show-pass-78');
      expect(find.byType(MealPassTicket), findsOneWidget);
      int asks(String what) => server.asked.where((String a) => a == what).length;
      final int passes = asks('pass 78');
      final int days = asks('today');
      // A minute of "today" answers in which meal 78 stands as it did (another meal comes and goes meanwhile).
      server.put(id: 79, giver: 40, giverName: 'dov_b');
      await tester.pump(mealsRefreshEvery);
      await tester.pumpAndSettle();
      expect(asks('today'), greaterThan(days), reason: '"today" was asked again');
      expect(asks('pass 78'), passes, reason: 'the pass was not');
      // Covy releases it: the giver's pass follows.
      server.put(id: 78, giver: _me, giverName: 'sara_k');
      await tester.pump(mealsRefreshEvery);
      await tester.pumpAndSettle();
      expect(asks('pass 78'), greaterThan(passes));
      expect(keyed('meal-pass-none'), findsOneWidget);
    });

    // Browser run of 2026-12-17: an open list of notices kept a meal's second line as it was when the list came.
    _onEach(<_Screen>[_phone, _laptop], 'the open list of notices re-words a meal\'s line when the meal changes',
        (WidgetTester tester, _Screen screen) async {
      // sara gave lunch 77; covy claimed it and gave it back: it is up again.
      final _Meals server = _Meals(at(12))..put(id: 77, giver: _me, giverName: 'sara_k', conversation: 500);
      final _MealNotices notices = _MealNotices(server);
      await pumpApp(
        tester,
        now: at(12),
        clock: () => at(12),
        overrides: _fakes(server, notifications: notices),
      );
      final double ratio = screen.laptop ? 1 : 3;
      tester.view.devicePixelRatio = ratio;
      tester.view.physicalSize = screen.size * ratio;
      await tester.pumpAndSettle();
      unawaited(containerOf(tester).read(appRouterProvider).push(RoutePaths.notifications));
      await tester.pumpAndSettle();
      expect(said('Lunch, Tue 15 Dec · up for a claim again'), findsOneWidget);
      // dov claims it: the next "today" shows it claimed, and the open list says so.
      server.rows[77] = server.rows[77]!.copyWith(claimerId: 40, claimerUsername: 'dov_b', claimedAt: at(12, 1));
      await containerOf(tester).read(mealsTodayProvider.notifier).refresh();
      await tester.pumpAndSettle();
      expect(said('Lunch, Tue 15 Dec · another student claimed it'), findsOneWidget);
      expect(said('Lunch, Tue 15 Dec · up for a claim again'), findsNothing);
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
    });

    _onEach(<_Screen>[_narrowPhone, _phone, _laptop], 'with a meal to claim the row is the first thing in Home\'s '
        'content; with none, its one line says "Post a request in Meals" (the server files requests by category)',
        (WidgetTester tester, _Screen screen) async {
      final _Meals server = _Meals(at(12))..put(id: 77);
      final _PhoneClock phone = _PhoneClock(at(12));
      await _open(tester, screen, server, phone);
      // First: above Home's first row, with nothing scrolled.
      final Finder firstRow = find.byType(HomeRowSection).first;
      final Rect strip = tester.getRect(keyed('meals-today'));
      expect(tester.getRect(firstRow).top, strip.bottom);
      expect(strip.top, lessThan(screen.size.height / 2));
      expect(_words(keyed('meal-stub-77')), <String>['Lunch from covy', 'until 4:30 PM', 'Claim']);

      // The meal is taken by someone else: the server's next answer holds no meal, and the row is its one line.
      server.rows.clear();
      phone.now = at(12, 1);
      await tester.pump(mealsRefreshEvery);
      await tester.pumpAndSettle();
      expect(keyed('meal-stub-77'), findsNothing);
      // (In a laptop's window the line is a turn of the wheel down now: brought into view.)
      await Scrollable.ensureVisible(tester.element(keyed('meals-today')), alignment: 0.5);
      await tester.pumpAndSettle();
      expect(noMealsLink, noMealsLinkOnServer);
      expect(
        _words(keyed('meals-none')).join(),
        'Nobody is giving a meal right now. Want one? Ask for a meal.',
      );
      // Lower: Home's first row is above it again.
      expect(tester.getRect(keyed('meals-today')).top, greaterThanOrEqualTo(tester.getRect(firstRow).bottom));
      expect(tester.takeException(), isNull);
    });

    // Found in the browser runs of 2026-12-17: a meal just given took a minute or more to reach other students.
    _onEach(<_Screen>[_phone, _laptop], 'Home in front asks every 20 seconds; covered or hidden it does not; back in '
        'front it asks at once', (WidgetTester tester, _Screen screen) async {
      final _Meals server = _Meals(at(12))..put(id: 77);
      final _PhoneClock phone = _PhoneClock(at(11, 57));
      await _open(tester, screen, server, phone);
      int asks() => server.asked.where((String a) => a == 'today').length;
      final int first = asks();
      await tester.pump(mealsOnHomeRefreshEvery);
      await tester.pumpAndSettle();
      expect(asks(), greaterThan(first), reason: 'Home in front: 20 seconds');
      expect(containerOf(tester).exists(mealsOnHomeProvider), isTrue);

      // A page over Home: the faster asking stops (the minute's stays), and starts again when Home is back in front.
      final GoRouter router = containerOf(tester).read(appRouterProvider);
      unawaited(router.push(RoutePaths.settings));
      await tester.pumpAndSettle();
      expect(containerOf(tester).exists(mealsOnHomeProvider), isFalse, reason: 'Home covered');
      router.pop();
      await tester.pumpAndSettle();
      expect(containerOf(tester).exists(mealsOnHomeProvider), isTrue, reason: 'Home in front again');

      // The app hidden (a browser tab in the background): nothing at all, not even the minute's.
      final int beforeHidden = asks();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump(mealsRefreshEvery * 2);
      expect(asks(), beforeHidden, reason: 'hidden');
      // Back in front: asked at once.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(asks(), beforeHidden + 1, reason: 'back in front');
    });

    // Found on the real local stack, 2026-12-20: the server build's form said only "No meal is open now.".
    _onEach(<_Screen>[_phone, _laptop], 'with no meal open the Meal form says when the next one is, from the server',
        (WidgetTester tester, _Screen screen) async {
      final _Meals server = _Meals(at(23));
      await _open(tester, screen, server, _PhoneClock(at(23)));
      containerOf(tester).read(appRouterProvider).push(RoutePaths.newMealAsk);
      await tester.pumpAndSettle();
      expect(find.text("No meal is open now. The next one is Wednesday's lunch."), findsWidgets);
      expect(find.text('No meal is open now.'), findsNothing);
    });

    // Found on the real local stack, 2026-12-20: another student's new ask did not show when the student came back
    // to Home from another tab; it waited for the 20-second tick or a reload.
    _onEach(<_Screen>[_phone, _laptop], 'coming back to Home from another tab asks for today at once, unless it was '
        'asked a moment ago', (WidgetTester tester, _Screen screen) async {
      final _Meals server = _Meals(at(12))..put(id: 77);
      final _PhoneClock phone = _PhoneClock(at(11, 57));
      await _open(tester, screen, server, phone);
      int asks() => server.asked.where((String a) => a == 'today').length;
      final GoRouter router = containerOf(tester).read(appRouterProvider);

      // Away on the Bounty Board for a while, then back: asked at once, before any tick.
      router.go(RoutePaths.bounties);
      await tester.pumpAndSettle();
      phone.now = phone.now.add(const Duration(seconds: 10));
      final int away = asks();
      router.go(RoutePaths.home);
      await tester.pump();
      await tester.pumpAndSettle();
      expect(asks(), away + 1, reason: 'back on Home');

      // Away and back within a few seconds of that: not asked again.
      router.go(RoutePaths.bounties);
      await tester.pumpAndSettle();
      phone.now = phone.now.add(const Duration(seconds: 2));
      router.go(RoutePaths.home);
      await tester.pump();
      await tester.pumpAndSettle();
      expect(asks(), away + 1, reason: 'asked a moment ago');
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
    });

    _onEach(<_Screen>[_phone], 'a day with no meal left has no row, and neither has a call that did not get through',
        (WidgetTester tester, _Screen screen) async {
      final _Meals server = _Meals(at(22, 45))..put(id: 77);
      await _open(tester, screen, server, _PhoneClock(at(22, 45)));
      expect(server.asked, contains('today'));
      expect(keyed('meals-today'), findsNothing);
      expect(find.byKey(const Key('home-row-other')), findsOneWidget);
    });

    _onEach(<_Screen>[_phone, _laptop], '"Open chat" reads Chat Archives again first, and the status line is no bubble',
        (WidgetTester tester, _Screen screen) async {
      final _Meals server = _Meals(at(12))
        ..put(id: 77, claimer: _me, claimerName: 'sara_k', claimedAt: at(12), conversation: 500);
      final _CountingChat chat = _chatWithStatusLine();
      await _open(tester, screen, server, _PhoneClock(at(12, 2)), chat: chat);
      expect(_words(keyed('meal-stub-77')).take(2), <String>['Lunch from covy', 'Yours until 4:30 PM']);
      await _tap(tester, 'meal-show-pass-77');
      final int listedBefore = chat.listed;
      await _tap(tester, 'meal-pass-chat');
      expect(chat.listed, greaterThan(listedBefore), reason: 'the server made the chat: the list is read again');
      expect(find.byType(ConversationScreen), findsOneWidget);
      final Finder line = keyed('chat-status-line-1');
      expect(find.descendant(of: line, matching: said(_claimedWords)), findsOneWidget);
      expect(find.descendant(of: line, matching: find.byType(DecoratedBox)), findsNothing);
      expect(tester.widget<Text>(find.descendant(of: line, matching: said(_claimedWords))).textAlign, TextAlign.center);
      // The server names sara as the line's "sender" (her claim), yet it is not her message: no "Sent" under it.
      expect(keyed('chat-status-1'), findsNothing);
      // The other student's message is a bubble as ever.
      expect(find.descendant(of: keyed('chat-messages'), matching: said('Enjoy it!')), findsOneWidget);
      expect(find.descendant(of: keyed('chat-subject'), matching: said('Meal · Lunch, Tue 15 Dec')), findsOneWidget);
    });

    _onEach(<_Screen>[_phone], 'Chat Archives shows a status line as it is, never as "You: ..."',
        (WidgetTester tester, _Screen screen) async {
      final _CountingChat chat = _chatWithStatusLine()..saved.clear();
      await _open(tester, screen, _Meals(at(12)), _PhoneClock(at(12)), chat: chat);
      await tester.tap(tab('Chats'));
      await tester.pumpAndSettle();
      expect(said(_claimedWords), findsOneWidget);
      expect(find.textContaining('You: covy gave'), findsNothing);
    });
  });

  group("what Serverpod's chat sends about a meal", () {
    test('a status message is a status line; a chat about a meal opens its pass; its row is nobody\'s words', () async {
      final _ChatEndpoint endpoint = _ChatEndpoint()
        ..conversations = <api.ConversationView>[
          api.ConversationView(
            id: 500,
            contextKind: api.ConversationContextKind.meal,
            contextId: 77,
            contextTitle: 'Lunch, Tue 15 Dec',
            contextAvailable: true,
            otherStudentId: _covy,
            otherUsername: 'covy',
            lastMessageAt: at(12),
            lastMessagePreview: _claimedWords,
            lastMessageSenderId: _me,
            lastMessageKind: api.MessageKind.status,
            unreadCount: 0,
          ),
        ]
        ..messages = <api.MessageView>[
          api.MessageView(
            id: 1,
            conversationId: 500,
            senderId: _me,
            body: _claimedWords,
            createdAt: at(12),
            kind: api.MessageKind.status,
          ),
          api.MessageView(id: 2, conversationId: 500, senderId: _covy, body: 'Enjoy it!', createdAt: at(12, 1)),
        ];
      final ServerpodChatApi chat = ServerpodChatApi(_Client(endpoint));
      final ChatSummary row = (await chat.conversations())!.single;
      expect(row.subject.kind, ChatSubjectKind.other);
      expect(row.subject.kindLabel, 'Meal');
      expect(row.subject.id, '77');
      expect(row.subject.title, 'Lunch, Tue 15 Dec');
      expect(row.subject.route, RoutePaths.mealPass('77'));
      expect(row.subject.icon, AppIcons.mealPass);
      expect(row.lastIsStatusLine, isTrue);
      // The practice copy files a meal chat under the very same word.
      expect(ServerpodChatApi.mealLabel, mealChatLabel);
      final List<ChatMessage> messages = (await chat.messages('500'))!;
      expect(<bool>[for (final ChatMessage m in messages) m.statusLine], <bool>[true, false]);
      expect(messages.first.text, _claimedWords);
      // Nobody starts a chat about a meal by writing: the server opens it. The app refuses without asking.
      final SentAnswer started = await chat.start(subject: row.subject, text: 'Hi', requestId: 'r1');
      expect(started.outcome, isA<NotAllowed>());
      expect(endpoint.asked, isEmpty);
    });
  });

  group('the notices about meals, in the practice copy\'s words', () {
    final _Meals server = _Meals(at(12))..put(id: 77);
    final api.MealOfferView meal = server.rows[77]!;
    AppNotification say(api.NotificationView view) => notificationFromServer(view, recipientId: '12', now: at(12));

    test('claimed: who and which meal; it opens the pass, and opening the chat marks it read', () {
      final AppNotification n = say(
        _notice(
          api.NotificationKind.meal_claimed,
          api.NotificationSubjectKind.conversation,
          500,
          title: 'Lunch, Tue 15 Dec',
          meal: meal,
        ),
      );
      expect(n.title, 'covy claimed your lunch');
      expect(n.body, 'Lunch, Tue 15 Dec');
      expect(n.route, RoutePaths.mealPass('77'));
      expect(n.conversationId, '500');
      expect(n.kind, NotificationKind.messages);
      expect(n.actorId, '31');
      // The meal itself is gone: a true sentence, and the chat is what opens.
      final AppNotification gone =
          say(_notice(api.NotificationKind.meal_claimed, api.NotificationSubjectKind.conversation, 500));
      expect(gone.title, 'covy claimed your meal');
      expect(gone.body, goneWords);
      expect(gone.route, RoutePaths.chat('500'));
    });

    test('released: it is up again, on Home', () {
      final AppNotification n = say(
        _notice(
          api.NotificationKind.meal_released,
          api.NotificationSubjectKind.conversation,
          500,
          title: 'Lunch, Tue 15 Dec',
          meal: meal,
        ),
      );
      expect(n.title, 'covy released your lunch');
      expect(n.body, 'Lunch, Tue 15 Dec · up for a claim again');
      expect(n.route, RoutePaths.home);
      expect(n.conversationId, '500');
      expect(n.kind, NotificationKind.messages);
    });

    test('offered, to a student who asked for a meal: Home is where it is claimed', () {
      final AppNotification n = say(
        _notice(
          api.NotificationKind.meal_offered,
          api.NotificationSubjectKind.meal,
          77,
          title: 'Lunch, Tue 15 Dec',
          meal: meal,
        ),
      );
      expect(n.title, 'covy is giving a lunch');
      expect(n.body, 'Lunch, Tue 15 Dec · the first to claim it gets it');
      expect(n.route, RoutePaths.home);
      expect(n.conversationId, isNull);
      expect(n.kind, NotificationKind.lookingFor);
      expect(subjectRoute(api.NotificationSubjectKind.meal, '77'), RoutePaths.home);
    });

    // Found 2026-12-17: a meal taken back still read "covy is giving a lunch ... the first to claim it gets it".
    test('offered, but no longer up: the second line says why, and promises no claim', () {
      AppNotification offered(api.MealOfferView? now) => say(
            _notice(
              api.NotificationKind.meal_offered,
              api.NotificationSubjectKind.meal,
              77,
              title: 'Lunch, Tue 15 Dec',
              meal: now,
            ),
          );
      final Map<api.MealOfferView?, String> said = <api.MealOfferView?, String>{
        meal.copyWith(state: api.MealOfferState.withdrawn): 'Lunch, Tue 15 Dec · its giver took it back',
        meal.copyWith(state: api.MealOfferState.claimed, claimerId: 40):
            'Lunch, Tue 15 Dec · another student claimed it',
        meal.copyWith(state: api.MealOfferState.over): 'Lunch, Tue 15 Dec · the time to claim it has passed',
        null: 'Lunch, Tue 15 Dec · no longer up for a claim',
      };
      for (final MapEntry<api.MealOfferView?, String> e in said.entries) {
        final AppNotification n = offered(e.key);
        expect(n.title, e.key == null ? 'covy is giving a meal' : 'covy is giving a lunch', reason: e.value);
        expect(n.body, e.value);
        expect(n.body, isNot(contains('claim it gets it')));
        expect(n.route, RoutePaths.home);
      }
      // The student reading it claimed it: it says so, and opens their pass.
      final AppNotification mine = offered(meal.copyWith(state: api.MealOfferState.claimed, claimerId: 12));
      expect(mine.body, 'Lunch, Tue 15 Dec · you claimed it');
      expect(mine.route, RoutePaths.mealPass('77'));
    });

    test('released, then claimed by another student: no longer "up for a claim again"', () {
      final AppNotification n = say(
        _notice(
          api.NotificationKind.meal_released,
          api.NotificationSubjectKind.conversation,
          500,
          title: 'Lunch, Tue 15 Dec',
          meal: meal.copyWith(state: api.MealOfferState.claimed, claimerId: 40),
        ),
      );
      expect(n.body, 'Lunch, Tue 15 Dec · another student claimed it');
    });
  });
}
