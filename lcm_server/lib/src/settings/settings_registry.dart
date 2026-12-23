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
  static const spotlightMinRatings = 'ratings.spotlight_min_ratings';
}

const _interest = 'Interest scoring';
const _keeping = 'Keeping posts';
const _ratings = 'Ratings';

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
    key: SettingKeys.spotlightMinRatings,
    group: _ratings,
    label: 'Ratings for the spotlight',
    help:
        'The fewest ratings a service needs before students see its average, '
        'and before it can be the Service Hub\'s spotlight, the best-rated '
        'available service of its college.',
    kind: SettingKind.whole_number,
    unit: 'ratings',
    defaultValue: 3,
    min: 1,
    max: 20,
  ),
];

/// The rule named [key], or null when there is none.
SettingDefinition? settingDefinition(String key) {
  for (final definition in settingsRegistry) {
    if (definition.key == key) return definition;
  }
  return null;
}
