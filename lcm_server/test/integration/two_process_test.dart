// The SDD's CC2 check: equal bids through two real server processes, a late bid through another process, and one
// bounty settled from two. The test starts each process (two_process/bid_child.dart) on its own database, holds the
// row they need, waits until every one is waiting for it, and lets go.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:lcm_server/src/businesses/looking_for_claims.dart';
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

/// One server process the test started.
class _Child {
  _Child._(this._process) {
    _process.stdout
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen((line) {
          if (line == 'CC2 READY') _ready.complete();
          if (line.startsWith('CC2 {')) {
            _answer.complete(
              jsonDecode(line.substring(4)) as Map<String, dynamic>,
            );
          }
        });
    _process.stderr.transform(utf8.decoder).listen(_errors.write);
  }

  static Future<_Child> start(
    ServerpodConfig config,
    Map<String, Object> orders,
  ) async {
    final database = config.database! as PostgresDatabaseConfig;
    return _Child._(
      await Process.start(
        Platform.resolvedExecutable,
        ['test/integration/two_process/bid_child.dart'],
        environment: {
          'LCM_CC2_DB_HOST': database.host,
          'LCM_CC2_DB_PORT': '${database.port}',
          'LCM_CC2_DB_USER': database.user,
          'LCM_CC2_DB_PASSWORD': database.password,
          'LCM_CC2_DB_NAME': database.name,
          for (final MapEntry(:key, :value) in orders.entries)
            'LCM_CC2_$key': '$value',
          'SERVERPOD_SILENCE_LIFECYCLE_MESSAGES': '1',
        },
        workingDirectory: Directory.current.path,
      ),
    );
  }

  final Process _process;
  final _ready = Completer<void>();
  final _answer = Completer<Map<String, dynamic>>();
  final _errors = StringBuffer();

  /// Waits for [what], or fails with the process's own words when it ends first.
  Future<T> _orEnd<T>(Future<T> what, String name, Duration limit) =>
      Future.any([
        what,
        _process.exitCode.then((code) async {
          // What it printed last may still be on its way.
          await Future<void>.delayed(const Duration(milliseconds: 200));
          throw StateError(
            'The process ended ($code) before its $name: $_errors',
          );
        }),
      ]).timeout(
        limit,
        onTimeout: () => throw TimeoutException(
          'No $name from the process. It wrote: $_errors',
          limit,
        ),
      );

  Future<void> ready() =>
      _orEnd(_ready.future, 'ready line', const Duration(minutes: 2));

  Future<void> go() async {
    _process.stdin.writeln('go');
    await _process.stdin.flush();
  }

  /// The process's answer, once it has also ended well.
  Future<Map<String, dynamic>> answer() async {
    final answer = await _orEnd(
      _answer.future,
      'answer',
      const Duration(seconds: 30),
    );
    expect(await _process.exitCode, 0, reason: '$_errors');
    return answer;
  }

  void kill() => _process.kill(ProcessSignal.sigkill);
}

void main() {
  withServerpod(
    'Given two server processes on one database',
    (sessionBuilder, endpoints) {
      late Session session;
      final children = <_Child>[];

      setUpAll(() async {
        session = sessionBuilder.build();
        await lander(session);
      });
      setUp(() {
        resetRateLimits();
        restoreMarketClock();
      });
      tearDown(() {
        // A process that has already ended is not harmed by this.
        for (final child in children) {
          child.kill();
        }
        children.clear();
      });
      tearDownAll(restoreMarketClock);

      /// Starts one process for each of [orders] and waits until every one is ready.
      Future<List<_Child>> readyChildren(
        List<Map<String, Object>> orders,
      ) async {
        for (final order in orders) {
          children.add(await _Child.start(session.serverpod.config, order));
        }
        await Future.wait([for (final child in children) child.ready()]);
        return children;
      }

      /// The race: all the processes wait for one held row before any may go on.
      Future<List<Map<String, dynamic>>> race(
        String table,
        int rowId,
        List<Map<String, Object>> orders,
      ) async {
        final started = await readyChildren(orders);
        final held = await holdRow(session, table, rowId);
        addTearDown(held.release);
        for (final child in started) {
          await child.go();
        }
        await waitForLockWaiters(session, started.length);
        await held.release();
        return Future.wait([for (final child in started) child.answer()]);
      }

      Map<String, Object> bidOrder(
        TestStudent bidder,
        int auctionId,
        int amountCents,
      ) => {
        'CALL': 'bid',
        'STUDENT': bidder.id,
        'AUCTION': auctionId,
        'AMOUNT': amountCents,
        'REQUEST': requestId(),
      };

      Future<List<Bid>> bidsOf(int auctionId) => Bid.db.find(
        session,
        where: (t) => t.auctionId.equals(auctionId),
        orderBy: (t) => t.seq,
      );

      test(
        'TP1: when two processes take equal bids at once '
        'then one is accepted and the other hears that the price changed',
        () async {
          final s = await makeStudent(sessionBuilder);
          final b1 = await makeStudent(sessionBuilder);
          final b2 = await makeStudent(sessionBuilder);
          final posted = await postAuction(
            endpoints,
            session,
            s,
            startingPriceCents: 10000,
            minIncrementCents: 500,
          );

          final answers = await race('auction', posted.auctionId, [
            bidOrder(b1, posted.auctionId, 10500),
            bidOrder(b2, posted.auctionId, 10500),
          ]);

          // Either process may win.
          expect(
            [for (final answer in answers) answer['code']],
            unorderedEquals(['success', 'price_changed']),
          );
          final refused = answers.singleWhere(
            (answer) => answer['code'] == 'price_changed',
          );
          expect(refused['currentBidCents'], 10500);
          expect(refused['minimumNextBidCents'], 11000);
          final saved = (await bidsOf(posted.auctionId)).single;
          expect(saved.amountCents, 10500);
          expect(saved.seq, 1);
        },
        timeout: const Timeout(Duration(minutes: 3)),
      );

      test(
        'TP2: when a second process takes a bid after the deadline '
        'then bidding has closed, and the auction is closed',
        () async {
          final s = await makeStudent(sessionBuilder);
          final b1 = await makeStudent(sessionBuilder);
          final posted = await postAuction(endpoints, session, s);
          await makeDue(session, posted.auctionId);

          final child = (await readyChildren([
            bidOrder(b1, posted.auctionId, 1000),
          ])).single;
          await child.go();
          final answer = await child.answer();

          expect(answer['code'], 'auction_closed');
          expect(await bidsOf(posted.auctionId), isEmpty);
          expect(
            (await Auction.db.findById(session, posted.auctionId))!.status,
            AuctionStatus.closed,
          );
        },
        timeout: const Timeout(Duration(minutes: 3)),
      );

      test(
        'TP3: when two processes settle one bounty at once '
        'then it is settled once and one rating is written',
        () async {
          final requester = await makeStudent(sessionBuilder);
          final helper = await makeStudent(sessionBuilder);
          final category = (await Category.db.findFirstRow(
            session,
            where: (t) => t.slug.equals('textbooks'),
          ))!;
          final created = await endpoints.lookingFor.createRequest(
            requester.calls,
            RequestDraft(
              title: 'Graphing calculator',
              categoryId: category.id,
              details: 'TI-84 for calculus this term.',
              budgetCents: 4000,
            ),
            requestId(),
          );
          expect(created.outcome.code, OutcomeCode.success);
          final postId = created.postId!;
          final claimed = await endpoints.lookingFor.claimRequest(
            helper.calls,
            postId,
            'I have one you can have.',
            requestId(),
          );
          expect(claimed.outcome.code, OutcomeCode.success);

          final order = <String, Object>{
            'CALL': 'settle',
            'STUDENT': requester.id,
            'POST': postId,
            'CLAIMANT': helper.id,
          };
          final answers = await race('looking_for_post', postId, [
            order,
            order,
          ]);

          // Either process may win.
          expect(
            [for (final answer in answers) answer['code']],
            unorderedEquals(['success', 'forbidden']),
          );
          expect(
            answers.singleWhere(
              (answer) => answer['code'] == 'forbidden',
            )['reason'],
            LookingForClaims.alreadySettled,
          );
          final post = (await LookingForPost.db.findById(session, postId))!;
          expect(post.status, LookingForStatus.settled);
          expect(post.settledClaimantId, helper.id);
          expect(
            await Rating.db.count(
              session,
              where: (t) =>
                  t.raterId.equals(requester.id) &
                  t.ratedStudentId.equals(helper.id),
            ),
            1,
          );
        },
        timeout: const Timeout(Duration(minutes: 3)),
      );
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
