// Serverpod's answers turned into the app's four outcomes (core/backend/server_outcome.dart): each of the SDD's
// write outcomes (table T-outcomes) and each way a request can fail to get an answer (table T-cc1).
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/server_outcome.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm_client/lcm_client.dart' as api;

void main() {
  test('success carries the id of what was made', () {
    final Outcome outcome = outcomeFrom(api.Outcome(code: api.OutcomeCode.success), id: '42');
    expect(outcome, isA<Succeeded>());
    expect((outcome as Succeeded).id, '42');
  });

  test('invalid_input names the field and keeps the sentence', () {
    final Outcome outcome = outcomeFrom(
      api.Outcome(code: api.OutcomeCode.invalid_input, field: 'text', reason: 'A message can be at most 2,000 characters.'),
    );
    expect((outcome as Invalid).problems, <String, String>{'text': 'A message can be at most 2,000 characters.'});
  });

  test('invalid_input with no field is filed under the whole form, never dropped', () {
    final Outcome outcome = outcomeFrom(api.Outcome(code: api.OutcomeCode.invalid_input, reason: 'Check it.'));
    expect((outcome as Invalid).problems, <String, String>{wholeFormField: 'Check it.'});
  });

  test('forbidden says why', () {
    final Outcome outcome = outcomeFrom(
      api.Outcome(code: api.OutcomeCode.forbidden, reason: 'Finish setting up your profile to do this.'),
    );
    expect((outcome as NotAllowed).reason, 'Finish setting up your profile to do this.');
    expect((outcomeFrom(api.Outcome(code: api.OutcomeCode.forbidden)) as NotAllowed).reason, "You can't do that here.");
  });

  test('price_changed is a problem with the amount, so the student may bid again; auction_closed is final', () {
    final Outcome changed = outcomeFrom(
      api.Outcome(code: api.OutcomeCode.price_changed, reason: 'The price is now 105. Bid at least 110.'),
    );
    expect((changed as Invalid).problems.keys.single, 'amount');
    expect(outcomeFrom(api.Outcome(code: api.OutcomeCode.auction_closed)), isA<NotAllowed>());
  });

  test('temporary_failure is a failure to retry; over a rate limit it says "too many requests"', () {
    final Outcome plain = outcomeFrom(api.Outcome(code: api.OutcomeCode.temporary_failure, reason: "Didn't go through."));
    expect((plain as Failed).reason, FailureReason.serviceDown);
    final Outcome limited = outcomeFrom(
      api.Outcome(code: api.OutcomeCode.temporary_failure, reason: 'Too many requests; try again in a minute.'),
    );
    expect((limited as Failed).reason, FailureReason.tooManyRequests);
    expect(limited.sentence('Not sent'), 'Not sent: too many requests. Try again in a minute.');
  });

  test('a request that got no answer: no connection, a filter answering, or LCM failing', () {
    expect(failureFromError(const api.ServerpodClientNetworkException('down')).reason, FailureReason.noConnection);
    expect(failureFromError(TimeoutException('slow')).reason, FailureReason.noConnection);
    // A filter's block page where JSON should be cannot be read as LCM's reply.
    expect(failureFromError(const FormatException('<html>')).reason, FailureReason.filtered);
    expect(failureFromError(api.ServerpodClientInternalServerError()).reason, FailureReason.serviceDown);
    expect(failureFromError(StateError('anything else')).reason, FailureReason.serviceDown);
  });

  test('a stream Serverpod refused reports its own outcome', () {
    final Outcome outcome = outcomeFromError(
      api.LcmFailure(code: api.OutcomeCode.forbidden, reason: 'You are not in this conversation.'),
    );
    expect((outcome as NotAllowed).reason, 'You are not in this conversation.');
  });
}
