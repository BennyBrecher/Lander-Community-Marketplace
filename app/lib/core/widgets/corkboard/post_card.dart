// The card at the top of each corkboard that opens its form: "Looking for something?" on the Bounty Board and "Offering
// a service?" on the Service Hub (2026-12-23). One piece of paper for both, so the two can never drift apart; each board
// hands in its own words and what the button does, and neither imports the other (AGENTS.md rule 7).
import 'package:flutter/widgets.dart';

import '../../theme/app_tokens.dart';
import '../dashboard/dashboard_desktop_parts.dart';
import '../main_button.dart';
import '../whole_word_text.dart';
import 'cork_pieces.dart';
import 'paper_sheet.dart';

/// What the button that opens each form says, wherever it stands: on the card here, on the laptop's bar, on the
/// student's own Account page, and as the spoken name of the round "+" (core/router/app_shell.dart).
const String postListingWords = 'Post a listing';
const String postRequestWords = "Post what you're looking for";
const String createServiceWords = 'Create Service';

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

/// The words of a [BoardPostCard]: its title, its one sentence, and its button.
typedef BoardPostWords = ({String title, String sentence, String action});

/// The white card with the one button, held by a flame pin. [desk] draws its button as wide as its words, at the start
/// of the line, for a mouse.
class BoardPostCard extends StatelessWidget {
  const BoardPostCard({
    required this.rect,
    required this.words,
    required this.onPost,
    required this.buttonKey,
    this.desk = false,
    super.key,
  });

  final Rect rect;
  final BoardPostWords words;
  final VoidCallback onPost;
  final Key buttonKey;
  final bool desk;

  static const double _buttonHeight = 52;

  /// Three are needed only at 200 % on a 320-wide screen.
  static const int _titleLines = 3;

  /// How tall a phone's card [width] wide must be to show all of its words and its button, whose words take two lines
  /// at a large text size (at 200 % on a 375-wide phone the button ran 8 points past the card, and the sentence had no
  /// room at all: found 2026-12-21). At the usual sizes the card's own height is more than this.
  static double heightFor(BuildContext context, double width, BoardPostWords words) {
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

    final double button = tall(words.action, AppType.headline, inside - 2 * AppSpace.s12) + 2 * AppSpace.s12;
    return (CorkMetrics.postClearBand +
            tall(words.title, AppType.title3, inside, lines: _titleLines) +
            AppSpace.s4 +
            tall(words.sentence, AppType.subhead, inside) +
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
        colour: AppBoard.paperWhite,
        tilt: CorkMetrics.postTilt,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, CorkMetrics.postClearBand, AppSpace.s20, AppSpace.s20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(words.title, style: AppType.title3, maxLines: _titleLines, overflow: TextOverflow.ellipsis),
              const SizedBox(height: AppSpace.s4),
              Expanded(
                child: Align(
                  alignment: Alignment.topLeft,
                  child: RoomyText(
                    words.sentence,
                    style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
                  ),
                ),
              ),
              if (desk)
                Align(
                  alignment: Alignment.centerLeft,
                  child: DeskButton(
                    key: buttonKey,
                    label: words.action,
                    icon: AppIcons.add,
                    kind: DeskButtonKind.filled,
                    height: DeskButton.dialogHeight,
                    onTap: onPost,
                  ),
                )
              else
                MainButton(
                  key: buttonKey,
                  label: words.action,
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
