// One LCM server process for two_process_test.dart, which starts it: a real Serverpod on the parent's test
// database that says it is ready, waits for the parent's word, makes one service call and prints the answer.
// The name does not end in _test.dart, so `dart test` never runs it by itself.
import 'dart:convert';
import 'dart:io';

import 'package:lcm_server/src/businesses/looking_for_claims.dart';
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/generated/serverpod.dart';
import 'package:lcm_server/src/listings/auction_service.dart';
import 'package:lcm_server/src/shared/rule_failure.dart';

String _order(String name) =>
    Platform.environment['LCM_CC2_$name'] ??
    (throw StateError('LCM_CC2_$name is not set.'));

int _number(String name) => int.parse(_order(name));

Future<void> main() async {
  try {
    await _run();
  } catch (error, stackTrace) {
    stderr.writeln('bid_child: $error\n$stackTrace');
    await stderr.flush();
    exit(1);
  }
}

Future<void> _run() async {
  final pod = Serverpod(
    ['-m', 'test'],
    configOverride: (config) => config.copyWith(
      database: PostgresDatabaseConfig(
        host: _order('DB_HOST'),
        port: _number('DB_PORT'),
        user: _order('DB_USER'),
        password: _order('DB_PASSWORD'),
        name: _order('DB_NAME'),
      ),
    ),
  );
  await pod.start();
  final session = await pod.createSession(enableLogging: false);
  final student = (await Student.db.findById(session, _number('STUDENT')))!;

  // Everything slow is behind this line. The parent lets every child go at once.
  stdout.writeln('CC2 READY');
  await stdout.flush();
  await stdin.transform(utf8.decoder).transform(const LineSplitter()).first;

  final answer = jsonEncode(await _call(session, student));
  stdout.writeln('CC2 $answer');
  await stdout.flush();
  await session.close();
  await pod.shutdown(exitProcess: false);
  exit(0);
}

/// Makes the one call the parent ordered. A refusal that is thrown is answered like one that is returned.
Future<Map<String, Object?>> _call(Session session, Student student) async {
  try {
    switch (_order('CALL')) {
      case 'bid':
        final answer = await const AuctionService().placeBid(
          session,
          student,
          auctionId: _number('AUCTION'),
          amountCents: _number('AMOUNT'),
          requestId: _order('REQUEST'),
        );
        return _line(
          answer.outcome,
          auction: answer.auction,
          bidId: answer.bidId,
        );
      case 'settle':
        final answer = await const LookingForClaims().settle(
          session,
          student,
          postId: _number('POST'),
          claimantId: _number('CLAIMANT'),
          stars: 5,
        );
        return _line(answer.outcome);
      case final other:
        throw StateError('LCM_CC2_CALL is "$other", not bid or settle.');
    }
  } on RuleFailure catch (failure) {
    return _line(failure.outcome);
  }
}

Map<String, Object?> _line(
  Outcome outcome, {
  AuctionView? auction,
  int? bidId,
}) => {
  'code': outcome.code.name,
  'reason': outcome.reason,
  'currentBidCents': auction?.currentBidCents,
  'minimumNextBidCents': auction?.minimumNextBidCents,
  'bidId': bidId,
};
