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
// - A service its owner delisted stays here for 30 days under a veil with the large words "Service No Longer
//   Available" (SRS 3.4), still openable but with no way to contact the owner; then it is gone without a trace.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/bookmark_disc.dart';
import '../../../core/widgets/corkboard/cork_painters.dart';
import '../../../core/widgets/corkboard/paper_sheet.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/tab_page.dart';
import '../../../core/widgets/toast.dart';
import '../../../core/widgets/whole_word_text.dart';
import '../../auth/data/session.dart';
import '../data/business.dart';
import '../data/businesses_providers.dart';
import 'business_card.dart';
import 'business_flyer.dart';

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
              message: 'Open a service on the Service Hub and tap the bookmark in its corner to keep it here.',
              actionLabel: 'Browse services',
              onAction: () => context.go(RoutePaths.services),
            ),
          ),
        ],
      );
    }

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
          sliver: SliverList.separated(
            itemCount: bookmarked.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpace.cardGap),
            itemBuilder: (BuildContext context, int i) => BookmarkedServiceCard(
              business: bookmarked[i],
              now: now,
              onOpen: () {
                playHaptic(ref, Haptic.light);
                showBusinessFlyer(context, bookmarked[i]);
              },
              onBookmark: () => ref.read(bookmarkedBusinessIdsProvider.notifier).toggle(bookmarked[i].id),
            ),
          ),
        ),
      ],
    );
  }
}

/// One bookmarked service as a small white poster: its kind, name, what it does, price, hours and who runs it, with
/// the bookmark (always on here) in its top right corner. A delisted service is covered by a veil that says so in
/// large words; the bookmark stays on top of the veil, so it can still be removed.
class BookmarkedServiceCard extends StatelessWidget {
  const BookmarkedServiceCard({
    required this.business,
    required this.now,
    required this.onOpen,
    required this.onBookmark,
    super.key,
  });

  final Business business;
  final DateTime now;
  final VoidCallback onOpen;
  final VoidCallback onBookmark;

  @override
  Widget build(BuildContext context) {
    final Business b = business;
    final bool gone = b.status == BusinessStatus.unlisted;
    final String daysLeft = serviceDaysLeftWords(b.daysLeftInBookmarks(now));
    return Stack(
      key: Key('bookmarked-service-${b.id}'),
      children: <Widget>[
        Semantics(
          button: true,
          label: gone ? 'Service No Longer Available. $daysLeft. ${b.name}.' : businessSentence(b),
          excludeSemantics: true,
          child: PaperSheet(
            colour: AppBoard.paperWhite,
            tilt: 0,
            onTap: onOpen,
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.s16),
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
                  WholeWordText(b.name, maxLines: 2, style: BusinessPaperCard.nameStyle),
                  const SizedBox(height: AppSpace.s4),
                  WholeWordText(b.description, maxLines: 3, style: AppType.footnote),
                  const SizedBox(height: AppSpace.s8 + AppSpace.s2),
                  const DottedRule(),
                  const SizedBox(height: AppSpace.s8 + AppSpace.s2),
                  WholeWordText(b.priceNote, maxLines: 2, style: BusinessPaperCard.priceStyle),
                  const SizedBox(height: AppSpace.s2),
                  WholeWordText('${b.hours} · ${ownerLine(b)}', maxLines: 2, style: AppType.caption),
                ],
              ),
            ),
          ),
        ),
        if (gone)
          Positioned.fill(
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: ClipRRect(
                  borderRadius: const BorderRadius.all(Radius.circular(AppRadius.paper)),
                  child: ColoredBox(
                    key: const Key('service-unavailable-veil'),
                    color: AppColors.unavailableVeil,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpace.s16),
                      child: Center(
                        // The words sit on a solid patch of the page colour: under a see-through veil, the
                        // poster's own words showed on either side of them (seen in the simulator).
                        child: DecoratedBox(
                          decoration: const ShapeDecoration(
                            color: AppColors.canvas,
                            shape: RoundedSuperellipseBorder(
                              borderRadius: BorderRadius.all(Radius.circular(AppRadius.panel)),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s12),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                const Icon(AppIcons.unavailable, size: AppMetrics.discIcon, color: AppColors.ink),
                                const SizedBox(height: AppSpace.s4),
                                // SRS 3.4: "the large text of 'Service No Longer Available'".
                                const Text(
                                  'Service No Longer Available',
                                  textAlign: TextAlign.center,
                                  style: AppType.title3,
                                ),
                                const SizedBox(height: AppSpace.s4),
                                Text(daysLeft, textAlign: TextAlign.center, style: AppType.footnote),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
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
