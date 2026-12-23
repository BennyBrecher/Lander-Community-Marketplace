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
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/main_button.dart';
import '../../../core/widgets/student_desk.dart';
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
                  // The age is always whole ("16h ago"); a long name gives way first.
                  Row(
                    key: Key('bounty-note-who-${b.id}'),
                    children: <Widget>[
                      Flexible(
                        child: Text(b.ownerName, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppType.caption),
                      ),
                      Text(' · $ago', maxLines: 1, softWrap: false, style: AppType.caption),
                    ],
                  ),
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
///
/// It is as tall as its words ([heightFor]) and never cuts one: on a 375-wide iPhone its sentence had lost its last
/// word ("Tap one you can help…", 2026-12-22), because the paper's height was a fixed budget of lines.
class BountyMasthead extends StatelessWidget {
  const BountyMasthead({required this.rect, super.key});

  final Rect rect;

  static const String _kicker = 'THE BOUNTY BOARD';
  static final TextStyle _kickerStyle = AppType.kicker.copyWith(color: AppColors.brandBlue);
  static final TextStyle _sentenceStyle = AppType.subhead.copyWith(color: AppColors.inkSecondary);

  // A phone is tapped; a laptop's note is clicked.
  static String _sentence(BuildContext context) => 'Each note is something a student is looking for. '
      '${StudentDesk.of(context) ? 'Click' : 'Tap'} one you can help with.';

  /// The title. The no-break spaces keep "Ask for it." together on the second line, so "it." is never left alone on a
  /// line of its own (seen on the simulator); where a line [inside] wide is too narrow for the three words together
  /// (the largest text sizes), they are ordinary spaces, or a word would be broken in two.
  static String _title(BuildContext context, double inside) {
    const String held = 'Ask\u00A0for\u00A0it.';
    return _measure(context, held, AppType.title1, double.infinity).width <= inside
        ? "Can't find it? $held"
        : "Can't find it? Ask for it.";
  }

  static Size _measure(BuildContext context, String words, TextStyle style, double room) {
    final TextPainter painter = TextPainter(
      text: TextSpan(text: words, style: DefaultTextStyle.of(context).style.merge(style)),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: room);
    final Size size = painter.size;
    painter.dispose();
    return size;
  }

  /// How tall the paper must be, [width] wide, to show all its words.
  static double heightFor(BuildContext context, double width) {
    final double inside = width - 2 * AppSpace.s20;
    return (2 * AppSpace.s20 +
            _measure(context, _kicker, _kickerStyle, inside).height +
            AppSpace.s8 +
            _measure(context, _title(context, inside), AppType.title1, inside).height +
            AppSpace.s4 +
            AppSpace.s2 +
            _measure(context, _sentence(context), _sentenceStyle, inside).height)
        .ceilToDouble();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fromRect(
      rect: rect,
      child: RepaintBoundary(
        child: PaperSheet(
          key: const Key('bounty-masthead'),
          colour: AppBoard.paperWhite,
          tilt: BountyBoardMetrics.mastheadTilt,
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.s20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Text(_kicker, style: _kickerStyle),
                const SizedBox(height: AppSpace.s8),
                Semantics(
                  header: true,
                  child: Text(_title(context, rect.width - 2 * AppSpace.s20), style: AppType.title1),
                ),
                const SizedBox(height: AppSpace.s4 + AppSpace.s2),
                Text(_sentence(context), style: _sentenceStyle),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A sentence on one of the board's papers that takes as many lines as the paper has room for, and only when even
/// those are too few ends at a whole word ([WholeWordText]), never in the middle of one.
class RoomyText extends StatelessWidget {
  const RoomyText(this.text, {required this.style, super.key});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (BuildContext context, BoxConstraints room) {
          final TextPainter line = TextPainter(
            text: TextSpan(text: ' ', style: DefaultTextStyle.of(context).style.merge(style)),
            textDirection: TextDirection.ltr,
            textScaler: MediaQuery.textScalerOf(context),
          );
          final double lineHeight = line.preferredLineHeight;
          line.dispose();
          final int lines = room.maxHeight.isFinite ? (room.maxHeight / lineHeight).floor() : 99;
          return WholeWordText(text, style: style, maxLines: lines < 1 ? 1 : lines);
        },
      );
}

/// The card that posts a request (SRS 3.7, Post A Bounty: "an obvious indicator to press which will bring a popup
/// form onscreen"): white paper held by a flame pin, a title, one sentence, and the board's one main button.
///
/// On a laptop's board ([desk]) the card hangs beside the masthead and its button is as wide as its words, at the
/// start of the line, drawn for a mouse.
class PostRequestCard extends StatelessWidget {
  const PostRequestCard({required this.rect, required this.onPost, this.desk = false, super.key});

  final Rect rect;
  final VoidCallback onPost;
  final bool desk;

  static const String _sentence =
      "Post what you need and what you'd pay. Students who can help will message you.";
  static const String _title = 'Looking for something?';
  static const String _action = "Post what you're looking for";
  static const double _buttonHeight = 52;

  /// Three are needed only at 200 % on a 320-wide screen.
  static const int _titleLines = 3;

  /// How tall a phone's card [width] wide must be to show all of its words and its button, whose words take two lines
  /// at a large text size (at 200 % on a 375-wide phone the button ran 8 points past the card, and the sentence had no
  /// room at all: found 2026-12-21). At the usual sizes the card's own height is more than this.
  static double heightFor(BuildContext context, double width) {
    final TextStyle base = DefaultTextStyle.of(context).style;
    final double inside = width - 2 * AppSpace.s20;
    double tall(String words, TextStyle style, double room, {int? lines}) {
      final TextPainter painter = TextPainter(
        text: TextSpan(text: words, style: base.merge(style)),
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: lines,
      )..layout(maxWidth: room);
      final double height = painter.height;
      painter.dispose();
      return height;
    }

    final double button = tall(_action, AppType.headline, inside - 2 * AppSpace.s12) + 2 * AppSpace.s12;
    return (BountyBoardMetrics.clearBand +
            tall(_title, AppType.title3, inside, lines: _titleLines) +
            AppSpace.s4 +
            tall(_sentence, AppType.subhead, inside) +
            AppSpace.s16 +
            (button < _buttonHeight ? _buttonHeight : button) +
            AppSpace.s20)
        .ceilToDouble();
  }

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
              const Text(_title, style: AppType.title3, maxLines: _titleLines, overflow: TextOverflow.ellipsis),
              const SizedBox(height: AppSpace.s4),
              Expanded(
                child: Align(
                  alignment: Alignment.topLeft,
                  child: RoomyText(
                    _sentence,
                    style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
                  ),
                ),
              ),
              if (desk)
                Align(
                  alignment: Alignment.centerLeft,
                  child: DeskButton(
                    key: const Key('bounty-post'),
                    label: _action,
                    icon: AppIcons.add,
                    kind: DeskButtonKind.filled,
                    height: DeskButton.dialogHeight,
                    onTap: onPost,
                  ),
                )
              else
                MainButton(
                  key: const Key('bounty-post'),
                  label: _action,
                  height: _buttonHeight,
                  // Half the usual room each side of the words, so they stay on one line on a 375-wide phone. (The
                  // words are in the middle of a button as wide as the card, so a wider phone looks the same.)
                  sidePadding: AppSpace.s12,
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
