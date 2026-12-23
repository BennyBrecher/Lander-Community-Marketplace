// The paper on the corkboard: a business card, the featured card, the masthead, a category's label strip, and
// the card shown when there is nothing to pin up. All of it is paper: cut corners (radius 3), a paper shadow,
// no outline, and never glass (design spec 3.4: "anything on the board is paper").
//
// Sizes come from board_layout.dart, which also decides each card's tilt and paper; this file only draws.
//
// In the students' laptop frame a card that opens something answers the mouse ([_AnswersTheMouse]): the pointing
// hand, and the paper comes a little way off the cork while the mouse is on it.
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/corkboard/cork_painters.dart';
import '../../../core/widgets/corkboard/paper_sheet.dart';
import '../../../core/widgets/rating_line.dart';
import '../../../core/widgets/student_desk.dart';
import '../../../core/widgets/whole_word_text.dart';
import '../data/business.dart';
import '../data/business_category_icons.dart';
import '../data/service_ratings_providers.dart';
import 'board_layout.dart';

/// One sentence a screen reader says for a business, so a card is one stop and not seven.
String businessSentence(Business b) =>
    '${b.name}, ${b.category.label}. ${b.description} ${b.priceNote}. ${b.hours}. '
    'Run by ${b.ownerName}${b.classYear == null ? '' : ', class of ${b.classYear}'}.';

/// "Ari Tennenbaum · '27": the owner and the last two digits of their class year (just the name when the year is
/// not known).
String ownerLine(Business b) {
  final int? year = b.classYear;
  return year == null ? b.ownerName : "${b.ownerName} · '${year % 100}";
}

/// A service's rating as a card on the board writes it. On a phone the cards are narrow (a card's line is 98 to 130
/// points wide on an iPhone, the TOP RATED line about 100 on the narrowest), so both kinds of card use the short
/// words, "4.7 · 3 ratings"; in the students' laptop frame, where the cards are as they were, the sentence the rest
/// of the app uses, "4.7 from 3 students". Below the rule's number of ratings both say "2 ratings". A screen
/// reader hears the whole sentence either way (the card's own label).
String boardRatingWords(BuildContext context, ShownServiceRating rating) =>
    StudentDesk.of(context) ? rating.words : rating.cardWords;

/// A business card pinned to the board: emblem, name, what they do, a dotted rule, the price, the hours, the
/// service's own rating once students have rated it (rules approved 2026-12-14; its average only once there are
/// enough ratings, ShownServiceRating), and who runs it. The top 28 points are the clear band (no words), where its
/// one pin and its strings live.
///
/// THE CARD IS AS TALL AS ITS WORDS. [heightFor] measures them before the board is laid out, and the board
/// (board_layout.dart) makes the card that tall, never less than the smallest card size. So a description or
/// the hours are never cut short while the card has room to give (review round 2), and a card with few words
/// has no tall blank gap above the owner's name. Only past the line limits below is a word ever cut, with "…".
class BusinessPaperCard extends StatelessWidget {
  const BusinessPaperCard({required this.card, required this.pinned, required this.onTap, this.rating, super.key});

  /// The business's name on the card: the headline size, bold.
  static final TextStyle nameStyle = AppType.headline.copyWith(fontWeight: FontWeight.w700);

  /// The price line: bold, in Lander blue.
  static final TextStyle priceStyle = AppType.subheadStrong.copyWith(color: AppColors.brandBlue);

  /// The most lines each part may take. None of the demo businesses comes near them; they only stop a very long
  /// description from turning a card into a scroll.
  static const int nameMaxLines = 2;
  static const int descriptionMaxLines = 8;
  static const int priceMaxLines = 3;
  static const int hoursMaxLines = 2;

  /// The padding on each side of the card's words.
  static const double sidePadding = AppSpace.s12 + AppSpace.s2;

  /// How tall the card for [b] must be to show all its words on a card [cardWidth] wide: the fixed parts
  /// (BoardMetrics.cardFixedHeight) plus each part's words, measured in the font the card draws them in, plus the
  /// line of its own [rating] when it has one.
  static double heightFor(
    Business b, {
    required double cardWidth,
    required BuildContext context,
    ShownServiceRating? rating,
  }) {
    final double width = cardWidth - 2 * sidePadding;
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final TextStyle base = DefaultTextStyle.of(context).style;
    double tall(String text, TextStyle style, int maxLines) {
      final TextStyle measured = base.merge(style);
      // Measured exactly as the card shows it: cut to whole words, if it had to be.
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

    final double words = tall(b.name, nameStyle, nameMaxLines) +
        tall(b.description, AppType.footnote, descriptionMaxLines) +
        tall(b.priceNote, priceStyle, priceMaxLines) +
        tall(b.hours, AppType.caption, hoursMaxLines) +
        // The owner's line is drawn in a box of this height, which at a text size between the steps (115 %) is a little
        // more than the words measure (0.4 of a point too much for the card, 2026-12-21).
        math.max(tall(ownerLine(b), AppType.caption, 1), _lines(AppType.caption, 1, scaler.scale(1))) +
        (rating == null ? 0 : ratingLineGap + _lines(AppType.caption, 1, scaler.scale(1)));
    // Rounded up to a whole point, so a fraction of a point can never leave the last line without room.
    return (BoardMetrics.cardFixedHeight + words).ceilToDouble();
  }

  final BoardCard card;

  /// True when the student bookmarked this business. The card itself shows nothing extra: its one pin on the board
  /// is flame instead of blue (board_layout.dart). A screen reader hears "Bookmarked." at the end of the card.
  /// (Review round 3: a pushpin badge on the emblem read as a second pin on the same card.)
  final bool pinned;

  final VoidCallback onTap;

  /// The service's own rating as students see it ("4.6 · 5 ratings" on a phone, [boardRatingWords]; "2 ratings"
  /// while too few to show an average), or null while nobody rated it (the card then shows no rating line).
  final ShownServiceRating? rating;

  /// The room above the rating line.
  static const double ratingLineGap = AppSpace.s4;

  @override
  Widget build(BuildContext context) {
    final Business b = card.business;
    final double s = MediaQuery.textScalerOf(context).scale(1);
    final ShownServiceRating? rating = this.rating;
    return Positioned.fromRect(
      rect: card.rect,
      child: RepaintBoundary(
        child: Semantics(
          button: true,
          label: '${businessSentence(b)}${rating == null ? '' : ' ${rating.spoken}.'}${pinned ? ' Bookmarked.' : ''}',
          excludeSemantics: true,
          child: _AnswersTheMouse(
            tilt: card.tilt,
            child: PaperSheet(
              key: Key('business-${b.id}'),
              colour: paperColour(card.paper),
              tilt: card.tilt,
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(sidePadding, BoardMetrics.clearBand, sidePadding, sidePadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    CategoryEmblem(category: b.category, size: 32, iconSize: 18),
                    const SizedBox(height: AppSpace.s8),
                    WholeWordText(b.name, style: nameStyle, maxLines: nameMaxLines),
                    const SizedBox(height: AppSpace.s4),
                    // Every line the description needs: the card was made tall enough for them (heightFor).
                    WholeWordText(b.description, style: AppType.footnote, maxLines: descriptionMaxLines),
                    const SizedBox(height: AppSpace.s8 + AppSpace.s2),
                    const DottedRule(),
                    const SizedBox(height: AppSpace.s8 + AppSpace.s2),
                    WholeWordText(b.priceNote, style: priceStyle, maxLines: priceMaxLines),
                    const SizedBox(height: AppSpace.s2),
                    WholeWordText(b.hours, style: AppType.caption, maxLines: hoursMaxLines),
                    if (rating != null) ...<Widget>[
                      const SizedBox(height: ratingLineGap),
                      SizedBox(
                        height: _lines(AppType.caption, 1, s),
                        child: RatingLine(
                          key: Key('business-rating-${b.id}'),
                          words: boardRatingWords(context, rating),
                          spoken: rating.spoken,
                          style: AppType.caption,
                        ),
                      ),
                    ],
                    // The owner's name sits at the bottom, at least 10 below the hours.
                    const SizedBox(height: AppSpace.s8 + AppSpace.s2),
                    const Spacer(),
                    SizedBox(
                      height: _lines(AppType.caption, 1, s),
                      child: WholeWordText(ownerLine(b), style: AppType.caption, maxLines: 1),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A category's icon in a pale blue disc.
class CategoryEmblem extends StatelessWidget {
  const CategoryEmblem({required this.category, required this.size, required this.iconSize, super.key});

  final BusinessCategory category;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: const ShapeDecoration(color: AppColors.emblemFill, shape: CircleBorder()),
        child: Icon(category.icon, size: iconSize, color: AppColors.brandBlue),
      ),
    );
  }
}

/// The wide card at the top of the board: the featured business, landscape, held by one flame pin: the TOP RATED
/// service (SRS 1.2; rule 8, approved 2026-12-14), and its kicker says so with the service's own rating beside it.
///
/// Its price takes a second line when it needs one ([heightFor] tells the board, which makes the card that much
/// taller): on a narrow phone a long price was cut after "in a…".
class FeaturedBusinessCard extends ConsumerWidget {
  const FeaturedBusinessCard({required this.featured, required this.onTap, super.key});

  final BoardFeatured featured;
  final VoidCallback onTap;

  /// The card's margins at its sides, its emblem, and the gap between the emblem and the words.
  static const double sidePadding = AppSpace.s20;
  static const double emblemSize = 48;
  static const double emblemGap = AppSpace.s12;

  /// The most lines the price takes.
  static const int priceMaxLines = 2;

  static final TextStyle priceStyle = AppType.subheadStrong.copyWith(color: AppColors.brandBlue);

  /// How many lines [b]'s price takes on a card [cardWidth] wide: one, or two when one is not enough.
  static int priceLinesFor(Business b, {required double cardWidth, required BuildContext context}) {
    final TextPainter painter = TextPainter(
      text: TextSpan(text: b.priceNote, style: DefaultTextStyle.of(context).style.merge(priceStyle)),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: priceMaxLines,
    )..layout(maxWidth: math.max(0, cardWidth - 2 * sidePadding - emblemSize - emblemGap));
    final int lines = painter.computeLineMetrics().length;
    painter.dispose();
    return lines.clamp(1, priceMaxLines);
  }

  /// How tall the card for [b] must be when it is [cardWidth] wide: its usual height, and one more line when the
  /// price needs a second one.
  static double heightFor(Business b, {required double cardWidth, required BuildContext context}) {
    final double s = MediaQuery.textScalerOf(context).scale(1);
    return BoardMetrics.featuredFixedHeight +
        BoardMetrics.featuredTextHeight * s +
        _lines(AppType.subheadStrong, priceLinesFor(b, cardWidth: cardWidth, context: context) - 1, s);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Business b = featured.business;
    final double s = MediaQuery.textScalerOf(context).scale(1);
    final ShownServiceRating? rating = ref.watch(shownServiceRatingProvider(b.id));
    final int priceLines = priceLinesFor(b, cardWidth: featured.rect.width, context: context);
    return Positioned.fromRect(
      rect: featured.rect,
      child: RepaintBoundary(
        child: Semantics(
          button: true,
          label: rating == null
              ? 'Featured. ${businessSentence(b)}'
              : 'Top rated, ${rating.spoken}. ${businessSentence(b)}',
          excludeSemantics: true,
          child: _AnswersTheMouse(
            tilt: featured.tilt,
            child: PaperSheet(
              key: const Key('business-featured'),
              colour: AppBoard.paperWhite,
              tilt: featured.tilt,
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(sidePadding, BoardMetrics.clearBand, sidePadding, AppSpace.s16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    CategoryEmblem(category: b.category, size: emblemSize, iconSize: 26),
                    const SizedBox(width: emblemGap),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          // The kicker's line: "TOP RATED" and the rating, which never grows past the line's height
                          // (the layout budgets one kicker line), so a long rating is cut with "…", never overflows.
                          SizedBox(
                            height: _lines(AppType.kicker, 1, s),
                            child: Row(
                              children: <Widget>[
                                Text(
                                  rating == null ? 'FEATURED' : 'TOP RATED',
                                  style: AppType.kicker.copyWith(color: AppColors.brandBlue),
                                ),
                                if (rating != null) ...<Widget>[
                                  const SizedBox(width: AppSpace.s8),
                                  Flexible(
                                    child: RatingLine(
                                      key: const Key('featured-rating'),
                                      words: boardRatingWords(context, rating),
                                      spoken: rating.spoken,
                                      style: AppType.kicker.copyWith(
                                        color: AppColors.inkSecondary,
                                        letterSpacing: 0,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpace.s4),
                          SizedBox(
                            height: _lines(AppType.title3, 1, s),
                            child: WholeWordText(b.name, style: AppType.title3, maxLines: 1),
                          ),
                          const SizedBox(height: AppSpace.s4),
                          SizedBox(
                            height: _lines(AppType.footnote, 2, s),
                            child: WholeWordText(b.description, style: AppType.footnote, maxLines: 2),
                          ),
                          const SizedBox(height: AppSpace.s8),
                          SizedBox(
                            height: _lines(AppType.subheadStrong, priceLines, s),
                            child: WholeWordText(
                              b.priceNote,
                              key: const Key('featured-price'),
                              style: priceStyle,
                              maxLines: priceLines,
                            ),
                          ),
                          const SizedBox(height: AppSpace.s2),
                          SizedBox(
                            height: _lines(AppType.caption, 1, s),
                            child: WholeWordText('${b.hours} · ${ownerLine(b)}', style: AppType.caption, maxLines: 1),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The masthead: the white paper at the top that says what the board is (spec 4.8). It is not a button.
class BoardMasthead extends StatelessWidget {
  const BoardMasthead({required this.rect, super.key});

  final Rect rect;

  @override
  Widget build(BuildContext context) {
    return Positioned.fromRect(
      rect: rect,
      child: RepaintBoundary(
        child: PaperSheet(
          colour: AppBoard.paperWhite,
          tilt: BoardMetrics.mastheadTilt,
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.s20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                // The layout budgets one line, two lines and two lines (BoardMetrics.mastheadTextHeight), so
                // each line count is capped here: a line that does not fit ends in "…" instead of overflowing.
                Text(
                  'THE SERVICES BOARD',
                  style: AppType.kicker.copyWith(color: AppColors.brandBlue),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpace.s8),
                Semantics(
                  header: true,
                  child: const Text(
                    'Run by students, for students.',
                    style: AppType.title1,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: AppSpace.s4 + AppSpace.s2),
                Text(
                  'Message them directly. Things for sale live on Home.',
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

/// A category's label strip, like a strip from a label maker: its icon, its name in capitals, and the count.
/// Its width comes from its words; the board only fixes its top-left corner.
class CategoryLabelStrip extends StatelessWidget {
  const CategoryLabelStrip({required this.group, super.key});

  final BoardGroup group;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: group.labelTopLeft.dx,
      top: group.labelTopLeft.dy,
      child: RepaintBoundary(
        child: Semantics(
          header: true,
          label: '${group.category.label}, ${group.count} ${group.count == 1 ? 'business' : 'businesses'}',
          excludeSemantics: true,
          child: PaperSheet(
            key: Key('board-group-${group.category.name}'),
            colour: AppBoard.paperWhite,
            tilt: group.labelTilt,
            child: SizedBox(
              height: BoardMetrics.labelHeight,
              child: Padding(
                // Room on the left for the pin through the strip's end.
                padding: const EdgeInsets.only(left: AppSpace.s24 + AppSpace.s4, right: AppSpace.s12 + AppSpace.s2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(group.category.icon, size: AppSpace.s16, color: AppColors.brandBlueDeep),
                    const SizedBox(width: AppSpace.s4 + AppSpace.s2),
                    Text.rich(
                      TextSpan(
                        text: group.category.label.toUpperCase(),
                        style: AppType.caption.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                          color: AppColors.brandBlueDeep,
                        ),
                        children: <InlineSpan>[
                          TextSpan(
                            text: ' · ${group.count}',
                            style: AppType.caption.copyWith(fontWeight: FontWeight.w700, letterSpacing: 0.5),
                          ),
                        ],
                      ),
                      maxLines: 1,
                      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: AppType.chromeMaxTextScale),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The white card shown when the board has nothing to pin up: a title, one sentence and, for Bookmarked, how to
/// fix it.
class EmptyBoardCard extends StatelessWidget {
  const EmptyBoardCard({required this.rect, required this.title, required this.message, super.key});

  final Rect rect;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Positioned.fromRect(
      rect: rect,
      child: PaperSheet(
        key: const Key('board-empty'),
        colour: AppBoard.paperWhite,
        tilt: BoardMetrics.mastheadTilt,
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(title, style: AppType.title3, maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: AppSpace.s4),
              // Three lines is the room the layout gives the sentence (BoardMetrics.emptyCardTextHeight).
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

/// The height of [n] lines of [style] at text scale [s].
double _lines(TextStyle style, int n, double s) => style.fontSize! * style.height! * n * s;

/// In the students' laptop frame, a card that opens something answers the mouse: the pointing hand, and while the
/// mouse is on it the paper comes a little way off the cork (its shadow deepens and it grows by a hair), as a card
/// lifted by a finger would. On a phone, and for a mouse elsewhere, it is [child] alone. [tilt] is the paper's own
/// turn, so the deeper shadow lies under it exactly.
class _AnswersTheMouse extends StatefulWidget {
  const _AnswersTheMouse({required this.tilt, required this.child});

  final double tilt;
  final Widget child;

  /// How much larger the paper is drawn under the mouse.
  static const double lift = 1.015;

  @override
  State<_AnswersTheMouse> createState() => _AnswersTheMouseState();
}

class _AnswersTheMouseState extends State<_AnswersTheMouse> {
  bool _over = false;

  void _set(bool over) {
    if (mounted && over != _over) setState(() => _over = over);
  }

  @override
  Widget build(BuildContext context) {
    if (!StudentDesk.of(context)) return widget.child;
    final Duration time = MediaQuery.disableAnimationsOf(context) ? Duration.zero : AppMotion.press;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => _set(true),
      onExit: (_) => _set(false),
      child: AnimatedScale(
        scale: _over ? _AnswersTheMouse.lift : 1,
        duration: time,
        curve: AppMotion.pressCurve,
        child: Stack(
          fit: StackFit.passthrough,
          children: <Widget>[
            // A second shadow under the paper's own: the paper further from the cork.
            Positioned.fill(
              child: IgnorePointer(
                child: Transform.rotate(
                  angle: widget.tilt,
                  child: AnimatedOpacity(
                    key: const Key('card-lift-shadow'),
                    opacity: _over ? 1 : 0,
                    duration: time,
                    curve: AppMotion.pressCurve,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.all(Radius.circular(AppRadius.paper)),
                        boxShadow: AppShadows.paper,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            widget.child,
          ],
        ),
      ),
    );
  }
}
