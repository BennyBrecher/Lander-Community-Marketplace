// The paper on the corkboard: a business card, the featured card, the masthead, a category's label strip, and
// the card shown when there is nothing to pin up. All of it is paper: cut corners (radius 3), a paper shadow,
// no outline, and never glass (design spec 3.4: "anything on the board is paper").
//
// Sizes come from board_layout.dart, which also decides each card's tilt and paper; this file only draws.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/corkboard/cork_painters.dart';
import '../../../core/widgets/corkboard/paper_sheet.dart';
import '../../../core/widgets/rating_line.dart';
import '../../../core/widgets/whole_word_text.dart';
import '../../auth/data/ratings.dart';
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

/// A business card pinned to the board: emblem, name, what they do, a dotted rule, the price, the hours, the
/// service's own rating once students have rated it (rules approved 2026-12-14), and who runs it. The top 28 points
/// are the clear band (no words), where its one pin and its strings live.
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
    RatingSummary? rating,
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
        tall(ownerLine(b), AppType.caption, 1) +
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

  /// The service's own rating, or null while nobody rated it (the card then shows no rating line).
  final RatingSummary? rating;

  /// The room above the rating line.
  static const double ratingLineGap = AppSpace.s4;

  @override
  Widget build(BuildContext context) {
    final Business b = card.business;
    final double s = MediaQuery.textScalerOf(context).scale(1);
    final RatingSummary? rating = this.rating;
    return Positioned.fromRect(
      rect: card.rect,
      child: RepaintBoundary(
        child: Semantics(
          button: true,
          label: '${businessSentence(b)}${rating == null ? '' : ' ${rating.spoken}.'}${pinned ? ' Bookmarked.' : ''}',
          excludeSemantics: true,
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
                        words: rating.words,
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
class FeaturedBusinessCard extends ConsumerWidget {
  const FeaturedBusinessCard({required this.featured, required this.onTap, super.key});

  final BoardFeatured featured;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Business b = featured.business;
    final double s = MediaQuery.textScalerOf(context).scale(1);
    final RatingSummary? rating = ref.watch(serviceRatingSummaryProvider(b.id));
    return Positioned.fromRect(
      rect: featured.rect,
      child: RepaintBoundary(
        child: Semantics(
          button: true,
          label: rating == null
              ? 'Featured. ${businessSentence(b)}'
              : 'Top rated, ${rating.spoken}. ${businessSentence(b)}',
          excludeSemantics: true,
          child: PaperSheet(
            key: const Key('business-featured'),
            colour: AppBoard.paperWhite,
            tilt: featured.tilt,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.s20, BoardMetrics.clearBand, AppSpace.s20, AppSpace.s16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  CategoryEmblem(category: b.category, size: 48, iconSize: 26),
                  const SizedBox(width: AppSpace.s12),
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
                                    words: rating.words,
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
                          height: _lines(AppType.subheadStrong, 1, s),
                          child: WholeWordText(
                            b.priceNote,
                            style: AppType.subheadStrong.copyWith(color: AppColors.brandBlue),
                            maxLines: 1,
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
