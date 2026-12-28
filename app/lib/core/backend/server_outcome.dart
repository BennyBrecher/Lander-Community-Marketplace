// Turns Serverpod's answers into the app's own four outcomes (core/demo/outcome.dart), in ONE place, so every screen
// says the same thing for the same answer (SDD 6.3, table T-outcomes).
//
// Serverpod's six outcomes for a write, and what each becomes here:
//   success            Succeeded
//   invalid_input      Invalid: the field at fault and the sentence to put under it
//   forbidden          NotAllowed: the sentence says why (sign in, finish onboarding, "you can't do that here")
//   price_changed      Invalid on the amount: the new price is in the sentence, and the student may bid again
//   auction_closed     NotAllowed: the auction is over
//   temporary_failure  Failed: nothing changed, entries are kept, Try again. Over a rate limit it is the
//                      "too many requests" kind
// (approval_required is for students' AI agents only and never reaches the app.)
//
// A request that never got an answer at all becomes Failed too, by what went wrong on the way (SDD table T-cc1,
// "Filtered networks"): no connection, a network filter answering in LCM's place, or LCM itself failing.
//
// Every Failed that can mean "LCM is not answering" is also reported to ServerTrouble (server_trouble.dart), which
// the maintenance notice listens to.
import 'dart:async';

import 'package:lcm_client/lcm_client.dart' as api;

import '../demo/outcome.dart';
import 'server_trouble.dart';

/// The field name an [Invalid] is filed under when Serverpod named none.
const String wholeFormField = 'form';

/// The app's outcome for Serverpod's [answer]. [id] is the id of what a successful request made, if anything.
Outcome outcomeFrom(api.Outcome answer, {String? id}) => outcomeFromCode(answer.code, answer.reason, field: answer.field, id: id);

/// The same, from the parts (a refused stream reports its code and reason without the wrapper class).
Outcome outcomeFromCode(api.OutcomeCode code, String? reason, {String? field, String? id}) {
  switch (code) {
    case api.OutcomeCode.success:
      return Succeeded(id: id);
    case api.OutcomeCode.invalid_input:
      return Invalid(<String, String>{field ?? wholeFormField: reason ?? 'Check what you entered and try again.'});
    case api.OutcomeCode.forbidden:
      return NotAllowed(reason ?? "You can't do that here.");
    case api.OutcomeCode.price_changed:
      return Invalid(<String, String>{'amount': reason ?? 'The price changed. Check the new lowest bid and bid again.'});
    case api.OutcomeCode.auction_closed:
      return NotAllowed(reason ?? 'Bidding on this auction has closed.');
    case api.OutcomeCode.approval_required:
      return NotAllowed(reason ?? 'This needs your approval first.');
    case api.OutcomeCode.temporary_failure:
      final bool slowDown = (reason ?? '').toLowerCase().startsWith('too many requests');
      final FailureReason why = slowDown ? FailureReason.tooManyRequests : FailureReason.serviceDown;
      ServerTrouble.report(why);
      return Failed(why);
  }
}

/// The app's outcome for a request that threw instead of answering.
Outcome outcomeFromError(Object error) {
  // A stream Serverpod refused ends with its own reason.
  if (error is api.LcmFailure) return outcomeFromCode(error.code, error.reason);
  return failureFromError(error);
}

/// Why a request that threw did not get through (and, when that can mean LCM is not answering, word of it to
/// ServerTrouble).
Failed failureFromError(Object error) {
  final Failed failed = _failureOf(error);
  ServerTrouble.report(failed.reason);
  return failed;
}

/// True when a live stream ended because Serverpod refused the student's sign-in: the token ran out, and the client's
/// one try to renew it did not work (api_client.dart). It is an answer from LCM, not a dropped connection.
bool isSignInRefusal(Object error) => error is api.ServerpodClientUnauthorized;

Failed _failureOf(Object error) => switch (error) {
      // The request never reached LCM, or its answer never came back.
      api.ServerpodClientNetworkException() || TimeoutException() => const Failed(FailureReason.noConnection),
      // Something answered that is not LCM: a filter's block page where LCM's reply should be cannot be read as one.
      FormatException() || api.ServerpodClientNotFound() || api.ServerpodClientBadRequest() =>
        const Failed(FailureReason.filtered),
      api.ServerpodClientForbidden() => const Failed(FailureReason.filtered),
      // LCM answered with an error of its own, or the sign-in token was refused even after renewing it.
      api.ServerpodClientException() => const Failed(FailureReason.serviceDown),
      // A live stream that could not be opened or was cut.
      api.MethodStreamException() => const Failed(FailureReason.noConnection),
      _ => const Failed(FailureReason.serviceDown),
    };
