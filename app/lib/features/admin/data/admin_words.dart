// The words the dashboards use for numbers and times: "48.3 MB", "2.1 %", "3 minutes ago", "2 Dec 2026, 2:05 PM",
// "3 listings, 2 conversations and 14 messages". Plain functions with no screen in them, so a test checks each one.
//
// Why here and not a package: every dependency is pinned and chosen on purpose (app/README.md), and these few rules
// are short enough to read.
import '../../../core/demo/outcome.dart';
import '../../../core/util/words.dart';
import 'admin_models.dart';

// The words every dashboard shares (a count, a plural, a date, "3 minutes ago") are in core/util/words.dart, where a
// student's business dashboard reads the same ones. They are handed on from here, so the staff and developer
// dashboards keep finding all their words in one place.
export '../../../core/util/words.dart';

/// The sentence for a request that did not get through at all (no connection, a network filter, no answer). The
/// server wrote no sentence for these, because nothing answered. The words themselves are kept with the outcomes
/// (core/demo/outcome.dart), where a student's business dashboard reads the same ones.
String sentenceForFailure(Failed failed) => failed.plainSentence;

/// What goes under a list the server cut short: "Showing 50 of 213. Narrow the search to see the rest."
String cappedListWords(int shown, int total) =>
    'Showing ${countWords(shown)} of ${countWords(total)}. Narrow the search to see the rest.';

/// How many rows a list holds, for the top of its table: "17 students", or "50 of 66 services" when more match than
/// the server sent.
String listCountWords(int shown, int total, String one, [String? many]) =>
    total > shown ? '${countWords(shown)} of ${plural(total, one, many)}' : plural(shown, one, many);

/// A size in bytes as people say it: "512 bytes", "4.0 KB", "48.3 MB", "1.2 GB". A kilobyte here is 1,024 bytes, the
/// way AWS counts storage.
String bytesWords(int bytes) {
  if (bytes < 1024) return plural(bytes, 'byte');
  const List<String> units = <String>['KB', 'MB', 'GB', 'TB'];
  double size = bytes / 1024;
  int unit = 0;
  while (size >= 1024 && unit < units.length - 1) {
    size /= 1024;
    unit += 1;
  }
  return '${size.toStringAsFixed(1)} ${units[unit]}';
}

/// A fraction as a percent: 0.0213 → "2.1 %", 0 → "0 %". Null (no figure yet) → "no figure yet".
String percentWords(double? fraction) {
  if (fraction == null) return 'no figure yet';
  final double percent = fraction * 100;
  final String text = percent == percent.roundToDouble() ? percent.toStringAsFixed(0) : percent.toStringAsFixed(1);
  return '$text %';
}

/// A number that may carry a fraction, without a pointless ".0": 14.0 → "14", 3.42 → "3.4".
String numberWords(double n) => n == n.roundToDouble() ? countWords(n.round()) : n.toStringAsFixed(1);

/// Money kept as whole cents: 4000 → "$40", 1250 → "$12.50".
String dollarsFromCents(int cents) {
  final int dollars = cents ~/ 100;
  final int rest = cents % 100;
  return rest == 0 ? '\$${countWords(dollars)}' : '\$${countWords(dollars)}.${rest.toString().padLeft(2, '0')}';
}

/// What becomes of an auction taken off the board: the sentence LCM refuses its "Put back" with, word for word. The
/// dashboard says it before the fact too, wherever it offers to unlist one, in place of the 30 days other listings
/// have.
const String unlistedAuctionStaysWords =
    'An unlisted auction cannot be put back: its auction is over. The seller can post it again.';

/// Why an auction with bids is not unlisted, and not deleted: the sentences LCM refuses with, word for word.
const String auctionHasBidsDashboardWords = 'This auction has bids. Use Cancel auction, which tells its bidders.';
const String openAuctionHasBidsWords =
    'This auction has bids. Cancel it first, which tells its bidders, or wait until it has closed.';

/// Why a student whose auction has bids is not deleted: the sentence LCM refuses with, word for word.
const String studentHasOpenAuctionWords =
    'This student has an open auction with bids. Cancel it first, which tells its bidders, or wait until it has '
    'closed.';

/// What a listing costs, in words.
String priceWords(ListingRow listing) => switch (listing.sale) {
  AdminSaleKind.free => 'Free',
  AdminSaleKind.auction => 'Auction',
  AdminSaleKind.priced => listing.priceCents == null ? 'Priced' : dollarsFromCents(listing.priceCents!),
};

/// The first seven characters of a commit's name, which is how people quote one.
String shortCommit(String commit) => commit.length <= 7 ? commit : commit.substring(0, 7);

/// The health card's sentence about the build.
String freshnessWords(BuildFreshness freshness) => switch (freshness) {
  BuildFreshness.upToDate => 'Up to date',
  BuildFreshness.newerOnGitHub => 'A newer build is on GitHub',
  BuildFreshness.unknown => 'Unknown',
};

/// One purge count as words: PurgeCount('listings', 3) → "3 listings"; PurgeCount('students', 1) → "1 student". The
/// server names every kind in the plural.
String purgeCountWords(PurgeCount count) {
  final String what = count.rows == 1 && count.what.endsWith('s')
      ? count.what.substring(0, count.what.length - 1)
      : count.what;
  return '${countWords(count.rows)} $what';
}

/// What a delete removes, as one line: "3 listings, 2 conversations and 14 messages". "nothing" when it is empty.
String purgeWords(List<PurgeCount> counts) =>
    counts.isEmpty ? 'nothing' : listInWords(<String>[for (final PurgeCount c in counts) purgeCountWords(c)]);

/// AWS's status word with a capital, for a chip: "available" → "Available", "backing-up" → "Backing up".
String statusChipWords(String status) {
  final String spaced = status.replaceAll('-', ' ').replaceAll('_', ' ').trim();
  return spaced.isEmpty ? 'Unknown' : '${spaced[0].toUpperCase()}${spaced.substring(1).toLowerCase()}';
}

/// An alarm's state in plain words.
String alarmStateWords(String state) => switch (state) {
  'OK' => 'OK',
  'ALARM' => 'In alarm',
  'INSUFFICIENT_DATA' => 'Not enough data yet',
  _ => statusChipWords(state),
};

/// A job queue's name as the page says it: "notification" → "Notification queue". A queue the app does not know
/// yet is named by its own word.
String queueNameWords(String key) => switch (key) {
  'notification' => 'Notification queue',
  'image' => 'Image queue',
  _ => '${statusChipWords(key)} queue',
};

/// What a job queue carries, in one line.
String queueCarriesWords(String key) => switch (key) {
  'notification' => 'Push alerts and the timed clean-up jobs.',
  'image' => 'Photo resizing.',
  _ => 'Jobs LCM does in the background.',
};

/// How the server starts the part of a queue's problem sentence that is about its dead-letter queue (ops_service.dart
/// on the server). A sentence that starts with it means the queue itself WAS read and only its dead-letter queue was
/// not.
const String deadLetterProblemLead = 'Its dead-letter queue: ';

/// The one quiet line for a queue that does not exist yet.
const String queueNotSetUpWords =
    'Not set up yet. This queue is created with the photos update. Nothing is wrong.';

/// A stretch of time in whole units, for how long a job has waited: "42 seconds", "3 minutes", "2 hours", "5 days".
String waitWords(int seconds) {
  if (seconds < 60) return plural(seconds < 0 ? 0 : seconds, 'second');
  if (seconds < 3600) return plural(seconds ~/ 60, 'minute');
  if (seconds < 86400) return plural(seconds ~/ 3600, 'hour');
  return plural(seconds ~/ 86400, 'day');
}

/// How long a queue's oldest waiting job has waited. With no reading: "Nothing is waiting" when the queue is empty,
/// "No reading yet" when jobs wait and AWS has not reported their age.
String oldestJobWords(QueueFigures queue) {
  final int? age = queue.oldestAgeSeconds;
  if (age != null) return waitWords(age);
  return queue.waiting == 0 ? 'Nothing is waiting' : 'No reading yet';
}

/// The warning under a dead-letter queue that holds [jobs] jobs.
String failedJobsWords(int jobs) =>
    jobs == 1 ? 'This job failed five times and needs a look.' : 'These jobs failed five times and need a look.';

/// A queue's state in a word or two, for its chip.
String queueStateWords(QueueFigures queue) {
  if (!queue.configured) return 'Not set up yet';
  if (queue.problem != null) return 'Not read';
  return queue.hasFailedJobs ? 'Needs a look' : 'OK';
}

// ─── Matching by meaning ──────────────────────────────────────────────────────────────────────────────────────────

/// What the Matching card is for, in one sentence.
const String matchingPurposeWords =
    'This is what lets “Is it already on LCM?” and the match alerts compare what things mean, not only the words '
    'they share.';

/// The quiet sentences at the card's foot: what its two words (embedder, vector) mean, what "out of date" means, and
/// that the button is not the only way a vector gets made.
const String matchingNoteWords =
    'A small model, the embedder, turns the words of each listing, service and Looking For post into a list of '
    'numbers, its vector; two things with close numbers mean alike. A vector is out of date when its words, or the '
    'model, changed after it was made. LCM embeds new and changed things by itself; the button does it now for '
    'whatever is left.';

/// The card on a server with no embedder: what LCM does instead.
const String matchingNotSetUpWords =
    'No embedder is set up on this server. Until one is, LCM compares the words themselves, not their meaning.';

/// The card while the embedder is set up but silent.
const String matchingNotAnsweringWords =
    'The embedder is set up but did not answer just now. Nothing is lost: what is missing is embedded once it '
    'answers again.';

/// The embedder's state in a word or two: for its fact row and its chip.
String embedderStateWords(MatchingStatus status) =>
    !status.configured ? 'Not set up' : (status.answering ? 'Answering' : 'Not answering');

/// The headings of the counts: what the rows count ("Vectors"), then its three states.
const String matchingCountsHeading = 'Vectors';
const String matchingCurrentHeading = 'Up to date';
const String matchingOutOfDateHeading = 'Out of date';
const String matchingMissingHeading = 'Missing';

/// One kind's three counts in words: "10 vectors up to date, 1 out of date, 2 missing." What a screen reader says
/// after the kind's name, and what its row says at text sizes too large for three columns.
String matchingCountWords(MatchingCount c) =>
    '${plural(c.current, 'vector')} up to date, ${countWords(c.outOfDate)} out of date, '
    '${countWords(c.missing)} missing.';

/// The button, at rest and while its run is on its way. It redoes out-of-date vectors too, and says so (2026-12-17).
const String matchingFillLabel = 'Embed what is missing or out of date';
const String matchingFillRunningLabel = 'Embedding…';

/// The line under the counts while a run is on its way.
const String matchingFillRunningWords =
    'Embedding what is missing or out of date. A long list can take a minute or two.';

/// How long a run took: "under a second", "1.4 seconds", "12 seconds", "2 minutes".
String tookWords(int milliseconds) {
  if (milliseconds < 1000) return 'under a second';
  if (milliseconds < 10000) {
    final double seconds = milliseconds / 1000;
    final String text = seconds == seconds.roundToDouble() ? seconds.toStringAsFixed(0) : seconds.toStringAsFixed(1);
    return text == '1' ? '1 second' : '$text seconds';
  }
  if (milliseconds < 90000) return plural((milliseconds / 1000).round(), 'second');
  return plural((milliseconds / 60000).round(), 'minute');
}

/// What a run of the button did, in one sentence: "Embedded 4 in 1.1 seconds: 2 listings, 1 service and 1 Looking
/// For post." Nothing to do, and no embedder, each have a sentence of their own.
String matchingFillWords(MatchingFill fill) {
  if (!fill.ran) return 'Nothing was embedded: no embedder is set up on this server.';
  final int made = fill.embedded;
  if (made == 0 && fill.failed == 0) {
    return 'Nothing was missing: every listing, service and Looking For post already has an up-to-date vector.';
  }
  if (made == 0) return 'Nothing was embedded.';
  final List<String> parts = <String>[
    for (final MatchingFillLine k in fill.kinds)
      if (k.embedded > 0) plural(k.embedded, k.kind.one, k.kind.many),
  ];
  return 'Embedded ${countWords(made)} in ${tookWords(fill.milliseconds)}: ${listInWords(parts)}.';
}

/// The red sentence when a run left some unmade, or null when it left none.
String? matchingFillFailedWords(MatchingFill fill) => fill.failed == 0
    ? null
    : '${countWords(fill.failed)} could not be embedded: the embedder did not answer. Press the button to try '
          '${fill.failed == 1 ? 'it' : 'them'} again.';

/// The activity log's sentence for a run, word for word the server's.
String matchingFillLogWords(MatchingFill fill) => fill.ran
    ? 'Embedded what was missing or out of date: ${fill.embedded} vectors made'
          '${fill.failed == 0 ? '' : ', ${fill.failed} not made (the embedder did not answer)'}.'
    : 'Embedded nothing: no embedder is set up.';

/// A number without a pointless ".0", as the rules write theirs: 20.0 is "20", 2.5 is "2.5".
String ruleNumberWords(num n) => n == n.roundToDouble() ? n.round().toString() : n.toString();

/// A rule's value with its unit: "3 points", "1 point", "30 days", "1 day", "2.5 points".
String ruleAmountWords(String value, String unit) =>
    '$value ${value == '1' && unit.endsWith('s') ? unit.substring(0, unit.length - 1) : unit}';

/// The range a rule may move in: "0 to 20", "1 to 365".
String ruleRangeWords(RuleRow rule) => '${ruleNumberWords(rule.min)} to ${ruleNumberWords(rule.max)}';

/// What a rule takes, inside a sentence: "a number", "a whole number", "a whole number of days".
String ruleKindWords(RuleKind kind) => switch (kind) {
  RuleKind.wholeNumber => 'a whole number',
  RuleKind.decimal => 'a number',
  RuleKind.days => 'a whole number of days',
};

/// The number [typed] stands for if it is of the rule's kind and inside its range, or null. A whole number or a
/// number of days takes no decimal point; a decimal takes either. The server checks the same again.
num? ruleNumberFrom(RuleRow rule, String typed) {
  final String clean = typed.trim();
  if (clean.isEmpty || clean.length > 20) return null;
  final num? n = rule.kind == RuleKind.decimal ? double.tryParse(clean) : int.tryParse(clean);
  if (n == null || !n.isFinite || n < rule.min || n > rule.max) return null;
  return n;
}

/// The sentence for a value a rule does not take, worded as the server words its own refusal: "Bookmarking takes
/// a number from 0 to 20."
String ruleRefusalWords(RuleRow rule) =>
    '${rule.label} takes ${ruleKindWords(rule.kind)} from ${ruleRangeWords(rule)}.';

/// The five reasons the "Turn down" sheet offers at one tap. Each is a whole sentence the service's owner can act
/// on. (The demo build's turned-down services were given three of these.)
const List<String> turnDownReasons = <String>[
  'This is not a student service.',
  'The description needs more detail.',
  'The price or hours are missing.',
  'You already have a service like this one.',
  'This is not allowed on LCM.',
];

// ─── Majors ─────────────────────────────────────────────────────────────────────────────────────────────────────────

/// The activity log's words for the six changes of the list of majors, the server's own (majors_service.dart). The
/// practice copy writes the same ones, through these names.
const String majorAddAction = 'major.add';
const String majorUpdateAction = 'major.update';
const String majorReorderAction = 'major.reorder';
const String majorRetireAction = 'major.retire';
const String majorReopenAction = 'major.reopen';
const String majorMergeAction = 'major.merge';

// ─── College staff invitations ────────────────────────────────────────────────────────────────────────────────────

/// The activity log's words for the four invitation actions, the server's own (staff_invite_service.dart). The
/// practice copy writes the same ones, through these names.
const String staffInviteAction = 'staff.invite';
const String staffInviteResendAction = 'staff.invite_resend';
const String staffInviteWithdrawAction = 'staff.invite_withdraw';
const String staffInviteAcceptAction = 'staff.invite_accept';

/// The line beside the role control: staff are never made from a student (the server refuses it in these words).
const String staffJoinByInvitationWords = 'College staff join by invitation.';

/// The sentence under the invitation form.
const String staffInviteFormNoteWords =
    'They get an email with a link to set a password. Staff review services and ratings; they do not buy, sell or '
    'post.';

/// An invitation's state as one word, for its chip.
String staffInviteStateWords(StaffInviteState state) => switch (state) {
  StaffInviteState.waiting => 'Waiting',
  StaffInviteState.accepted => 'Accepted',
  StaffInviteState.expired => 'Expired',
  StaffInviteState.withdrawn => 'Withdrawn',
};

/// What the list says in place of when an invitation was last sent, when its email never went out.
const String staffInviteNotSentWords = 'Email not sent';

/// What an activity-log line did, in words. The log keeps a fixed word per action ("database.stop"); one the app
/// does not know yet is shown as it is.
String auditActionWords(String action) => switch (action) {
  'database.stop' => 'Stopped the database',
  'database.start' => 'Started the database',
  'database.snapshot' => 'Saved a database snapshot',
  'email.add_tester' => 'Added a tester address',
  'college.add' => 'Added a college',
  'college.view' => 'Changed which college they browse',
  'student.role' => 'Changed a role',
  'student.close' => 'Closed an account',
  'student.reopen' => 'Reopened an account',
  'student.delete' => 'Deleted a student',
  'listing.unlist' => 'Unlisted a listing',
  'listing.restore' => 'Put a listing back',
  'listing.delete' => 'Deleted a listing',
  'auction.cancel' => 'Canceled an auction',
  'service.approve' => 'Approved a service',
  'service.reject' => 'Turned down a service',
  'service.unlist' => 'Took a service down',
  'service.restore' => 'Put a service back',
  'service.delete' => 'Deleted a service',
  'request.close' => 'Closed a Looking For post',
  'request.delete' => 'Deleted a Looking For post',
  'rating.remove' => 'Removed a rating',
  'rating.restore' => 'Restored a rating',
  'rating.keep' => 'Kept a reported rating',
  'login.delete' => 'Removed a sign-in',
  'login.resend_verification' => 'Sent a verification email again',
  staffInviteAction => 'Invited a staff member',
  staffInviteResendAction => 'Sent a staff invitation again',
  staffInviteWithdrawAction => 'Withdrew a staff invitation',
  staffInviteAcceptAction => 'Accepted a staff invitation',
  'category.add' => 'Added a category',
  'category.update' => 'Changed a category',
  'category.reorder' => 'Reordered categories',
  'category.retire' => 'Retired a category',
  'category.reopen' => 'Brought a category back',
  majorAddAction => 'Added a major',
  majorUpdateAction => 'Renamed a major',
  majorReorderAction => 'Reordered majors',
  majorRetireAction => 'Retired a major',
  majorReopenAction => 'Brought a major back',
  majorMergeAction => 'Merged two majors',
  'meal_dish.add' => 'Added a dish to the meal menu',
  'meal_dish.update' => 'Changed a dish on the meal menu',
  'meal_dish.on' => 'Switched a dish on',
  'meal_dish.off' => 'Switched a dish off',
  'meal_dish.reorder' => 'Reordered the meal menu',
  'setting.change' => 'Changed a rule',
  'setting.reset' => 'Put a rule back to its default',
  'activity.reset' => 'Emptied the all-time activity chart',
  'email.failed' => 'Could not email the developers',
  'matching.fill' => 'Embedded what was missing',
  'demo.populate' => 'Loaded the test-data college',
  'demo.clear' => 'Cleared the test-data college',
  _ => action,
};
