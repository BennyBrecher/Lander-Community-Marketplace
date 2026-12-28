// The hourly clean-up: one timer inside the server that deletes what is past its date and warns the owner of a
// Looking For post that is about to end (SDD decision D9; 5.5, table T-retention). It decides nothing itself: every
// row carries its own date, and each step is a method of the module that owns the rows. This file is only the
// order of the steps, the timer, and the lines in the server's log.
//
// A delete here is final, so three things stand between a start and the first delete:
// - THE FIRST RUN AFTER EVERY START ONLY COUNTS. It finds what it would act on with the same queries and the same
//   checks under lock as a real run, changes nothing, and prints what it would have done. The next run, an hour
//   later, is the first that deletes. A run that ended before it could count (step 1 or 2 failed) printed no
//   counts, so the run after it is still the counting one.
// - EACH STEP DELETES ONLY ONCE ITS OWN COUNT WAS PRINTED. A step that failed while the others counted printed no
//   count. In the next run the others delete and that step alone only counts, in a line of its own; it deletes
//   the run after. A step that fails every time never deletes, and never keeps the others from their work.
// - THE RULES PAGE CAN HOLD IT AT COUNTING: with the rule "The hourly clean-up deletes what is past its date (1),
//   or only counts it (0)" at 0, every run only counts. So does a run that finds anything but 1 stored for that
//   rule: a text a hand wrote into the table and nobody can read counts as 0, never as 1.
//
// No advisory lock: one server process runs, and every delete checks its row again under a row lock, so two
// processes would not delete twice either (the auctions' closer settled the same, listings/auction_closer.dart).
//
// The lines never hold a title, a name or a message: counts, ids and the type of an error only.
import 'dart:async';

import 'package:serverpod/serverpod.dart';

import '../admin/activity_service.dart';
import '../businesses/business_service.dart';
import '../businesses/looking_for_service.dart';
import '../listings/listings_service.dart';
import '../meals/meals_service.dart';
import '../messaging/messaging_service.dart';
import '../recommendations/recommendations_service.dart';
import '../requests/requests_service.dart';
import '../settings/settings_registry.dart';
import '../settings/settings_service.dart';
import 'housekeeping.dart';
import 'schema_extras.dart';

abstract final class Housekeeper {
  static const _settings = SettingsService();

  /// The work of each step; a test replaces it to make one step fail.
  static HousekeeperSteps steps = const HousekeeperSteps();

  static Timer? _firstRun;
  static Timer? _laterRuns;
  static bool _started = false;
  static bool _running = false;

  /// True once a run since the last start has printed the first run's line. Until then nothing is deleted.
  static bool _counted = false;

  /// The steps whose count was printed since the last start, by the names they are printed under. A step deletes
  /// only once its own name is here: a count that failed is no count.
  static final Set<String> _countedSteps = {};

  /// Counts the starts, so a run that outlives a [stop] does no more work and clears no flag of a later start.
  static int _startCount = 0;

  /// Starts the timer: once [first] after the start, then [every] so often. It returns at once.
  static void start(
    Serverpod pod, {
    Duration first = const Duration(seconds: 90),
    Duration every = const Duration(hours: 1),
  }) {
    if (_started) return;
    _started = true;
    _counted = false;
    _countedSteps.clear();
    _startCount++;
    Housekeeping.say(
      'LCM housekeeper: started. First run in ${first.inSeconds} seconds, '
      'then every ${every.inSeconds} seconds.',
    );
    _firstRun = Timer(first, () => _run(pod));
    _laterRuns = Timer.periodic(every, (_) => _run(pod));
  }

  /// Stops the timer. A run that is under way finishes the step it is in and does no more.
  static void stop() {
    _firstRun?.cancel();
    _laterRuns?.cancel();
    _firstRun = null;
    _laterRuns = null;
    _started = false;
    _running = false;
    _counted = false;
    _countedSteps.clear();
    _startCount++;
  }

  /// One run in a session of its own, one at a time. Nothing it throws can reach the server.
  static void _run(Serverpod pod) {
    if (_running) {
      Housekeeping.complain(
        'LCM housekeeper: the last run is still going, skipped.',
      );
      return;
    }
    _running = true;
    final startedAs = _startCount;
    bool stopped() => startedAs != _startCount;
    runZonedGuarded(
      () async {
        Session? session;
        try {
          // Logging is off: a session an hour would add a row an hour to Serverpod's own session log.
          session = await pod.createSession(enableLogging: false);
          // Stopped while the session was being opened: this run does nothing.
          if (stopped()) return;
          final run = await runOnce(
            session,
            firstSinceStart: !_counted,
            counted: _countedSteps,
            stopped: stopped,
          );
          // Its lines are printed. From the next run on the rule decides for each step that counted in this one.
          // A step that failed printed no count, and neither did a run that was stopped on the way.
          if (run != null && !stopped()) {
            _countedSteps.addAll(run.countedNow);
            if (run.countOnly) _counted = true;
          }
        } finally {
          try {
            await session?.close();
          } catch (_) {
            // Nothing more can be done; the next run opens a session of its own.
          }
          if (!stopped()) _running = false;
        }
      },
      // The error's type, never its text: a database error can quote the values of the failed statement.
      (error, stackTrace) => Housekeeping.complain(
        'LCM housekeeper: the run failed: ${error.runtimeType}.',
      ),
    );
  }

  /// One run, step by step, in [session]: the timer's work, and the door for tests. With [firstSinceStart], or
  /// with the rule cleanup.deletes_on at 0, it only counts. Otherwise a step deletes when its name is in
  /// [counted], the steps whose count was printed since the start, and only counts when it is not. Returns what
  /// the run did or counted, or null when it ended before step 3 (it then printed why) or was [stopped] on the way.
  ///
  /// The order matters. The database extras come first: without the search table's trigger a listing cannot be
  /// deleted. The lifetime chart is settled next: it counts a day's listings and messages from live rows until
  /// the day is written down, and a delete before that would lose the count for good. So when either of the two
  /// fails, the run ends. Every later step stands alone: one that fails is printed and the next one runs.
  /// Chats go before listings, services and meals. A chat is held while the listing, the service or the meal it
  /// is about still exists, and a count deletes none of those. With the chats first, the chats a count names are
  /// the ones the next run deletes; a chat that run frees by deleting its listing goes an hour later. The steps
  /// run one after another, never side by side: the pool has ten connections.
  static Future<HousekeeperRun?> runOnce(
    Session session, {
    required bool firstSinceStart,
    required Set<String> counted,
    bool Function()? stopped,
  }) async {
    // Both rules are read here, before any transaction opens: no setting is read while one is open.
    final bool deletesOn;
    final int warningDays;
    try {
      deletesOn = await _deletesOn(session);
      warningDays = await _settings.wholeNumber(
        session,
        SettingKeys.expiryWarningDays,
      );
    } catch (error) {
      _stepFailed('the rules', error);
      return null;
    }
    // Steps 1 and 2. They write what a start writes too, so a count-only run runs them as well.
    try {
      await steps.databaseExtras(session);
    } catch (error) {
      _stepFailed('the database extras', error);
      return null;
    }
    try {
      await steps.lifetimeChart(session);
    } catch (error) {
      _stepFailed('the lifetime chart', error);
      return null;
    }

    final countOnly = firstSinceStart || !deletesOn;
    final counts = HousekeeperCounts();
    final failed = <String>[];
    final countedNow = <String>[];
    final lateLines = <String>[];

    // One of steps 3 to 9, in a try and catch of its own. [work] is told whether to count only. [deletes] is the
    // word for one of what the step deletes; the warnings delete nothing.
    Future<void> step(
      String name,
      Future<int> Function(bool only) work,
      void Function(int count) keep, {
      String? deletes,
    }) async {
      if (stopped?.call() ?? false) return;
      // Late: this run deletes, but no count of this step was printed since the start, because the step failed
      // while the others counted. It counts once more and its count gets a line of its own.
      final late = !countOnly && !counted.contains(name);
      try {
        final count = await work(countOnly || late);
        if (late) {
          final would = deletes == null
              ? 'Would warn $count.'
              : 'Would delete ${HousekeeperRun._some(count, deletes)}.';
          lateLines.add(
            'LCM housekeeper: $name had no count yet, so it only counted. '
            '$would',
          );
        } else {
          keep(count);
        }
        if (countOnly || late) countedNow.add(name);
      } catch (error) {
        failed.add(name);
        _stepFailed(name, error);
      }
    }

    await step(
      'the expiry warnings',
      (only) => steps.expiryWarnings(
        session,
        days: warningDays,
        countOnly: only,
      ),
      (count) => counts.warned = count,
    );
    await step(
      'request ids',
      (only) => steps.requestIds(session, countOnly: only),
      (count) => counts.requestIds = count,
      deletes: 'request id',
    );
    await step(
      'listing views',
      (only) => steps.listingViews(session, countOnly: only),
      (count) => counts.views = count,
      deletes: 'view',
    );
    await step(
      'deleted chats',
      (only) => steps.chats(session, countOnly: only),
      (count) => counts.chats = count,
      deletes: 'chat',
    );
    await step(
      'listings',
      (only) => steps.listings(session, countOnly: only),
      (count) => counts.listings = count,
      deletes: 'listing',
    );
    await step(
      'services',
      (only) => steps.services(session, countOnly: only),
      (count) => counts.services = count,
      deletes: 'service',
    );
    await step(
      'old meals',
      (only) => steps.meals(session, countOnly: only),
      (count) => counts.meals = count,
      deletes: 'meal',
    );
    if (stopped?.call() ?? false) return null;

    final run = HousekeeperRun(
      countOnly: countOnly,
      firstSinceStart: firstSinceStart,
      counts: counts,
      failedSteps: failed,
      countedNow: countedNow,
      lateLines: lateLines,
    );
    // A count is always printed: it is what the owner reads. A real run is printed when it did something. A late
    // step's count comes after the line of the steps that deleted, and is printed whatever its number.
    if (countOnly || !counts.nothing) Housekeeping.say(run.line);
    lateLines.forEach(Housekeeping.say);
    return run;
  }

  /// Whether the rule cleanup.deletes_on lets a run delete: only with no value stored, which is the default, 1,
  /// or with exactly the text 1. The stored text itself is read, not the number the Rules page makes of it:
  /// there a text that is no whole number from 0 to 1 reads as the default, and for this one rule the default is
  /// the side that cannot be taken back. The Rules page stores only 0 or 1, so anything else was written by hand,
  /// and it holds the run at counting.
  static Future<bool> _deletesOn(Session session) async {
    final stored = await _settings.internal(
      session,
      SettingKeys.cleanupDeletesOn,
    );
    return stored == null || stored == '1';
  }

  /// The line for a step that failed: its name and the error's type, never the error's text.
  static void _stepFailed(String step, Object error) => Housekeeping.complain(
    'LCM housekeeper: $step failed: ${error.runtimeType}.',
  );
}

/// The steps of one run. Each is a method of the module that owns the rows, takes the session and answers with a
/// count; with countOnly it changes nothing and answers with what it would have done.
class HousekeeperSteps {
  const HousekeeperSteps();

  /// Step 1: the search table and its trigger, the check constraints, the starting rows.
  Future<void> databaseExtras(Session session) => SchemaExtras.ensure(session);

  /// Step 2: the lifetime chart writes down its finished days.
  Future<void> lifetimeChart(Session session) =>
      const ActivityService().settle(session);

  /// Step 3: the warning before a Looking For post ends. [days] is the Rules page's number.
  Future<int> expiryWarnings(
    Session session, {
    required int days,
    required bool countOnly,
  }) => const LookingForService().warnExpiring(
    session,
    days: days,
    countOnly: countOnly,
  );

  /// Step 4: request ids older than a day.
  Future<int> requestIds(Session session, {required bool countOnly}) =>
      const RequestsService().sweepOld(session, countOnly: countOnly);

  /// Step 5: listing views older than two days.
  Future<int> listingViews(Session session, {required bool countOnly}) =>
      const RecommendationsService().sweepListingViews(
        session,
        countOnly: countOnly,
      );

  /// Step 6: chats both students deleted, on which nothing rests any more.
  Future<int> chats(Session session, {required bool countOnly}) =>
      const MessagingService().sweepDeletedByBoth(
        session,
        countOnly: countOnly,
      );

  /// Step 7: taken-down listings past their date. Their chats stay.
  Future<int> listings(Session session, {required bool countOnly}) =>
      const ListingsService().sweepUnlisted(session, countOnly: countOnly);

  /// Step 8: services off the hub past their date. Their chats stay.
  Future<int> services(Session session, {required bool countOnly}) =>
      const BusinessService().sweepUnlisted(session, countOnly: countOnly);

  /// Step 9: meals 30 days past their release time. Their chats stay.
  Future<int> meals(Session session, {required bool countOnly}) =>
      const MealsService().sweepOld(session, countOnly: countOnly);
}

/// What one run deleted and whom it warned, or would have. A step that failed, and a step that only counted
/// while the others deleted, stand here as nothing.
class HousekeeperCounts {
  int listings = 0;
  int services = 0;
  int requestIds = 0;
  int views = 0;
  int chats = 0;

  /// Rows of the three meal tables: meals given, asks for a meal and trade posts.
  int meals = 0;
  int warned = 0;

  bool get nothing =>
      listings + services + requestIds + views + chats + meals + warned == 0;
}

/// One run that got as far as its steps: whether it only counted, its counts, and the steps that failed (a failed
/// step counts as nothing).
class HousekeeperRun {
  const HousekeeperRun({
    required this.countOnly,
    required this.firstSinceStart,
    required this.counts,
    required this.failedSteps,
    this.countedNow = const [],
    this.lateLines = const [],
  });

  /// True when the whole run only counted: the first run since a start, or the rule held it.
  final bool countOnly;
  final bool firstSinceStart;
  final HousekeeperCounts counts;
  final List<String> failedSteps;

  /// The steps that only counted in this run and did not fail, by the names they are printed under: the steps
  /// that may delete from the next run on.
  final List<String> countedNow;

  /// The line of each step that only counted while the others deleted, in the steps' order.
  final List<String> lateLines;

  /// The run's line in the server's log.
  String get line {
    final c = counts;
    final what =
        '${_some(c.listings, 'listing')}, ${_some(c.services, 'service')}, '
        '${_some(c.requestIds, 'request id')}, ${_some(c.views, 'view')}, '
        '${_some(c.chats, 'chat')}, ${_some(c.meals, 'meal')}';
    if (!countOnly) {
      return 'LCM housekeeper: run done. Deleted $what. Warned ${c.warned}.';
    }
    final why = firstSinceStart
        ? 'first run, count only'
        : 'count only, the rule is at 0';
    return 'LCM housekeeper: $why. Would delete $what. Would warn ${c.warned}.';
  }

  /// "1 listing", "2 listings", "0 listings".
  static String _some(int count, String one) =>
      '$count $one${count == 1 ? '' : 's'}';
}
