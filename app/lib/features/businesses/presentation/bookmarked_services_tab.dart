// The Services tab of Bookmarks (SRS 3.6, Accessing Bookmarked Item Listings & Services: "both his saved items and
// services organized in separate tabs"): the services the student bookmarked, each as a small white poster with its
// bookmark in the top right corner.
//
// It lives in the businesses world and imports nothing of the listings world. The Bookmarks page
// (features/bookmarks/) is a frame that imports neither; the router hands it this tab and the Items tab.
//
// - Tapping a poster opens the service's flyer.
// - Tapping its bookmark removes it (SRS 3.6, Unbookmarking: "the same upper right bookmark button"): the poster
//   leaves the page and a toast offers Undo for four seconds.
// - A service its owner unlisted stays here for 30 days with the large words "Service No Longer Available" (SRS
//   3.4) in place of what it does, costs and when: its kind and its NAME stay readable above them, so the student
//   knows which service it was. Still openable, with no way to contact the owner; then it is gone without a trace.
//   (Until 2026-12-15 the words sat on a patch in the middle of a veil over the whole poster: the patch covered the
//   name, and bits of the words under it showed on either side.)
//
// IN THE STUDENTS' LAPTOP FRAME (core/router/student_frame.dart) the posters hang in a grid, three or four across
// the room beside the rail (never one poster as wide as the window), every one the same height so the lines are
// level. The Items | Services switch is on the line under the page's name, where the Items tab has it.
//
// The server build: a bookmark change the server refused is said in a toast (service_bookmark_trouble.dart).
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/backend/server_bookmarks.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/bookmark_disc.dart';
import '../../../core/widgets/corkboard/cork_painters.dart';
import '../../../core/widgets/corkboard/paper_sheet.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/rating_line.dart';
import '../../../core/widgets/student_desk.dart';
import '../../../core/widgets/tab_page.dart';
import '../../../core/widgets/toast.dart';
import '../../../core/widgets/whole_word_text.dart';
import '../../auth/data/session.dart';
import '../data/business.dart';
import '../data/businesses_providers.dart';
import '../data/server_service_bookmarks.dart';
import '../data/service_ratings_providers.dart';
import 'business_card.dart';
import 'business_flyer.dart';
import 'service_bookmark_trouble.dart';

/// "Gone from bookmarks in 12 days": how long a delisted service stays.
String serviceDaysLeftWords(int days) => 'Gone from bookmarks in $days ${days == 1 ? 'day' : 'days'}';

/// "3 bookmarked services": the line at the top of the tab.
String bookmarkedServicesSummary(int count) =>
    count == 1 ? '1 bookmarked service' : '$count bookmarked services';

class BookmarkedServicesTab extends ConsumerStatefulWidget {
  const BookmarkedServicesTab({required this.switcher, super.key});

  /// The frame's Items | Services switch, shown as this page's second row.
  final Widget switcher;

  @override
  ConsumerState<BookmarkedServicesTab> createState() => _BookmarkedServicesTabState();
}

class _BookmarkedServicesTabState extends ConsumerState<BookmarkedServicesTab> {
  /// Takes the current toast away, so two quick removals never stack two toasts.
  VoidCallback? _hideToast;

  /// What was on the page at the last build, so a bookmark removed from here can be offered back.
  Set<String> _shown = const <String>{};

  /// The student whose bookmarks this page showed last (one list per student since slice 5): a sign-out empties the
  /// list, which is not a removal and must offer no Undo.
  String? _student;

  @override
  void initState() {
    super.initState();
    // Read now, while the page first opens: a sign-out later is then seen as a change of student.
    _student = ref.read(signedInStudentIdProvider);
  }

  void _onBookmarksChanged(Set<String>? before, Set<String> after) {
    if (before == null) return;
    final String? student = ref.read(signedInStudentIdProvider);
    if (student != _student) {
      _student = student;
      _hideToast?.call();
      return;
    }
    for (final String id in before.where((String id) => !after.contains(id))) {
      if (!_shown.contains(id)) continue; // it was not on this page
      _hideToast?.call();
      _hideToast = showLcmToast(
        context,
        message: 'Removed from Bookmarks',
        actionLabel: 'Undo',
        onAction: () {
          final BookmarkedBusinessIds ids = ref.read(bookmarkedBusinessIdsProvider.notifier);
          if (ref.read(signedInStudentIdProvider) != _student) return; // a different student by now
          if (!ids.isBookmarked(id)) {
            playHaptic(ref, Haptic.light);
            ids.toggle(id);
          }
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<Set<String>>(bookmarkedBusinessIdsProvider, _onBookmarksChanged);
    // A bookmark change the server refused: the mark has gone back already, and the sentence says why. A removal that
    // did not go through takes its "Removed from Bookmarks" toast away first: that one no longer says what is so,
    // and two toasts would sit on each other.
    ref.listen<BookmarkTrouble?>(serviceBookmarkTroubleProvider, (_, BookmarkTrouble? trouble) {
      if (trouble == null) return;
      _hideToast?.call();
      _hideToast = null;
      sayServiceBookmarkTrouble(context, trouble, page: RoutePaths.bookmarks);
    });
    final List<Business> bookmarked = ref.watch(bookmarkedBusinessesProvider);
    final DateTime now = ref.watch(servicesNowProvider);
    _shown = <String>{for (final Business b in bookmarked) b.id};

    if (bookmarked.isEmpty) {
      return TabPage(
        secondRow: widget.switcher,
        slivers: <Widget>[
          TabPageCentre(
            hasSecondRow: true,
            child: EmptyState(
              key: const Key('bookmarks-services-empty'),
              icon: AppIcons.services,
              title: 'No bookmarked services yet',
              // On a laptop the bookmark is a button with its word, on the sheet beside the service's page.
              message: StudentDesk.of(context)
                  ? 'Open a service on the Service Hub and press Bookmark to keep it here.'
                  : 'Open a service on the Service Hub and tap the bookmark in its corner to keep it here.',
              actionLabel: 'Browse services',
              onAction: () => context.go(RoutePaths.services),
            ),
          ),
        ],
      );
    }

    // Each service's rating as the Service Hub's cards show it (nothing while nobody rated it).
    final Map<String, ShownServiceRating?> ratings = <String, ShownServiceRating?>{
      for (final Business b in bookmarked) b.id: ref.watch(shownServiceRatingProvider(b.id)),
    };
    Widget poster(int i, {required bool fill}) => BookmarkedServiceCard(
          business: bookmarked[i],
          now: now,
          fill: fill,
          rating: ratings[bookmarked[i].id],
          onOpen: () {
            playHaptic(ref, Haptic.light);
            showBusinessFlyer(context, bookmarked[i]);
          },
          onBookmark: () => ref.read(bookmarkedBusinessIdsProvider.notifier).toggle(bookmarked[i].id),
        );

    return TabPage(
      secondRow: widget.switcher,
      slivers: <Widget>[
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.gutter, AppSpace.s4, AppSpace.gutter, AppSpace.s16),
            child: Text(
              bookmarkedServicesSummary(bookmarked.length),
              key: const Key('bookmarks-services-summary'),
              style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
          sliver: StudentDesk.of(context)
              // The laptop: posters side by side, each line as tall as the tallest poster on the page needs.
              ? DeskSliverGrid(
                  count: bookmarked.length,
                  least: _deskPosterWidth,
                  lineGap: deskCardGap,
                  heightFor: (double width) => <double>[
                    for (final Business b in bookmarked)
                      BookmarkedServiceCard.heightFor(
                        b,
                        width: width,
                        context: context,
                        daysLeft: serviceDaysLeftWords(b.daysLeftInBookmarks(now)),
                        rating: ratings[b.id],
                      ),
                  ].fold<double>(0, math.max),
                  itemBuilder: (BuildContext context, int i, double width) => poster(i, fill: true),
                )
              : SliverList.separated(
                  itemCount: bookmarked.length,
                  separatorBuilder: (_, _) => const SizedBox(height: AppSpace.cardGap),
                  itemBuilder: (BuildContext context, int i) => poster(i, fill: false),
                ),
        ),
      ],
    );
  }

  /// The narrowest a poster is in the laptop's grid: three across the narrowest laptop window, four across a wide
  /// one.
  static const double _deskPosterWidth = 260;
}

/// One bookmarked service as a small white poster: its kind, name, what it does, price, hours and who runs it, with
/// the bookmark (always on here) in its top right corner. An unlisted service keeps its kind and its name, and says
/// "Service No Longer Available" in a quiet box where the rest was ([_GoneNotice]); the bookmark stays, so it can
/// still be removed.
class BookmarkedServiceCard extends StatelessWidget {
  const BookmarkedServiceCard({
    required this.business,
    required this.now,
    required this.onOpen,
    required this.onBookmark,
    this.fill = false,
    this.rating,
    super.key,
  });

  final Business business;

  /// The service's rating as the Service Hub's cards show it ("4.7 · 3 ratings", "2 ratings"), or null while nobody
  /// rated it: then no line.
  final ShownServiceRating? rating;
  final DateTime now;
  final VoidCallback onOpen;
  final VoidCallback onBookmark;

  /// True in the laptop's grid: the poster fills the height its line gives it, so a line of posters is level. On a
  /// phone it is as tall as its words.
  final bool fill;

  /// The most lines each part takes.
  static const int nameMaxLines = 2;
  static const int descriptionMaxLines = 3;
  static const int priceMaxLines = 2;
  static const int lastLineMaxLines = 2;

  /// The poster's margin, and everything on it that is not words: the margin twice (32), the emblem's row (32) and
  /// the gaps and the dotted rule between the lines (8, 4, 10, 1, 10, 2).
  static const double padding = AppSpace.s16;
  static const double fixedHeight = 2 * padding + 32 + 35;

  /// The same for an unlisted service's poster: the margin twice, the emblem's row, and the gaps under it and under
  /// the name (8, 10). The notice's own height comes on top ([_GoneNotice.heightFor]).
  static const double goneFixedHeight = 2 * padding + 32 + AppSpace.s8 + _goneGap;
  static const double _goneGap = AppSpace.s8 + AppSpace.s2;

  /// "Sun–Thu 8–11 pm · Ari Tennenbaum · '27": the poster's last line.
  static String lastLine(Business b) => '${b.hours} · ${ownerLine(b)}';

  /// How tall the poster for [b] is when it is [width] wide: its fixed parts and each part's words, measured in the
  /// font the poster draws them in (as a card on the board is measured, BusinessPaperCard.heightFor). For an unlisted
  /// service: its name and the notice. [daysLeft] is the notice's second line.
  static double heightFor(
    Business b, {
    required double width,
    required BuildContext context,
    String daysLeft = '',
    ShownServiceRating? rating,
  }) {
    final double inner = width - 2 * padding;
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final TextStyle base = DefaultTextStyle.of(context).style;
    double tall(String text, TextStyle style, int maxLines) {
      final TextStyle measured = base.merge(style);
      final String shown =
          WholeWordText.fit(text, style: measured, maxLines: maxLines, maxWidth: inner, textScaler: scaler);
      final TextPainter painter = TextPainter(
        text: TextSpan(text: shown, style: measured),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        maxLines: maxLines,
      )..layout(maxWidth: inner);
      final double height = painter.height;
      painter.dispose();
      return height;
    }

    if (b.status == BusinessStatus.unlisted) {
      return (goneFixedHeight +
              tall(b.name, BusinessPaperCard.nameStyle, nameMaxLines) +
              _GoneNotice.heightFor(daysLeft, width: inner, context: context))
          .ceilToDouble();
    }
    final double words = tall(b.name, BusinessPaperCard.nameStyle, nameMaxLines) +
        tall(b.description, AppType.footnote, descriptionMaxLines) +
        tall(b.priceNote, BusinessPaperCard.priceStyle, priceMaxLines) +
        tall(lastLine(b), AppType.caption, lastLineMaxLines) +
        (rating == null ? 0 : BusinessPaperCard.ratingLineGap + tall(' ', AppType.caption, 1));
    return (fixedHeight + words).ceilToDouble();
  }

  @override
  Widget build(BuildContext context) {
    final Business b = business;
    final bool gone = b.status == BusinessStatus.unlisted;
    final String daysLeft = serviceDaysLeftWords(b.daysLeftInBookmarks(now));
    final Widget notice = _GoneNotice(daysLeft: daysLeft);
    return Stack(
      key: Key('bookmarked-service-${b.id}'),
      fit: fill ? StackFit.expand : StackFit.loose,
      children: <Widget>[
        Semantics(
          button: true,
          label: gone
              ? 'Service No Longer Available. $daysLeft. ${b.name}.'
              : '${businessSentence(b)}${rating == null ? '' : ' ${rating!.spoken}.'}',
          excludeSemantics: true,
          child: PaperSheet(
            colour: AppBoard.paperWhite,
            tilt: 0,
            onTap: onOpen,
            ringColour: AppColors.brandBlueBright,
            child: Padding(
              padding: const EdgeInsets.all(padding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      CategoryEmblem(category: b.category, size: 32, iconSize: 18),
                      const SizedBox(width: AppSpace.s8),
                      Expanded(
                        child: Text(
                          b.category.label.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppType.kicker.copyWith(color: AppColors.brandBlue),
                        ),
                      ),
                      // Room for the bookmark in the corner.
                      const SizedBox(width: AppSpace.s40),
                    ],
                  ),
                  const SizedBox(height: AppSpace.s8),
                  WholeWordText(
                    b.name,
                    key: Key('bookmarked-service-name-${b.id}'),
                    maxLines: nameMaxLines,
                    style: BusinessPaperCard.nameStyle,
                  ),
                  if (gone) ...<Widget>[
                    // Where what it does, costs and when would be: none of that is offered any more.
                    const SizedBox(height: _goneGap),
                    if (fill) Expanded(child: notice) else notice,
                  ] else ...<Widget>[
                    const SizedBox(height: AppSpace.s4),
                    WholeWordText(b.description, maxLines: descriptionMaxLines, style: AppType.footnote),
                    const SizedBox(height: AppSpace.s8 + AppSpace.s2),
                    const DottedRule(),
                    const SizedBox(height: AppSpace.s8 + AppSpace.s2),
                    WholeWordText(b.priceNote, maxLines: priceMaxLines, style: BusinessPaperCard.priceStyle),
                    const SizedBox(height: AppSpace.s2),
                    WholeWordText(lastLine(b), maxLines: lastLineMaxLines, style: AppType.caption),
                    if (rating case final ShownServiceRating rating) ...<Widget>[
                      const SizedBox(height: BusinessPaperCard.ratingLineGap),
                      RatingLine(
                        key: Key('bookmarked-service-rating-${b.id}'),
                        words: boardRatingWords(context, rating),
                        spoken: rating.spoken,
                        style: AppType.caption,
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
        Positioned(
          top: AppSpace.s4,
          right: AppSpace.s4,
          child: BookmarkDisc(
            key: Key('bookmarked-service-disc-${b.id}'),
            bookmarked: true,
            title: b.name,
            onPicture: false,
            onToggle: onBookmark,
          ),
        ),
      ],
    );
  }
}

/// What an unlisted service's poster says under its name: an icon, the large words "Service No Longer Available"
/// (SRS 3.4: "the large text of 'Service No Longer Available'") and how long it stays in bookmarks, in the middle of
/// a quiet box of the page's colour that fills the poster's width.
class _GoneNotice extends StatelessWidget {
  const _GoneNotice({required this.daysLeft});

  final String daysLeft;

  static const String words = 'Service No Longer Available';

  /// The style of [words]: large on a phone (SRS 3.4); on a laptop one step under the service's name, which leads.
  static TextStyle wordsStyle({required bool laptop}) => laptop ? AppType.subheadStrong : AppType.title3;

  /// The box's own margin, and the gaps between its three lines.
  static const double padding = AppSpace.s12;
  static const double lineGap = AppSpace.s4;

  /// How tall the notice is in a box [width] wide, saying [daysLeft] on its last line.
  static double heightFor(String daysLeft, {required double width, required BuildContext context}) {
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final TextStyle base = DefaultTextStyle.of(context).style;
    double tall(String text, TextStyle style) {
      final TextPainter painter = TextPainter(
        text: TextSpan(text: text, style: base.merge(style)),
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
        textScaler: scaler,
      )..layout(maxWidth: math.max(0, width - 2 * padding));
      final double height = painter.height;
      painter.dispose();
      return height;
    }

    return 2 * padding +
        AppMetrics.discIcon +
        2 * lineGap +
        tall(words, wordsStyle(laptop: StudentDesk.at(context))) +
        tall(daysLeft, AppType.footnote);
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Container(
          key: const Key('service-unavailable-veil'),
          width: double.infinity,
          alignment: Alignment.center,
          padding: const EdgeInsets.all(padding),
          decoration: const ShapeDecoration(
            color: AppColors.canvas,
            shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.panel))),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(AppIcons.unavailable, size: AppMetrics.discIcon, color: AppColors.ink),
              const SizedBox(height: lineGap),
              Text(words, textAlign: TextAlign.center, style: wordsStyle(laptop: StudentDesk.of(context))),
              const SizedBox(height: lineGap),
              Text(daysLeft, textAlign: TextAlign.center, style: AppType.footnote),
            ],
          ),
        ),
      );
}
