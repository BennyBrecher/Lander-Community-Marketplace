// The paper on the Bounty Board: the masthead, the card that posts a request, a sticky note for each open Looking For
// post, and the card shown when there is nothing to pin up. All of it is paper, like the Service Hub's (design spec
// 3.4: cut corners, a paper shadow, no outline, never glass), drawn with the shared corkboard pieces in
// core/widgets/corkboard/.
//
// A note shows what the post is about, its summary and its status (SRS 4.1.3, Looking For Listings: "Each Looking For
// post shall show a summary and its current status"): ITEM or SERVICE, what they are looking for, the details, the
// most they would pay, who asked and when, and "Open · 1 claim". Tapping it opens the post full screen.
import 'package:flutter/widgets.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/corkboard/cork_painters.dart';
import '../../../core/widgets/corkboard/paper_sheet.dart';
import '../../../core/widgets/main_button.dart';
import '../../../core/widgets/whole_word_text.dart';
import '../data/bounty.dart';
import 'bounty_board_layout.dart';

/// The icon for an item or a service request.
IconData bountyKindIcon(BountyKind kind) => switch (kind) {
      BountyKind.item => AppIcons.items,
      BountyKind.service => AppIcons.services,
    };

/// One sentence a screen reader says for a note, so a note is one stop and not seven.
String bountySentence(Bounty b, String ago, {required bool mine}) =>
    '${mine ? 'Your request' : 'Looking for'}: ${b.title}. ${b.kind.label}. ${b.details} ${b.budgetWords}. '
    'Asked by ${b.ownerName}, $ago. ${b.status.label}, ${b.claimWords}.';

/// A sticky note on the board: one open Looking For post. As tall as its words (the screen measures them with
/// [heightFor] before the board is laid out), never shorter than the smallest note.
class BountyNoteCard extends StatelessWidget {
  const BountyNoteCard({required this.box, required this.ago, required this.mine, required this.onTap, super.key});

  static final TextStyle titleStyle = AppType.headline.copyWith(fontWeight: FontWeight.w700);
  static final TextStyle budgetStyle = AppType.subheadStrong.copyWith(color: AppColors.brandBlue);
  static final TextStyle kickerStyle = AppType.kicker.copyWith(color: AppColors.brandBlue);

  static const int titleMaxLines = 3;
  static const int detailsMaxLines = 4;
  static const double sidePadding = AppSpace.s12 + AppSpace.s2;

  /// How tall the note for [b] must be to show its words on a note [noteWidth] wide: the fixed parts
  /// (BountyBoardMetrics.noteFixedHeight) plus each line of words, measured in the font the note draws them in.
  static double heightFor(
    Bounty b, {
    required double noteWidth,
    required BuildContext context,
    required String status,
  }) {
    final double width = noteWidth - 2 * sidePadding;
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final TextStyle base = DefaultTextStyle.of(context).style;
    double tall(String text, TextStyle style, int maxLines) {
      final TextStyle measured = base.merge(style);
      final String shown =
          WholeWordText.fit(text, style: measured, maxLines: maxLines, maxWidth: width, textScaler: scaler);
      final TextPainter painter = TextPainter(
        text: TextSpan(text: shown, style: measured),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        maxLines: maxLines,
      )..layout(maxWidth: width);
      final double height = painter.height;
      painter.dispose();
      return height;
    }

    final double words = tall(b.kind.label.toUpperCase(), kickerStyle, 1) +
        tall(b.title, titleStyle, titleMaxLines) +
        tall(b.details, AppType.footnote, detailsMaxLines) +
        tall(b.budgetWords, budgetStyle, 1) +
        tall(b.ownerName, AppType.caption, 1) +
        tall(status, AppType.caption, 1);
    return (BountyBoardMetrics.noteFixedHeight + words).ceilToDouble();
  }

  /// The status line: "Open · 1 claim", or "Your request · 1 claim" on the student's own.
  static String statusWords(Bounty b, {required bool mine}) =>
      '${mine ? 'Your request' : b.status.label} · ${b.claimWords}';

  final BountyNoteBox box;

  /// "3h ago".
  final String ago;

  /// True when the post is the signed-in student's own.
  final bool mine;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Bounty b = box.bounty;
    return Positioned.fromRect(
      rect: box.rect,
      child: RepaintBoundary(
        child: Semantics(
          button: true,
          label: bountySentence(b, ago, mine: mine),
          excludeSemantics: true,
          child: PaperSheet(
            key: Key('bounty-note-${b.id}'),
            colour: AppBoard.paperYellow,
            tilt: box.tilt,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(sidePadding, BountyBoardMetrics.clearBand, sidePadding, sidePadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Icon(bountyKindIcon(b.kind), size: AppSpace.s12 + AppSpace.s2, color: AppColors.brandBlue),
                      const SizedBox(width: AppSpace.s4),
                      Text(b.kind.label.toUpperCase(), style: kickerStyle),
                    ],
                  ),
                  const SizedBox(height: AppSpace.s4 + AppSpace.s2),
                  WholeWordText(b.title, style: titleStyle, maxLines: titleMaxLines),
                  const SizedBox(height: AppSpace.s4 + AppSpace.s2),
                  WholeWordText(b.details, style: AppType.footnote, maxLines: detailsMaxLines),
                  const SizedBox(height: AppSpace.s8 + AppSpace.s2),
                  const DottedRule(),
                  const SizedBox(height: AppSpace.s8 + AppSpace.s2),
                  Text(b.budgetWords, maxLines: 1, overflow: TextOverflow.ellipsis, style: budgetStyle),
                  const SizedBox(height: AppSpace.s2),
                  Text('${b.ownerName} · $ago', maxLines: 1, overflow: TextOverflow.ellipsis, style: AppType.caption),
                  const SizedBox(height: AppSpace.s2),
                  const Spacer(),
                  Text(
                    statusWords(b, mine: mine),
                    key: Key('bounty-note-status-${b.id}'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.caption.copyWith(color: AppColors.ink, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The masthead: the white paper at the top that says what the board is. It is not a button.
class BountyMasthead extends StatelessWidget {
  const BountyMasthead({required this.rect, super.key});

  final Rect rect;

  @override
  Widget build(BuildContext context) {
    return Positioned.fromRect(
      rect: rect,
      child: RepaintBoundary(
        child: PaperSheet(
          colour: AppBoard.paperWhite,
          tilt: BountyBoardMetrics.mastheadTilt,
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.s20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Text(
                  'THE BOUNTY BOARD',
                  style: AppType.kicker.copyWith(color: AppColors.brandBlue),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpace.s8),
                Semantics(
                  header: true,
                  // The no-break spaces keep "Ask for it." together on the second line, so "it." is never left
                  // alone on a line of its own (seen on the simulator).
                  child: const Text(
                    "Can't find it? Ask\u00A0for\u00A0it.",
                    style: AppType.title1,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: AppSpace.s4 + AppSpace.s2),
                Text(
                  'Each note is something a student is looking for. Tap one you can help with.',
                  style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The card that posts a request (SRS 3.7, Post A Bounty: "an obvious indicator to press which will bring a popup
/// form onscreen"): white paper held by a flame pin, a title, one sentence, and the board's one main button.
class PostRequestCard extends StatelessWidget {
  const PostRequestCard({required this.rect, required this.onPost, super.key});

  final Rect rect;
  final VoidCallback onPost;

  @override
  Widget build(BuildContext context) {
    return Positioned.fromRect(
      rect: rect,
      child: PaperSheet(
        key: const Key('bounty-post-card'),
        colour: AppBoard.paperWhite,
        tilt: BountyBoardMetrics.postTilt,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, BountyBoardMetrics.clearBand, AppSpace.s20, AppSpace.s20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const Text('Looking for something?', style: AppType.title3, maxLines: 2, overflow: TextOverflow.ellipsis),
              const SizedBox(height: AppSpace.s4),
              Text(
                "Post what you need and what you'd pay. Students who can help will message you.",
                style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const Spacer(),
              MainButton(
                key: const Key('bounty-post'),
                label: "Post what you're looking for",
                height: 52,
                onPressed: onPost,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The white card shown when the board has no notes to pin up (or none of the kind chosen).
class EmptyBountyCard extends StatelessWidget {
  const EmptyBountyCard({required this.rect, required this.title, required this.message, super.key});

  final Rect rect;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Positioned.fromRect(
      rect: rect,
      child: PaperSheet(
        key: const Key('bounties-empty'),
        colour: AppBoard.paperWhite,
        tilt: BountyBoardMetrics.mastheadTilt,
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(title, style: AppType.title3, maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: AppSpace.s4),
              Text(
                message,
                style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
