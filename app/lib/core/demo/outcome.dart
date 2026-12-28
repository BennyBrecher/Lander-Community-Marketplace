// What came back from a request that changes something (post, save, delete, bid). SRS 4.4, "Request outcomes":
// the client must be able to tell apart success, invalid input, not allowed, and a service or network failure.
//
// Every write in the app returns one of these four, so a screen always knows which of the four happened and what
// to say. When the AWS backend arrives, its answers are turned into the same four, and no screen has to change.
//
// A "sealed" class is a class whose kinds are all listed in this file: a `switch` over an Outcome must handle every
// kind, or the code does not compile. So a screen can never forget the failure case.

/// The answer to one request that changes something.
sealed class Outcome {
  const Outcome();

  bool get succeeded => this is Succeeded;
}

/// It worked. [id] is the id the request gave something new (a new listing), when it made one.
final class Succeeded extends Outcome {
  const Succeeded({this.id});

  final String? id;
}

/// The request reached LCM, but something typed was not acceptable. [problems] maps a field's name to one plain
/// sentence about that field, so the screen can put each sentence under its own field (SRS 4.1.1, form feedback).
final class Invalid extends Outcome {
  const Invalid(this.problems);

  final Map<String, String> problems;
}

/// The request reached LCM, but this person may not do it (SRS 5.2: only owners change their own data).
final class NotAllowed extends Outcome {
  const NotAllowed(this.reason);

  /// One plain sentence saying why.
  final String reason;
}

/// Why a request did not get through.
enum FailureReason {
  /// The phone has no connection (or lost it on the way).
  noConnection,

  /// A network filter (a school or home internet filter) blocked LCM. SRS 6.2, "Internet filtering".
  filtered,

  /// LCM itself failed to answer.
  serviceDown,

  /// LCM answered "slow down": more than a minute's allowance of searches or messages (SDD 6.1, "Rate limits").
  /// Only the real server says this; the demo's pretend network never does.
  tooManyRequests,
}

/// The request did not get through, so nothing changed and the student's entries are kept.
final class Failed extends Outcome {
  const Failed(this.reason);

  final FailureReason reason;

  /// The sentence for a request that only FETCHES something, or that a dashboard made: nothing was typed, so there
  /// are no entries to speak of. Both builds use it, so the demo's pretend connection reads like the real thing. The
  /// words for an unreachable LCM and for a filter are the SDD's (table T-cc1, "Filtered networks").
  String get plainSentence => switch (reason) {
        FailureReason.noConnection => "LCM can't reach its server from this network. Try again.",
        FailureReason.filtered => 'This network appears to block LCM. Try another network, such as mobile data.',
        FailureReason.serviceDown => 'LCM did not answer. Try again in a moment.',
        FailureReason.tooManyRequests => 'Too many requests. Try again in a minute.',
      };

  /// The sentence to show. [notDone] says what did not happen, at the start of a sentence: "Not posted",
  /// "Not saved", "Bid not placed".
  String sentence(String notDone) => switch (reason) {
        FailureReason.noConnection =>
          "$notDone: LCM can't reach its server from this network. Your entries are kept. Try again.",
        FailureReason.filtered =>
          '$notDone: this network appears to block LCM. Try another network, such as mobile data.',
        FailureReason.serviceDown => '$notDone: LCM did not answer. Your entries are kept. Try again.',
        FailureReason.tooManyRequests => '$notDone: too many requests. Try again in a minute.',
      };

  /// The sentence for a question answered with one button (delete, unlist, take down, sign out), where nothing was
  /// typed: what did not happen, and to try again. ([sentence] speaks of the entries a form keeps.)
  String confirmSentence(String notDone) => switch (reason) {
        FailureReason.noConnection => "$notDone: LCM can't reach its server from this network. Try again.",
        FailureReason.serviceDown => '$notDone: LCM did not answer. Try again.',
        FailureReason.filtered || FailureReason.tooManyRequests => sentence(notDone),
      };
}
