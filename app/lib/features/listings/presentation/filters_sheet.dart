// The filters sheet: a glass panel that slides up over Home. It sets what Home shows: the order,
// the categories, the top price, the condition and the major. Spec 4.5.
//
// It changes the app's one ListingFilters (listingFiltersProvider) as each chip is tapped, so the button at the
// bottom can show a live count ("Show 23 listings") and Home is already right when the sheet closes. Nothing
// inside the sheet is glass: glass on glass turns to mud, so the chips are flat ("inset chips").
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/glass/lcm_glass.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/fade_mask.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/inset_chip.dart';
import '../../../core/widgets/main_button.dart';
import '../data/listing.dart';
import '../data/listing_categories.dart';
import '../data/listing_filters.dart';
import '../data/listings_providers.dart';

/// The top prices the sheet offers, in dollars. 0 stands for "Free". These are the bands the WhatsApp research
/// recommends (docs/research/whatsapp-chat-signal.md): most real posts were under $100.
const List<int> priceBands = <int>[0, 20, 50, 100, 250];

/// The words on a price chip: "Free", "Under $20".
String priceBandLabel(int band) => band == 0 ? 'Free' : 'Under \$$band';

/// The highest price a band lets through, in whole dollars. "Under $20" stops at $19; "Free" at $0.
int maxPriceForBand(int band) => band == 0 ? 0 : band - 1;

/// The words for a top price the filters hold: 19 gives "Under $20", 0 gives "Free".
String maxPriceLabel(int maxPrice) => priceBandLabel(maxPrice == 0 ? 0 : maxPrice + 1);

/// What the button at the bottom of the sheet says for [count] matches.
String showListingsLabel(int count) => switch (count) {
      0 => 'No matches',
      1 => 'Show 1 listing',
      _ => 'Show $count listings',
    };

/// Opens the filters sheet. It slides up from the bottom; the filters button stays where it is in the search
/// row. (It used to grow out of the button, which hid the button while the sheet was open and left a hole in
/// the row.)
Future<void> showFiltersSheet(BuildContext context) {
  final ListingFilters filters = ProviderScope.containerOf(context, listen: false).read(listingFiltersProvider);
  return showLcmGlassSheet<void>(
    context: context,
    halfHeight: FiltersSheet.restingHeight(context, filters),
    builder: (BuildContext context) => const FiltersSheet(),
  );
}

class FiltersSheet extends ConsumerWidget {
  const FiltersSheet({super.key});

  /// The sheet's header: the 20 points that hold the drag handle, then the 56-point row with "Filters".
  static const double headerHeight = AppSpace.s20 + AppSpace.s56;

  /// The pinned footer: 12 above the 56-point button, 24 under it.
  static const double footerHeight = AppSpace.s12 + AppCards.formRow + AppSpace.s24;

  /// How tall the sheet rests, in points: just tall enough that its list ends in the gap after the PRICE chips.
  ///
  /// So at rest every heading on show has its first row of chips whole under it, and nothing is left half-hidden
  /// in the fade above the button (review round 2, capture 07: the PRICE chips peeked out as a row of tops).
  /// Worked out from the same sizes the list is drawn with, at the phone's text size and width. Never more than
  /// 85 % of the screen; the rest of the list is a scroll away.
  static double restingHeight(BuildContext context, ListingFilters filters) {
    final Size screen = MediaQuery.sizeOf(context);
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final TextStyle base = DefaultTextStyle.of(context).style;
    // The sheet floats 8 in from each side; the list has 24 of padding each side inside it.
    final double listWidth = screen.width - 2 * AppSpace.s8 - 2 * AppSpace.s24;
    double lineOf(TextStyle style) => scaler.scale(style.fontSize!) * style.height!;
    final double label = lineOf(AppType.kicker) + AppSpace.s8 + AppSpace.s2;
    final double sortRow = lineOf(AppType.headline) > AppCards.sortRow ? lineOf(AppType.headline) : AppCards.sortRow;
    final double categories = InsetChipWrap.heightFor(
      <String>[for (final ListingCategory c in ListingCategory.values) c.label],
      maxWidth: listWidth,
      scaler: scaler,
      base: base,
      ticked: <String>{for (final ListingCategory c in filters.categories) c.label},
    );
    final double prices = InsetChipWrap.heightFor(
      <String>['Any', for (final int band in priceBands) priceBandLabel(band)],
      maxWidth: listWidth,
      scaler: scaler,
      base: base,
      ticked: <String>{filters.maxPrice == null ? 'Any' : maxPriceLabel(filters.maxPrice!)},
    );
    final double list = AppMetrics.chromeFade +
        label +
        ListingSort.values.length * sortRow +
        AppSpace.s24 +
        label +
        categories +
        AppSpace.s24 +
        label +
        prices +
        // The list's own fade above the button, which the price chips must stay clear of.
        AppMetrics.chromeFade;
    final double wanted = headerHeight + list + footerHeight;
    final double most = screen.height * 0.85;
    return wanted < most ? wanted : most;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ListingFilters filters = ref.watch(listingFiltersProvider);
    final ListingFiltersNotifier change = ref.read(listingFiltersProvider.notifier);
    final List<String> majors = ref.watch(listingMajorsProvider);
    final int count = ref.watch(visibleListingCountProvider);

    void tapped(VoidCallback act) {
      playHaptic(ref, Haptic.selection);
      act();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // The header. The first 20 points of a sheet hold its drag handle.
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s24, AppSpace.s20, AppSpace.s12, 0),
          child: SizedBox(
            height: AppSpace.s56,
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Semantics(header: true, child: const Text('Filters', style: AppType.title3)),
                ),
                _TextAction(
                  key: const Key('filters-reset'),
                  label: 'Reset',
                  // Nothing to reset: the word greys out but stays readable.
                  onTap: filters == ListingFilters.none ? null : () => tapped(change.reset),
                ),
              ],
            ),
          ),
        ),
        // The list dissolves over 16 points at its top and bottom, so a row is never sliced by the header or by
        // the button: it fades out first. The list's own padding is as long as the fade, so at rest (and at the
        // very end of the list) nothing is dimmed, and the sheet rests at a height that ends between two rows
        // (restingHeight).
        Expanded(
          child: FadeMask(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.s24,
                AppMetrics.chromeFade,
                AppSpace.s24,
                AppMetrics.chromeFade,
              ),
              children: <Widget>[
                const _SectionLabel('Sort by'),
                for (final ListingSort sort in ListingSort.values)
                  _SortRow(
                    key: Key('sort-${sort.name}'),
                    label: sort.label,
                    chosen: filters.sort == sort,
                    onTap: () => tapped(() => change.setSort(sort)),
                  ),
                const SizedBox(height: AppSpace.s24),
                const _SectionLabel('Category'),
                InsetChipWrap(
                  children: <Widget>[
                    for (final ListingCategory category in ListingCategory.values)
                      InsetChip(
                        key: Key('filter-category-${category.name}'),
                        label: category.label,
                        selected: filters.categories.contains(category),
                        onTap: () => tapped(() => change.toggleCategory(category)),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpace.s24),
                const _SectionLabel('Price'),
                InsetChipWrap(
                  children: <Widget>[
                    InsetChip(
                      key: const Key('filter-price-any'),
                      label: 'Any',
                      selected: filters.maxPrice == null,
                      onTap: () => tapped(change.setPriceRange),
                    ),
                    for (final int band in priceBands)
                      InsetChip(
                        key: Key('filter-price-$band'),
                        label: priceBandLabel(band),
                        selected: filters.maxPrice == maxPriceForBand(band),
                        onTap: () => tapped(() => change.setPriceRange(max: maxPriceForBand(band))),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpace.s24),
                const _SectionLabel('Major'),
                InsetChipWrap(
                  children: <Widget>[
                    for (final String major in majors)
                      InsetChip(
                        key: Key('filter-major-$major'),
                        label: major,
                        selected: filters.majors.contains(major),
                        onTap: () => tapped(() => change.toggleMajor(major)),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpace.s24),
                const _SectionLabel('Condition'),
                InsetChipWrap(
                  children: <Widget>[
                    for (final ListingCondition condition in ListingCondition.values)
                      InsetChip(
                        key: Key('filter-condition-${condition.name}'),
                        label: condition.label,
                        selected: filters.conditions.contains(condition),
                        onTap: () => tapped(() => change.toggleCondition(condition)),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        // The footer, pinned: one main button with the live count.
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s24, AppSpace.s12, AppSpace.s24, AppSpace.s24),
          child: MainButton(
            key: const Key('filters-show'),
            label: showListingsLabel(count),
            onPressed: count == 0 ? null : () => Navigator.of(context).maybePop(),
          ),
        ),
      ],
    );
  }
}

/// The small capitals that open each section of the sheet.
class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s8 + AppSpace.s2),
      child: Semantics(header: true, child: Text(text.toUpperCase(), style: AppType.kicker)),
    );
  }
}

/// One way of sorting: a row 48 tall with a tick on the chosen one.
class _SortRow extends StatelessWidget {
  const _SortRow({required this.label, required this.chosen, required this.onTap, super.key});

  final String label;
  final bool chosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: chosen,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppCards.sortRow),
          child: Row(
            children: <Widget>[
              Expanded(child: Text(label, style: chosen ? AppType.headline : AppType.body)),
              if (chosen) const Icon(AppIcons.tick, size: AppMetrics.chromeIcon, color: AppColors.brandBlueBright),
            ],
          ),
        ),
      ),
    );
  }
}

/// A word that acts as a button ("Reset"), in the brighter blue the sheet tier allows (6.26, spec 3.5).
class _TextAction extends StatelessWidget {
  const _TextAction({required this.label, required this.onTap, super.key});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget, minWidth: AppSpace.s56 + AppSpace.s8),
          child: Center(
            widthFactor: 1,
            child: Text(
              label,
              style: AppType.subheadStrong.copyWith(
                color: onTap == null ? AppColors.inkSecondary : AppColors.brandBlueBright,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
