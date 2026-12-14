// The small pieces Home's results page gains in the SERVER build, where the server answers the search a page at a
// time (data/server_search.dart): the words for a count the app does not fully have, the one quiet line shown when
// the server did not answer, and the "Show more" row under the results. Home puts the two widgets in only when the
// build uses the server; the demo build's results are always whole, so it shows none of this.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_tokens.dart';
import '../data/listing_filters.dart';
import '../data/listings_providers.dart';
import '../data/server_listings.dart';
import '../data/server_search.dart';

/// What the quiet line says when the server's search did not answer. The listings under it are the ones that match
/// among those the app already holds.
const String searchUnansweredWords =
    'The full search did not answer. These are matches from the listings already loaded.';

/// What the row under the results says once the most results a search loads are on the page.
const String searchMostWords =
    'Only the first $searchMostResults results are loaded. Add a word or a filter to narrow the search.';

/// What the row under the results says when they come from the listings Home holds and Home's fetch stopped at its
/// limit: the server was not asked (see searchRequestFor for when it is), so older listings are not among them.
const String searchHeldOnlyWords =
    'Only the newest $homeListingsLimit listings are loaded. Add a word, a category or a price to search them all.';

/// The line above the results when it cannot be the plain count ("6 listings match “desk”"), or null when the plain
/// count is right. It never states a total the app does not have:
/// - the server is still being asked: "Searching for “desk”…";
/// - the server has another page, or more match than LCM loads: "50+ listings match “desk”";
/// - nothing on the page yet and another page to fetch: "No matches yet for “desk”".
/// When the server did not answer, the plain count stays (it counts the listings on the page) and the quiet line
/// under it says where they come from.
String? unsettledResultsLine(ListingResults results, String query) {
  final int count = results.listings.length;
  final String atLeast = query.isEmpty ? '$count+ listings match' : '$count+ listings match “$query”';
  return switch (results.progress) {
    ResultsProgress.complete || ResultsProgress.unanswered => null,
    ResultsProgress.searching => query.isEmpty ? 'Searching…' : 'Searching for “$query”…',
    ResultsProgress.moreToLoad when count == 0 => query.isEmpty ? 'No matches yet' : 'No matches yet for “$query”',
    ResultsProgress.moreToLoad => atLeast,
    ResultsProgress.beyondLimit => count == 0 ? null : atLeast,
  };
}

/// The one quiet line over the results when the server's search did not answer, with Try again. It takes no room
/// at any other time. Never an error page: the matches the app could find itself stay on show under it.
class SearchNotice extends ConsumerWidget {
  const SearchNotice({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool unanswered = ref.watch(
      listingResultsProvider.select((ListingResults results) => results.progress == ResultsProgress.unanswered),
    );
    if (!unanswered) return const SizedBox.shrink();
    return _QuietLine(
      key: const Key('search-unanswered'),
      words: searchUnansweredWords,
      action: 'Try again',
      actionKey: const Key('search-retry'),
      onAction: () => ref.read(serverSearchProvider.notifier).retry(),
    );
  }
}

/// The row under the results: "Show more" while the server has another page, a line when the page did not load
/// (with Try again), and a line when more match than LCM has loaded. It takes no room when the results are whole.
class SearchMoreRow extends ConsumerWidget {
  const SearchMoreRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Only the four things the row is drawn from, so a new page of rows does not redraw it for nothing.
    final ({bool more, bool most, bool loading, bool failed}) search = ref.watch(
      serverSearchProvider.select(
        (ServerSearchState s) =>
            (more: s.hasMore, most: s.reachedMost, loading: s.loadingMore, failed: s.moreFailure != null),
      ),
    );
    final bool beyondLimit = ref.watch(
      listingResultsProvider.select((ListingResults results) => results.progress == ResultsProgress.beyondLimit),
    );
    void fetch() => ref.read(serverSearchProvider.notifier).more();

    if (search.most) return const _QuietLine(key: Key('search-most'), words: searchMostWords, top: AppSpace.s8);
    // Past the limit without the server having stopped a search: these are the listings Home holds, and it holds
    // only the newest.
    if (beyondLimit) {
      return const _QuietLine(key: Key('search-held-only'), words: searchHeldOnlyWords, top: AppSpace.s8);
    }
    if (!search.more) return const SizedBox.shrink();
    if (search.failed) {
      return _QuietLine(
        key: const Key('search-more-failed'),
        top: AppSpace.s8,
        words: 'More listings did not load.',
        action: 'Try again',
        actionKey: const Key('search-more-retry'),
        onAction: fetch,
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.s4, bottom: AppSpace.s12),
      child: Center(
        child: search.loading
            ? ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
                child: Center(
                  widthFactor: 1,
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      'Loading more…',
                      key: const Key('search-more-loading'),
                      style: AppType.footnote.copyWith(color: AppColors.inkSecondary),
                    ),
                  ),
                ),
              )
            : _WordButton(
                key: const Key('search-more'),
                label: 'Show more',
                spoken: 'Show more listings',
                onTap: fetch,
              ),
      ),
    );
  }
}

/// A sentence in the page's quiet grey, with an optional word to tap at its end.
class _QuietLine extends StatelessWidget {
  const _QuietLine({required this.words, this.action, this.actionKey, this.onAction, this.top = 0, super.key});

  final String words;

  /// The gap above the line (the line under the results needs one; the line over them sits under the count).
  final double top;
  final String? action;
  final Key? actionKey;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final String? action = this.action;
    final VoidCallback? onAction = this.onAction;
    return Padding(
      padding: EdgeInsets.fromLTRB(AppSpace.gutter, top, AppSpace.gutter, AppSpace.s12),
      child: Row(
        children: <Widget>[
          Expanded(
            // VoiceOver reads the sentence out when it appears.
            child: Semantics(
              liveRegion: true,
              child: Text(words, style: AppType.footnote.copyWith(color: AppColors.inkSecondary)),
            ),
          ),
          if (action != null && onAction != null) ...<Widget>[
            const SizedBox(width: AppSpace.s12),
            _WordButton(key: actionKey, label: action, onTap: onAction),
          ],
        ],
      ),
    );
  }
}

/// A word that acts as a button ("Try again", "Show more"), in the blue the page uses for a link, with room around
/// it for a finger.
class _WordButton extends StatelessWidget {
  const _WordButton({required this.label, required this.onTap, this.spoken, super.key});

  final String label;

  /// What a screen reader says, when the word alone would not say enough.
  final String? spoken;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: spoken ?? label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget, minWidth: AppSpace.s56 + AppSpace.s8),
          child: Center(
            widthFactor: 1,
            child: Text(label, style: AppType.footnoteStrong.copyWith(color: AppColors.brandBlueBright)),
          ),
        ),
      ),
    );
  }
}
