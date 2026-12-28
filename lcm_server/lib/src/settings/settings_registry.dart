// The list of marketplace rules a developer may change from the dashboard ("policy is metadata").
//
// A rule's number used to be a constant in the code, so changing it meant a new release. Now the code asks
// SettingsService for it, and this list says what each one is, what it starts at, and how far it may move. The
// setting table holds only the values a developer changed; a rule with no row there has its default below.
//
// Not everything is here on purpose. Page sizes and the safety timings (the fresh sign-in window, token checks,
// rate limits) stay in the code: a wrong value there weakens a lock instead of changing a rule.
import '../generated/protocol.dart';
import '../listings/listings_service.dart';
import '../matching/match_words.dart';
import '../recommendations/recommendations_service.dart';

/// One rule that may be changed.
class SettingDefinition {
  const SettingDefinition({
    required this.key,
    required this.group,
    required this.label,
    required this.help,
    required this.kind,
    required this.unit,
    required this.defaultValue,
    required this.min,
    required this.max,
  });

  /// The rule's fixed name: code and the setting table use it, so it never changes.
  final String key;
  final String group;
  final String label;
  final String help;
  final SettingKind kind;
  final String unit;
  final num defaultValue;
  final num min;
  final num max;

  /// [value] written the one way the table stores it: "30", not "30.0"; "2.5", not "2.50".
  String format(num value) => kind == SettingKind.decimal
      ? _decimalText(value.toDouble())
      : value.toInt().toString();

  static String _decimalText(double value) {
    final text = value.toString();
    return text.endsWith('.0') ? text.substring(0, text.length - 2) : text;
  }
}

/// The keys, named once so code never spells one by hand.
abstract final class SettingKeys {
  static const viewPoints = 'interest.view_points';
  static const bookmarkPoints = 'interest.bookmark_points';
  static const conversationPoints = 'interest.conversation_points';
  static const bidPoints = 'interest.bid_points';
  static const requestPostPoints = 'interest.request_post_points';
  static const interestHalfLifeDays = 'interest.half_life_days';
  static const unlistedRetentionDays = 'retention.unlisted_days';
  static const expiryWarningDays = 'looking_for.expiry_warning_days';
  static const cleanupDeletesOn = 'cleanup.deletes_on';
  // "Ratings before an average shows". The key keeps the name of the Service Hub's spotlight, which is gone: a value
  // saved under it is found by this name, and a new name would put a changed rule back to its default.
  static const spotlightMinRatings = 'ratings.spotlight_min_ratings';
  // The matching rules. The two bars were renamed when their scale changed on 2026-12-16 (from the raw closeness
  // to the match score), so a value saved under the old names (matching.answer_bar, matching.alert_bar) is not
  // read as the new kind of number.
  static const answerBar = 'matching.answer_score';
  static const sellerBar = 'matching.seller_score';
  static const alertBar = 'matching.alert_score';
  static const categoryHeadStart = 'matching.category_head_start';
  static const answerSpread = 'matching.answer_spread';
  static const besidePenalty = 'matching.beside_penalty';
  static const wordShare = 'matching.word_share';
  static const alertsPerDay = 'matching.alerts_per_day';
  // Hefker meals (meals/meal_table.dart reads the three times; meals/rule_one_claim.dart the switch).
  static const lunchReleaseSunThu = 'meals.lunch_release_sun_thu';
  static const lunchReleaseFri = 'meals.lunch_release_fri';
  static const dinnerReleaseSunThu = 'meals.dinner_release_sun_thu';
  static const oneClaimPerMeal = 'meals.one_claim_per_meal';
  // Staff invitations (admin/staff_invite_service.dart).
  static const staffInviteDays = 'staff.invite_days';
}

const _interest = 'Interest scoring';
const _keeping = 'Keeping posts';
const _ratings = 'Ratings';
const _matching = 'Matching';
const _meals = 'Meals';
const _staff = 'Staff';

// The matching numbers. Every one was chosen on the TUNING half (213 requests: 140 with a true answer, 73 with
// none) of the 425 labelled requests of deploy/embedder/bench/requests.json and checked once on the other half
// (test/integration/matching_bench_test.dart; the tables are in the report of 2026-12-16 and the embedder's
// README). The numbers quoted below are the tuning half's, which flatter the choice made on them. The held-out
// half (139 with a true answer, 73 with none), measured once with everything as set: the check found 116 of
// 139, showed something to 24 of 73 and 62% of what it showed was right (the first engine: 106, 22, 48%); the
// seller's list was 50% right; the alert reached 75 of 139, told 5 of the 73 with no answer something, and 72%
// of its notices were right. A few hundred requests support a rough choice, not a precise one: measure again as
// real requests and the records of what students chose (answer_check) come in.
//
// The MATCH SCORE the bars are read against: how close in meaning a request and a thing are (0 to 1), MINUS the
// request's floor (how close it is to posts in general, matching/yardstick.dart), PLUS the head start when the
// thing is in the request's top-level category, MINUS the head start when it is the other kind of thing (an
// item for a request filed under services, or the other way round).

/// The match score a listing or a service needs before the "Already on LCM?" check shows it. On the tuning half
/// at 0.21: a true answer shown for 119 of 140, something shown to 17 of the 73 with no answer, 71% of
/// everything shown right (the first engine's one bar of 0.41 on the same half: 104, 22, 53%). 0.21 is the
/// knee: from 0.20 it gives up 5 answers found for 6 fewer false alarms; from there on each false alarm saved
/// costs about two answers.
const defaultAnswerBar = 0.21;

/// The match score an open request needs before the seller of a just-posted listing is shown it ("N students
/// are looking for this"). Higher than the check's: here every thing is weighed against every open request, so
/// at the check's bar two of three rows shown were wrong on the tuning half (34% right); at 0.25 one in two
/// (50%), and 46 of the 208 things no request wanted were shown a request. The seller reads the request before
/// messaging, so a wrong row costs a glance; a notice costs more, hence the alert's higher bar.
const defaultSellerBar = 0.25;

/// The match score before a requester is sent a notice that something new may answer their request. A notice
/// interrupts, so its bar is the lowest at which no request without an answer was told anything on the tuning
/// half (0 of 73); there 71 of the 140 requests with an answer were told of a right thing and 80% of all notices
/// were right (most of the rest were the right kind of thing in the wrong size or edition). At 0.28: 87, 2 of 73
/// and 71%. The lowest bar with no false alarm is a lucky point by construction: on the held-out half 0.30 told
/// 5 of 73 (hockey tickets for football tickets, ping pong paddles for the table). Raise it if notices annoy.
const defaultAlertBar = 0.30;

/// The head start of a thing in the request's own top-level category, and the handicap of a thing of the other
/// kind. Without it the check found about 8 fewer answers of 140 at the same number of false alarms. A larger
/// one finds more and alarms more, like a lower bar (0.04: 116 found, 16 alarms; 0.06: 124 and 22); resampling
/// the tuning half put anything from 0.04 to 0.08 on the same curve, so 0.05 is a round number, not a peak.
const defaultCategoryHeadStart = 0.05;

/// How far below the best match a thing may score and still be shown beside it. Without it the check fills its
/// five places with things that barely passed (60% of everything shown right); at 0.06 it showed a quarter
/// fewer things, lost no request and 71% were right.
const defaultAnswerSpread = 0.06;

/// The match score taken off a thing that is beside the point (matching/match_words.dart). 1 means never
/// shown, which measured as well as any smaller number: 3 fewer false alarms of 73 than with no penalty, and no
/// answer lost.
const defaultBesidePenalty = 1.0;

/// The most match notices one requester is sent in 24 hours.
const defaultAlertsPerDay = 5;

// The hefker (release) times, copied from the college's own posted paper, "Policy regarding Unclaimed Meals &
// Pizza": from that time every unclaimed meal is free for anyone. Each is a time on the college's wall clock
// (New York), kept as minutes after midnight because a rule here is one number: 4:30 PM is 16 x 60 + 30 = 990.
// Which meal is served on which weekday is not a rule; it is the table in meals/meal_table.dart.

/// Lunch, Sunday to Thursday: 4:30 PM.
const defaultLunchReleaseSunThu = 16 * 60 + 30;

/// Lunch, Friday: 1:30 PM.
const defaultLunchReleaseFri = 13 * 60 + 30;

/// Dinner, Sunday to Thursday: 10:30 PM.
const defaultDinnerReleaseSunThu = 22 * 60 + 30;

/// The last minute of a day, the latest a release time may be set to.
const lastMinuteOfDay = 23 * 60 + 59;

/// Every rule that may be changed, in the order the Rules page shows them. The defaults are the values the
/// code used before this list existed.
final List<SettingDefinition> settingsRegistry = [
  SettingDefinition(
    key: SettingKeys.viewPoints,
    group: _interest,
    label: 'Opening a listing',
    help:
        'Points a student\'s interest in a category gains when they open a '
        'listing in it, at most once per listing a day.',
    kind: SettingKind.decimal,
    unit: 'points',
    defaultValue: viewPoints,
    min: 0,
    max: 20,
  ),
  SettingDefinition(
    key: SettingKeys.bookmarkPoints,
    group: _interest,
    label: 'Bookmarking',
    help:
        'Points gained when a student bookmarks a listing or a service in the '
        'category.',
    kind: SettingKind.decimal,
    unit: 'points',
    defaultValue: bookmarkPoints,
    min: 0,
    max: 20,
  ),
  SettingDefinition(
    key: SettingKeys.conversationPoints,
    group: _interest,
    label: 'Starting a chat',
    help:
        'Points gained when a student starts a chat about a listing, a '
        'service or a Looking For post in the category.',
    kind: SettingKind.decimal,
    unit: 'points',
    defaultValue: conversationPoints,
    min: 0,
    max: 20,
  ),
  SettingDefinition(
    key: SettingKeys.bidPoints,
    group: _interest,
    label: 'Placing a bid',
    help: 'Points gained for each accepted bid on an auction in the category.',
    kind: SettingKind.decimal,
    unit: 'points',
    defaultValue: bidPoints,
    min: 0,
    max: 20,
  ),
  SettingDefinition(
    key: SettingKeys.requestPostPoints,
    group: _interest,
    label: 'Posting a Looking For request',
    help:
        'Points gained when a student posts a Looking For request in the '
        'category.',
    kind: SettingKind.decimal,
    unit: 'points',
    defaultValue: requestPostPoints,
    min: 0,
    max: 20,
  ),
  SettingDefinition(
    key: SettingKeys.interestHalfLifeDays,
    group: _interest,
    label: 'How fast interest fades',
    help:
        'After this many days without new points, a student\'s interest in a '
        'category counts half as much.',
    kind: SettingKind.days,
    unit: 'days',
    defaultValue: defaultInterestHalfLife.inDays,
    min: 1,
    max: 365,
  ),
  SettingDefinition(
    key: SettingKeys.unlistedRetentionDays,
    group: _keeping,
    label: 'Keeping an unlisted post',
    help:
        'Days an unlisted listing or service is kept, so it can be put back, '
        'before it is deleted for good.',
    kind: SettingKind.days,
    unit: 'days',
    defaultValue: unlistedRetention.inDays,
    min: 1,
    max: 365,
  ),
  SettingDefinition(
    key: SettingKeys.expiryWarningDays,
    group: _keeping,
    label: 'Days before a Looking For post ends that its owner is warned',
    help:
        'An open Looking For post ends by itself 30 days after it was posted '
        'or renewed. Its owner is sent one notice this many days before, in '
        'time to renew it.',
    kind: SettingKind.days,
    unit: 'days',
    defaultValue: 3,
    min: 1,
    max: 14,
  ),
  SettingDefinition(
    key: SettingKeys.cleanupDeletesOn,
    group: _keeping,
    label:
        'The hourly clean-up deletes what is past its date (1), or only '
        'counts it (0)',
    help:
        '1: every hour LCM deletes for good what is past its date, such as a '
        'listing or a service taken down longer ago than the rule above '
        'allows. 0: it deletes nothing, warns nobody, and only writes its '
        'counts in the server\'s log. The first run after the server starts '
        'only counts, whatever is set here.',
    kind: SettingKind.whole_number,
    unit: '(1 on, 0 off)',
    defaultValue: 1,
    min: 0,
    max: 1,
  ),
  SettingDefinition(
    key: SettingKeys.spotlightMinRatings,
    group: _ratings,
    label: 'Ratings before an average shows',
    help:
        'The fewest ratings a service needs before students see its average. '
        'Below that they see only how many ratings it has.',
    kind: SettingKind.whole_number,
    unit: 'ratings',
    defaultValue: 3,
    min: 1,
    max: 20,
  ),
  SettingDefinition(
    key: SettingKeys.answerBar,
    group: _matching,
    label: 'Already on LCM? match bar',
    help:
        'The match score a listing or service needs before the "Already on '
        'LCM?" check shows it to a student posting a request. The score is how '
        'close in meaning the two are, less how close the request is to posts '
        'in general, with the category head start. Higher shows fewer, surer '
        'matches; lower catches more but shows more that do not fit.',
    kind: SettingKind.decimal,
    unit: 'score',
    defaultValue: defaultAnswerBar,
    min: 0,
    max: 1,
  ),
  SettingDefinition(
    key: SettingKeys.answerSpread,
    group: _matching,
    label: 'Shown beside the best match',
    help:
        'How far below the best match a listing or service may score and '
        'still be shown with it. Smaller shows only the near-ties of the best '
        'match; 1 shows everything above the bar, five at most.',
    kind: SettingKind.decimal,
    unit: 'score',
    defaultValue: defaultAnswerSpread,
    min: 0,
    max: 1,
  ),
  SettingDefinition(
    key: SettingKeys.sellerBar,
    group: _matching,
    label: 'Students looking for this: match bar',
    help:
        'The match score an open request needs before the student who just '
        'posted a listing or service is shown it as someone to message.',
    kind: SettingKind.decimal,
    unit: 'score',
    defaultValue: defaultSellerBar,
    min: 0,
    max: 1,
  ),
  SettingDefinition(
    key: SettingKeys.alertBar,
    group: _matching,
    label: 'Match alert bar',
    help:
        'The match score a new listing or service needs against an open '
        'request before its requester is sent a notice. Kept higher than the '
        'other bars, because a notice interrupts.',
    kind: SettingKind.decimal,
    unit: 'score',
    defaultValue: defaultAlertBar,
    min: 0,
    max: 1,
  ),
  SettingDefinition(
    key: SettingKeys.alertsPerDay,
    group: _matching,
    label: 'Match alerts a day',
    help:
        'The most match notices one student is sent in 24 hours. 0 turns the '
        'match alert off.',
    kind: SettingKind.whole_number,
    unit: 'notices',
    defaultValue: defaultAlertsPerDay,
    min: 0,
    max: 50,
  ),
  SettingDefinition(
    key: SettingKeys.categoryHeadStart,
    group: _matching,
    label: 'Category head start',
    help:
        'Added to the match score of a listing or service in the request\'s '
        'own top-level category, and taken off one of the other kind (an item '
        'for a request filed under services, or a service for an item).',
    kind: SettingKind.decimal,
    unit: 'score',
    defaultValue: defaultCategoryHeadStart,
    min: 0,
    max: 0.3,
  ),
  SettingDefinition(
    key: SettingKeys.besidePenalty,
    group: _matching,
    label: 'Beside the point',
    help:
        'Taken off the match score of a thing that only matches what a '
        'request is FOR: the AirPods, when the request is "a case for my '
        'airpods". 1 never shows such a thing; 0 switches the rule off.',
    kind: SettingKind.decimal,
    unit: 'score',
    defaultValue: defaultBesidePenalty,
    min: 0,
    max: 1,
  ),
  SettingDefinition(
    key: SettingKeys.wordShare,
    group: _matching,
    label: 'Word match when meaning is down',
    help:
        'Only when the embedder cannot be reached: the share of a request '
        'title\'s words a listing\'s title must hold to be shown. Above one '
        'half, so a two-word request needs both words.',
    kind: SettingKind.decimal,
    unit: 'share',
    defaultValue: defaultWordShare,
    min: 0.34,
    max: 1,
  ),
  SettingDefinition(
    key: SettingKeys.lunchReleaseSunThu,
    group: _meals,
    label: 'Lunch release time, Sunday to Thursday',
    help:
        'When an unclaimed lunch becomes free for everyone on those days, on '
        'the college\'s clock (New York), as minutes after midnight: 4:30 PM '
        'is 16 x 60 + 30 = 990. A lunch given on LCM ends by itself at this '
        'time. A meal already given keeps the time it was given with.',
    kind: SettingKind.whole_number,
    unit: 'minutes after midnight',
    defaultValue: defaultLunchReleaseSunThu,
    min: 0,
    max: lastMinuteOfDay,
  ),
  SettingDefinition(
    key: SettingKeys.lunchReleaseFri,
    group: _meals,
    label: 'Lunch release time, Friday',
    help:
        'The same for Friday\'s lunch: 1:30 PM is 13 x 60 + 30 = 810. There '
        'is no dinner on Friday and no meal on Saturday.',
    kind: SettingKind.whole_number,
    unit: 'minutes after midnight',
    defaultValue: defaultLunchReleaseFri,
    min: 0,
    max: lastMinuteOfDay,
  ),
  SettingDefinition(
    key: SettingKeys.dinnerReleaseSunThu,
    group: _meals,
    label: 'Dinner release time, Sunday to Thursday',
    help:
        'When an unclaimed dinner becomes free for everyone on those days: '
        '10:30 PM is 22 x 60 + 30 = 1350. A dinner given on LCM ends by '
        'itself at this time.',
    kind: SettingKind.whole_number,
    unit: 'minutes after midnight',
    defaultValue: defaultDinnerReleaseSunThu,
    min: 0,
    max: lastMinuteOfDay,
  ),
  SettingDefinition(
    key: SettingKeys.oneClaimPerMeal,
    group: _meals,
    label: 'One claimed meal per meal time',
    help:
        '1: a student holds at most one claimed lunch and one claimed dinner '
        'at a time, and must release one to claim another. 0 switches the '
        'rule off, so a student may claim any number.',
    kind: SettingKind.whole_number,
    unit: '(1 on, 0 off)',
    defaultValue: 1,
    min: 0,
    max: 1,
  ),
  SettingDefinition(
    key: SettingKeys.staffInviteDays,
    group: _staff,
    label: 'How long a staff invitation lasts',
    help:
        'Days the link in a staff invitation email keeps working. After that '
        'the invitation shows as expired, and a developer can send it again, '
        'which starts the days over.',
    kind: SettingKind.days,
    unit: 'days',
    defaultValue: 7,
    min: 1,
    max: 30,
  ),
];

/// The rule named [key], or null when there is none.
SettingDefinition? settingDefinition(String key) {
  for (final definition in settingsRegistry) {
    if (definition.key == key) return definition;
  }
  return null;
}
