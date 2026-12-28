// The small pieces the SERVER build adds to the Bounty Board's pages: the words for a request that is closed without
// being settled (the server cannot tell a take-down from a request that ran out), the line that says until when a
// request stays up, the note on the wall when the board did not load, and the calm "Loading…" and "did not load. Try
// again" lines the pages show while they wait for the server. Each comes in the phone's look and the laptop's.
//
// The practice copy shows the first two for a request written on this phone, which ends after 30 days there too
// (export F; data/practice_expiry.dart). Its made-up requests have no end (Bounty.expiresAt is null), and it fetches
// nothing, so the other pieces are never seen there.
import 'package:flutter/widgets.dart';

import '../../../core/demo/outcome.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/util/words.dart';
import '../../../core/widgets/corkboard/cork_pieces.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../data/bounty.dart';

/// The status word for [b]: a request that has an end and is closed without settling is "Closed" (it was taken down, or
/// it ran out).
String bountyStatusWords(Bounty b) =>
    b.status == BountyStatus.takenDown && b.expiresAt != null ? 'Closed' : b.status.label;

/// The day [at] as the pages write it: "14 January 2027".
String bountyDay(DateTime at) => dateWords(at.toLocal());

/// Until when an open request stays on the board, for its page: "On the Bounty Board until 14 January 2027." Null for
/// a request with no end (the practice copy's made-up ones) and for a closed one. Its owner is told they can renew it:
/// the way to do so is on the page itself since export F ([renewLabel]), where it used to send them to Account.
String? bountyUntilWords(Bounty b, {required bool mine}) {
  final DateTime? until = b.expiresAt;
  if (until == null || !b.isOpen) return null;
  return mine
      ? 'On the Bounty Board until ${bountyDay(until)}. Renew it to keep it up longer.'
      : 'On the Bounty Board until ${bountyDay(until)}.';
}

/// The words of Renew on a request's own page, open or closed: the server counts 30 days from the press.
const String renewLabel = 'Renew for 30 days';

/// What a request with an end, closed without settling, says on its page: who closed it is not known, only when.
String bountyClosedWords(Bounty b, {required bool mine}) {
  final DateTime? at = b.closedAt ?? b.expiresAt;
  final String when = at == null ? '' : ' on ${bountyDay(at)}';
  return mine
      ? 'It was taken down or ran out$when, and it is off the Bounty Board. Renew puts it back for 30 days.'
      : 'It was taken down or ran out$when, and it takes no more claims.';
}

/// The toast after Renew: what happened, in one sentence. [wasOpen]: the request was still open when Renew was
/// pressed, so it never left the board and is not "back" on it.
String bountyRenewedWords(Outcome outcome, {required bool wasOpen}) => switch (outcome) {
      Succeeded() when wasOpen => 'Renewed. It stays on the Bounty Board for 30 days.',
      Succeeded() => 'Renewed. It is back on the Bounty Board for 30 days.',
      NotAllowed(:final String reason) => reason,
      Invalid(:final Map<String, String> problems) => problems.values.first,
      final Failed failed => failed.sentence('Not renewed'),
    };

/// A calm line that says the page is waiting for the server ("Loading this request…"). Read out when it appears.
class BountyLoadingLine extends StatelessWidget {
  const BountyLoadingLine(this.words, {super.key});

  final String words;

  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: true,
        child: Text(words, style: AppType.subhead.copyWith(color: AppColors.inkSecondary)),
      );
}

/// "Try again" as the page draws a quiet action: a button as wide as its words on the laptop ([desk]); link-blue words
/// with a 44 tap area on a phone.
class BountyRetry extends StatelessWidget {
  const BountyRetry({required this.onTap, required this.desk, super.key});

  final VoidCallback onTap;
  final bool desk;

  static const String label = 'Try again';

  @override
  Widget build(BuildContext context) {
    if (desk) return DeskButton(label: label, onTap: onTap);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget, minWidth: AppMetrics.minTapTarget),
          child: Center(
            widthFactor: 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8),
              child: Text(label, style: AppType.subheadStrong.copyWith(color: AppColors.brandBlueBright)),
            ),
          ),
        ),
      ),
    );
  }
}

/// What a page says when the server's answer did not come: [title], the plain sentence for [failure], and "Try
/// again". A row: the words on the left, the action at the end.
class BountyTrouble extends StatelessWidget {
  const BountyTrouble({
    required this.title,
    required this.failure,
    required this.onRetry,
    required this.desk,
    required this.retryKey,
    super.key,
  });

  final String title;
  final Failed failure;
  final VoidCallback onRetry;
  final bool desk;
  final Key retryKey;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        const Icon(AppIcons.connection, size: AppMetrics.discIcon, color: AppColors.inkSecondary),
        const SizedBox(width: AppSpace.s12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s4),
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Semantics(liveRegion: true, child: Text(title, style: AppType.subheadStrong)),
                  Text(failure.plainSentence, style: AppType.footnote),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpace.s8),
        BountyRetry(key: retryKey, onTap: onRetry, desk: desk),
      ],
    );
  }
}

/// The server build's note on the wall when the Bounty Board's requests did not load: what happened and "Try again".
/// White paper above the board, quiet, as the Service Hub's: whatever the app already holds stays pinned up under it.
class BountiesNotLoadedNote extends StatelessWidget {
  const BountiesNotLoadedNote({required this.failure, required this.onRetry, this.desk = false, super.key});

  final Failed failure;
  final VoidCallback onRetry;

  /// True in the students' laptop frame: no phone margin of its own, and a button for a mouse.
  final bool desk;

  /// The note's title.
  static const String title = 'The Bounty Board did not load';

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: desk
          ? const EdgeInsets.only(bottom: AppSpace.s16)
          : const EdgeInsets.fromLTRB(
              CorkMetrics.boardSideInset,
              CorkMetrics.boardTopGap,
              CorkMetrics.boardSideInset,
              0,
            ),
      // On a laptop it keeps to a reading width at the start of the room, never a banner across it.
      child: Align(
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: desk ? AppDesk.readingWidth : double.infinity),
          child: DecoratedBox(
            decoration: const BoxDecoration(
              color: AppBoard.paperWhite,
              borderRadius: BorderRadius.all(Radius.circular(AppRadius.paper)),
              boxShadow: AppShadows.paper,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.s16, AppSpace.s8, AppSpace.s8, AppSpace.s8),
              child: BountyTrouble(
                key: const Key('bounties-not-loaded'),
                retryKey: const Key('bounties-retry'),
                title: title,
                failure: failure,
                onRetry: onRetry,
                desk: desk,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
