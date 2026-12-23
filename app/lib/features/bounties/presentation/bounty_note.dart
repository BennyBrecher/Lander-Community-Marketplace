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
String bountySentence(Bounty b, String ago, {required bool mine}) => b.isMealNote
    ? '${b.mealTag == 'TRADE' ? 'Trade' : 'Meal'}: ${b.title}.${b.details.isEmpty ? '' : ' ${b.details}'} '
        'By ${mine ? 'you' : b.ownerName}, $ago. ${b.mealStatus}.'
        '${mine || b.mealAction == null ? '' : ' ${b.mealAction}.'}'
    : '${mine ? 'Your request' : 'Looking for'}: ${b.title}. ${b.kind.label}. ${b.details} ${b.budgetWords}. '
        'Asked by ${b.ownerName}, $ago. ${b.status.label}, ${b.claimWords}.';

/// A note's tag: ITEM or SERVICE, or a meal note's own ("MEAL", "TRADE").
String bountyTag(Bounty b) => b.mealTag ?? b.kind.label.toUpperCase();

/// A note's small icon: a meal note's is the sun for lunch and the moon for dinner, the same as Home's row.
IconData bountyNoteIcon(Bounty b) =>
    b.isMealNote ? (b.mealDinner ? AppIcons.dinner : AppIcons.lunch) : bountyKindIcon(b.kind);

/// A sticky note on the board: one open Looking For post. As tall as its words (the screen measures them with
/// [heightFor] before the board is laid out), never shorter than the smallest note.
class BountyNoteCard extends StatelessWidget {
  const BountyNoteCard({required this.box, required this.ago, required this.mine, required this.onTap, super.key});

  static final TextStyle titleStyle = AppType.headline.copyWith(fontWeight: FontWeight.w700);
  static final TextStyle budgetStyle = AppType.subheadStrong.copyWith(color: AppColors.brandBlue);
  static final TextStyle kickerStyle = AppType.kicker.copyWith(color: AppColors.brandBlue);

  static const int titleMaxLines = 3;

  /// A meal note's title (a trade's two dishes, "Teriyaki Salmon for 2 Slices of Pizza") takes the lines it needs:
  /// in a narrow note it was cut with "…" after three (2026-12-21). Dish names are short, so this is a ceiling only.
  static const int mealTitleMaxLines = 8;
  static int titleLinesOf(Bounty b) => b.isMealNote ? mealTitleMaxLines : titleMaxLines;
  static const int detailsMaxLines = 4;
  static const double sidePadding = AppSpace.s12 + AppSpace.s2;

  /// How tall the note for [b] must be to show its words on a note [noteWidth] wide: the fixed parts
  /// (BountyBoardMetrics.noteFixedHeight) plus each line of words, measured in the font the note draws them in.
  static double heightFor(
    Bounty b, {
    required double noteWidth,
    required BuildContext context,
    required String status,
    String ago = '',
    bool mine = false,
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

    // A meal note has no price line (meals are free) and, in its place, its action at the foot ("Give my meal",
    // "Trade", "Delete"); with no note its details line is left out, with the gap above it.
    final bool noDetails = b.isMealNote && b.details.isEmpty;
    final double words = tall(bountyTag(b), kickerStyle, 1) +
        tall(b.title, titleStyle, titleLinesOf(b)) +
        (noDetails ? -(AppSpace.s4 + AppSpace.s2) : tall(b.details, AppType.footnote, detailsMaxLines)) +
        (b.isMealNote
            ? (b.mealAction == null
                ? -AppSpace.s2
                // The owner's "Delete" sits straight under the status; its 44-point target reaches up over the status
                // and down into the foot's padding, so it adds no room (round 4 R10).
                : tall(b.mealAction!, actionStyle, 1))
            : tall(b.budgetWords, budgetStyle, 1)) +
        // A meal note's name line and status may each take a second line (see [whoLines]).
        (b.isMealNote ? tall(whoWords(b, ago), AppType.caption, whoLines) : tall(b.ownerName, AppType.caption, 1)) +
        tall(status, b.isMealNote ? statusStyle : AppType.caption, b.isMealNote ? whoLines : 1);
    return (BountyBoardMetrics.noteFixedHeight + words).ceilToDouble();
  }

  /// On a meal note, who posted it and when ("e2e.student.abcdefgh · just now"), and the status, each wrap to a second
  /// line rather than end cut: a meal note shows a username, which can be 20 letters with no space, and at 375 wide a
  /// note is one of two columns (found on the real local stack, 2026-12-20). Other notes keep one line each.
  static const int whoLines = 2;
  /// "1h ago" is never split ("1h" / "ago" was seen at 390, 2026-12-21).
  static String whoWords(Bounty b, String ago) => '${b.ownerName} · ${ago.replaceAll(' ', '\u00A0')}';
  static final TextStyle statusStyle = AppType.caption.copyWith(color: AppColors.ink, fontWeight: FontWeight.w600);

  /// A meal note's action at its foot, in the note's small words, in link blue.
  static final TextStyle actionStyle =
      AppType.caption.copyWith(color: AppColors.brandBlue, fontWeight: FontWeight.w700);

  /// [status] as the note shows it on a line [width] wide: when "Your ask · ends 4:30 PM" must wrap before "ends", the
  /// dot is dropped and "ends 4:30 PM" starts the second line ("Your ask" / "ends 4:30 PM", round 4 R10).
  static String statusLines(String status, {required double width, required TextStyle style, TextScaler? scaler}) {
    const String join = ' · ends\u00A0';
    if (!status.contains(join)) return status;
    final TextPainter painter = TextPainter(
      text: TextSpan(text: status, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler ?? TextScaler.noScaling,
      maxLines: 1,
    )..layout(maxWidth: width);
    final bool fits = !painter.didExceedMaxLines;
    painter.dispose();
    return fits ? status : status.replaceFirst(join, '\nends\u00A0');
  }

  /// The status line: "Open · 1 claim", or "Your request · 1 claim" on the student's own.
  static String statusWords(Bounty b, {required bool mine}) =>
      b.mealStatus ?? '${mine ? 'Your request' : b.status.label} · ${b.claimWords}';

  final BountyNoteBox box;

  /// "3h ago".
  final String ago;

  /// True when the post is the signed-in student's own.
  final bool mine;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Bounty b = box.bounty;
    // The student's own meal note: only its "Delete" acts; a tap elsewhere on it does nothing (it used to open
    // "Delete your lunch ask?" at once).
    final bool ownMeal = mine && b.isMealNote;
    final String? action = b.mealAction;
    final Widget status = Text(
      statusLines(
        statusWords(b, mine: mine),
        width: box.rect.width - 2 * sidePadding,
        style: DefaultTextStyle.of(context).style.merge(statusStyle),
        scaler: MediaQuery.textScalerOf(context),
      ),
      key: Key('bounty-note-status-${b.id}'),
      maxLines: b.isMealNote ? whoLines : 1,
      overflow: TextOverflow.ellipsis,
      style: statusStyle,
    );
    return Positioned.fromRect(
      rect: box.rect,
      child: RepaintBoundary(
        child: Semantics(
          button: !ownMeal,
          label: bountySentence(b, ago, mine: mine),
          excludeSemantics: !ownMeal,
          child: PaperSheet(
            key: Key('bounty-note-${b.id}'),
            colour: AppBoard.paperYellow,
            tilt: box.tilt,
            onTap: ownMeal ? null : onTap,
            child: Padding(
              // On the student's own meal note the foot's padding belongs to "Delete"'s target (below).
              padding: EdgeInsets.fromLTRB(
                sidePadding,
                BountyBoardMetrics.clearBand,
                sidePadding,
                ownMeal && action != null ? 0 : sidePadding,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Icon(bountyNoteIcon(b), size: AppSpace.s12 + AppSpace.s2, color: AppColors.brandBlue),
                      const SizedBox(width: AppSpace.s4),
                      Text(bountyTag(b), style: kickerStyle),
                    ],
                  ),
                  const SizedBox(height: AppSpace.s4 + AppSpace.s2),
                  WholeWordText(b.title, style: titleStyle, maxLines: titleLinesOf(b)),
                  if (!(b.isMealNote && b.details.isEmpty)) ...<Widget>[
                    const SizedBox(height: AppSpace.s4 + AppSpace.s2),
                    WholeWordText(b.details, style: AppType.footnote, maxLines: detailsMaxLines),
                  ],
                  const SizedBox(height: AppSpace.s8 + AppSpace.s2),
                  const DottedRule(),
                  const SizedBox(height: AppSpace.s8 + AppSpace.s2),
                  // A request's price. A meal is free and shows no price line (its action is at the foot instead).
                  if (!b.isMealNote) ...<Widget>[
                    Text(b.budgetWords, maxLines: 1, overflow: TextOverflow.ellipsis, style: budgetStyle),
                    const SizedBox(height: AppSpace.s2),
                  ],
                  if (b.isMealNote)
                    Text(
                      whoWords(b, ago),
                      key: Key('bounty-note-who-${b.id}'),
                      maxLines: whoLines,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.caption,
                    )
                  else
                    // The age is always whole ("16h ago"); a long name gives way first.
                    Row(
                      key: Key('bounty-note-who-${b.id}'),
                      children: <Widget>[
                        Flexible(
                          child:
                              Text(b.ownerName, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppType.caption),
                        ),
                        Text(' · $ago', maxLines: 1, softWrap: false, style: AppType.caption),
                      ],
                    ),
                  const SizedBox(height: AppSpace.s2),
                  const Spacer(),
                  if (ownMeal && action != null)
                    // "Delete" straight under the status. Its target is the whole width of the note and 44 points
                    // tall, from the note's bottom edge up: down over the foot's padding and up over the status
                    // (round 4 R10; round 3 put the word at the foot of a 44-point box, 30 points under the status).
                    SizedBox(
                      width: double.infinity,
                      child: Stack(
                        children: <Widget>[
                          Padding(
                            padding: const EdgeInsets.only(bottom: sidePadding),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                status,
                                const SizedBox(height: AppSpace.s2),
                                Text(
                                  action,
                                  key: Key('bounty-note-action-word-${b.id}'),
                                  maxLines: 1,
                                  style: actionStyle,
                                ),
                              ],
                            ),
                          ),
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            height: AppMetrics.minTapTarget,
                            child: Semantics(
                              button: true,
                              label: '$action your ${b.mealTag == 'TRADE' ? 'trade' : 'ask'}',
                              excludeSemantics: true,
                              child: GestureDetector(
                                key: Key('bounty-note-action-${b.id}'),
                                behavior: HitTestBehavior.opaque,
                                onTap: onTap,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else ...<Widget>[
                    status,
                    if (b.isMealNote && action != null) ...<Widget>[
                      const SizedBox(height: AppSpace.s2),
                      Text(action, key: Key('bounty-note-action-${b.id}'), maxLines: 1, style: actionStyle),
                    ],
                  ],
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
  const PostRequestCard({
    required this.rect,
    required this.onPost,
    this.desk = false,
    this.sentence = postRequestSentence,
    super.key,
  });

  final Rect rect;
  final VoidCallback onPost;
  final bool desk;

  /// Its one sentence: [postRequestSentence], or under the Meals filter [postMealSentence].
  final String sentence;

  static const String postRequestSentence =
      "Post what you need and what you'd pay. Students who can help will message you.";
  static const String postMealSentence = 'Ask for a meal or trade yours. Meals are free.';
  static const String _title = 'Looking for something?';
  static const String _action = "Post what you're looking for";
  static const double _buttonHeight = 52;

  /// Three are needed only at 200 % on a 320-wide screen.
  static const int _titleLines = 3;

  /// How tall a phone's card [width] wide must be to show all of its words and its button, whose words take two lines
  /// at a large text size (at 200 % on a 375-wide phone the button ran 8 points past the card, and [sentence] had no
  /// room at all: found 2026-12-21). At the usual sizes the card's own height is more than this.
  static double heightFor(BuildContext context, double width, String sentence) {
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
            tall(sentence, AppType.subhead, inside) +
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
                    sentence,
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
