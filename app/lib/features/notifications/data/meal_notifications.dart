// The notices about hefker meals, their words written once. The practice copy raises them through these, the
// server build words the server's rows with the same sentences (server_notification_words.dart), and a test reads
// them here.
//   claimed    a student claimed the meal you gave               → the meal's pass (from it: the chat)
//   released   the student who claimed your meal gave it back    → Home, where the meal is up again
//   offered    a meal was given while you have an open Looking For request in Meals (the server's doing; the
//              practice copy has no such alert)                  → Home, where it can be claimed
//   taken back the meal you claimed was taken back by its giver  → Home
//   given you  a student answered your ask and gave you their meal → the meal's pass
//   fits ask   a meal was given that fits your live ask           → Home, where it can be claimed (the "offered" words)
//   paired     your trade found its partner                        → the pass of the meal you get
//   canceled   the other side canceled your trade                  → Home
// (Under the rules as built nobody can take back a meal that is already claimed, so nothing raises the last one
// yet; it is here so its words are ready if that rule changes.)
//
// The first two are filed under Messages (its switch in Settings): each is news from another student about
// something between the two of you, and it also lands as a line in your chat with them, so opening that chat marks
// it read. The third answers a Looking For request, so it is filed under Replies to my Looking For posts. A switch
// of their own would be one more line in features/settings/data/notification_settings.dart.
//
// This file imports neither listings nor businesses (AGENTS.md rule 7): a meal is named with plain values (the word
// "lunch", its title "Lunch, Tue 15 Dec", a page's address).
import '../../../core/router/route_paths.dart';
import '../../settings/data/notification_settings.dart';
import 'app_notification.dart';
import 'notifications_repository.dart';

/// The kind the notices between a meal's two students are filed under: its Settings switch.
const NotificationKind mealsKind = NotificationKind.messages;

/// The kind "a meal was offered" is filed under: it answers the student's own Looking For request.
const NotificationKind mealOfferedKind = NotificationKind.lookingFor;

/// What a meal is called when its own word is not known (the server sends none once the meal is gone).
const String mealWord = 'meal';

/// The first lines. [meal] is the meal's word in a sentence: "lunch", "dinner".
String mealClaimedTitle(String claimer, String meal) => '$claimer claimed your $meal';
String mealReleasedTitle(String claimer, String meal) => '$claimer released your $meal';
String mealOfferedTitle(String giver, String meal) => '$giver is giving a $meal';
String mealTakenBackTitle(String giver, String meal) => '$giver took back the $meal you claimed';
String mealGivenToYouTitle(String giver, String meal) => '$giver gave you their $meal';
String tradePairedTitle(String partner, String meal) => 'Your $meal trade with $partner is set';

/// The same notice's title once the trade was canceled: "Your lunch trade with Gavriel Mandel" (no "is set" above
/// "This trade was canceled.", 2026-12-21).
String tradeWasCanceledTitle(String partner, String meal) => 'Your $meal trade with $partner';

/// [title] of a "trade is set" notice without its "is set", for the canceled form.
String withoutIsSet(String title) =>
    title.endsWith(' is set') ? title.substring(0, title.length - ' is set'.length) : title;
String tradeCanceledTitle(String partner, String meal) => '$partner canceled your $meal trade';

/// The second lines. [mealTitle] names the meal and its day as its chat does: "Lunch, Tue 15 Dec".
String mealClaimedBody(String mealTitle) => mealTitle;
String mealReleasedBody(String mealTitle) => '$mealTitle · up for a claim again';
String mealOfferedBody(String mealTitle) => '$mealTitle · the first to claim it gets it';
String mealTakenBackBody(String mealTitle) => '$mealTitle · no longer yours';

/// "Pick it up under Dov Brenner's name.": the second line when a meal was given to the student, and when a trade
/// paired. [dish] names what to pick up when it is known.
String pickUpUnderBody(String giver, {String? dish}) =>
    dish == null ? "Pick it up under $giver's name." : "Pick up $dish. It is under $giver's name.";
String tradeCanceledBody(String mealTitle) => '$mealTitle · your meal is yours again';

/// True for a notice about a practice meal: a meal notice (its kind is one meal notices use) that opens a meal's pass
/// or Home. Demo controls' Time of day takes them away when it starts the day's meals afresh.
bool isPracticeMealNotice(AppNotification n) =>
    (n.kind == mealsKind || n.kind == mealOfferedKind) &&
    (n.route.startsWith('/meal/') || n.route == RoutePaths.home);

/// The second line of an older "trade is set" notice once that trade was canceled: what became of it, and the notice
/// then opens Home, not a pass that is gone (P13, 2026-12-20).
const String tradeWasCanceledBody = 'This trade was canceled.';

/// Where a meal stands NOW, for a notice that said it was up for a claim ("is giving a lunch", "released your
/// lunch"): a notice carries the meal as the student may see it now, and once it is no longer up its second line
/// says why instead of promising a claim (found 2026-12-17).
enum MealNow {
  /// Still up for a claim: the notice's own words stand.
  up,

  /// The student reading the notice claimed it.
  yours,

  /// Another student claimed it.
  claimed,

  /// Its giver took it back.
  takenBack,

  /// Its release time came: nobody claims it any more.
  over,

  /// No longer up, for a reason the server did not say (it no longer shows the meal to this student).
  gone,
}

/// The second line of a notice about a meal that was up for a claim, once [now] says it no longer is; null while it
/// still is (then the notice's own second line stands).
String? mealNowBody(String mealTitle, MealNow now) => switch (now) {
      MealNow.up => null,
      MealNow.yours => '$mealTitle · you claimed it',
      MealNow.claimed => '$mealTitle · another student claimed it',
      MealNow.takenBack => '$mealTitle · its giver took it back',
      MealNow.over => '$mealTitle · the time to claim it has passed',
      MealNow.gone => '$mealTitle · no longer up for a claim',
    };

extension MealNotifications on NotificationsStore {
  /// Tells the student who gave a meal that [claimerName] claimed it. It opens the pass at [passRoute]; opening
  /// the two students' conversation [conversationId] marks it read as well.
  void mealClaimed({
    required String giverId,
    required String claimerId,
    required String claimerName,
    required String meal,
    required String mealTitle,
    required String passRoute,
    String? conversationId,
  }) =>
      raise(
        recipientId: giverId,
        kind: mealsKind,
        title: mealClaimedTitle(claimerName, meal),
        body: mealClaimedBody(mealTitle),
        route: passRoute,
        actorId: claimerId,
        conversationId: conversationId,
      );

  /// Tells the student who gave a meal that [claimerName] released it, so it is up for a claim again.
  void mealReleased({
    required String giverId,
    required String claimerId,
    required String claimerName,
    required String meal,
    required String mealTitle,
    String? conversationId,
  }) =>
      raise(
        recipientId: giverId,
        kind: mealsKind,
        title: mealReleasedTitle(claimerName, meal),
        body: mealReleasedBody(mealTitle),
        route: RoutePaths.home,
        actorId: claimerId,
        conversationId: conversationId,
      );

  /// Tells the student who claimed a meal that its giver took it back.
  void mealTakenBack({
    required String claimerId,
    required String giverId,
    required String giverName,
    required String meal,
    required String mealTitle,
    String? conversationId,
  }) =>
      raise(
        recipientId: claimerId,
        kind: mealsKind,
        title: mealTakenBackTitle(giverName, meal),
        body: mealTakenBackBody(mealTitle),
        route: RoutePaths.home,
        actorId: giverId,
        conversationId: conversationId,
      );

  /// Tells the student who asked for a meal that [giverName] gave them theirs. It opens the pass at [passRoute].
  void mealGivenToYou({
    required String askerId,
    required String giverId,
    required String giverName,
    required String meal,
    required String passRoute,
    String? dish,
    String? conversationId,
  }) =>
      raise(
        recipientId: askerId,
        kind: mealsKind,
        title: mealGivenToYouTitle(giverName, meal),
        body: pickUpUnderBody(giverName, dish: dish),
        route: passRoute,
        actorId: giverId,
        conversationId: conversationId,
      );

  /// Tells [studentId] that a meal fits their live ask: the "is giving" notice, opening Home.
  void mealFitsAsk({
    required String studentId,
    required String giverId,
    required String giverName,
    required String meal,
    required String mealTitle,
  }) =>
      raise(
        recipientId: studentId,
        kind: mealOfferedKind,
        title: mealOfferedTitle(giverName, meal),
        body: mealOfferedBody(mealTitle),
        route: RoutePaths.home,
        actorId: giverId,
      );

  /// Tells [studentId] their trade paired with [partnerName]: it opens the pass of the meal they get, [dish].
  void tradePaired({
    required String studentId,
    required String partnerId,
    required String partnerName,
    required String meal,
    required String dish,
    required String passRoute,
    String? conversationId,
    bool banner = true,
  }) =>
      raise(
        recipientId: studentId,
        kind: mealsKind,
        banner: banner,
        title: tradePairedTitle(partnerName, meal),
        body: pickUpUnderBody(partnerName, dish: dish),
        route: passRoute,
        actorId: partnerId,
        conversationId: conversationId,
      );

  /// Tells [studentId] that [partnerName] canceled their paired trade.
  void tradeCanceled({
    required String studentId,
    required String partnerId,
    required String partnerName,
    required String meal,
    required String mealTitle,
    String? conversationId,
  }) =>
      raise(
        recipientId: studentId,
        kind: mealsKind,
        title: tradeCanceledTitle(partnerName, meal),
        body: tradeCanceledBody(mealTitle),
        route: RoutePaths.home,
        actorId: partnerId,
        conversationId: conversationId,
      );
}
