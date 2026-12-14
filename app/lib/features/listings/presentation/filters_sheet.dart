// The filters sheet: a glass panel that slides up over Home. It sets what Home shows: the order, the categories,
// the price range, the sale format, the major and the condition. Spec 4.5; SRS 3.3 (Filter) and 4.1.2 (search
// controls: keyword, category, price range and format, each shown when active and clearable).
//
// It changes the app's one ListingFilters (listingFiltersProvider) as each chip is tapped or each price typed, so the
// button at the bottom can show a live count ("Show 23 listings") and Home is already right when the sheet closes.
// Nothing inside the sheet is glass: glass on glass turns to mud, so the chips are flat ("inset chips") and the two
// price boxes are solid white.
//
// The categories are whatever the category catalog offers (category_catalog.dart): the top-level ones not retired,
// by their current names and in their current order. The chips are made by going through that list, and nothing
// here names one.
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/glass/lcm_glass.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/error_line.dart';
import '../../../core/widgets/fade_mask.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/inset_chip.dart';
import '../../../core/widgets/main_button.dart';
import '../data/category_catalog.dart';
import '../data/category_providers.dart';
import '../data/listing.dart';
import '../data/listing_filters.dart';
import '../data/listings_providers.dart';

/// The top prices the sheet offers as shortcuts, in dollars. 0 stands for "Free". These are the bands the WhatsApp
/// research recommends (docs/research/whatsapp-chat-signal.md): most real posts were under $100.
const List<int> priceBands = <int>[0, 20, 50, 100, 250];

/// The words on a price chip: "Free", "Under $20".
String priceBandLabel(int band) => band == 0 ? 'Free' : 'Under \$$band';

/// The highest price a band lets through, in whole dollars. "Under $20" stops at $19; "Free" at $0.
int maxPriceForBand(int band) => band == 0 ? 0 : band - 1;

/// The words for a price range the filters hold, for the chip on Home: a band's own words when the range is
/// exactly a band ("Under $20", "Free"), otherwise "$10 to $50", "$10 and up" or "Up to $35". Null for no range.
String? priceRangeLabel(int? min, int? max) {
  if ((min == null || min == 0) && max != null) {
    for (final int band in priceBands) {
      if (max == maxPriceForBand(band)) return priceBandLabel(band);
    }
  }
  return priceRangeWords(min, max);
}

/// What the button at the bottom of the sheet says for [count] matches. It states a number only when the app has
/// one: the whole answer ("Show 23 listings"), or a floor ("Show 50+ listings") when the server has another page or
/// more match than LCM loads. While the server is still being asked, or did not answer, it says "Show listings".
String showListingsLabel(ListingCount count) {
  final int shown = count.shown;
  return switch (count.progress) {
    ResultsProgress.complete => switch (shown) {
        0 => 'No matches',
        1 => 'Show 1 listing',
        _ => 'Show $shown listings',
      },
    ResultsProgress.moreToLoad => shown == 0 ? 'Show listings' : 'Show $shown+ listings',
    ResultsProgress.beyondLimit => shown == 0 ? 'No matches' : 'Show $shown+ listings',
    ResultsProgress.searching || ResultsProgress.unanswered => 'Show listings',
  };
}

/// Opens the filters sheet. It slides up from the bottom; the filters button stays where it is in the search
/// row. (It used to grow out of the button, which hid the button while the sheet was open and left a hole in
/// the row.)
Future<void> showFiltersSheet(BuildContext context) {
  final ProviderContainer providers = ProviderScope.containerOf(context, listen: false);
  return showLcmGlassSheet<void>(
    context: context,
    halfHeight: FiltersSheet.restingHeight(
      context,
      providers.read(listingFiltersProvider),
      providers.read(categoryCatalogProvider),
    ),
    builder: (BuildContext context) => const FiltersSheet(),
  );
}

class FiltersSheet extends ConsumerWidget {
  const FiltersSheet({super.key});

  /// The sheet's header: the 20 points that hold the drag handle, then the 56-point row with "Filters".
  static const double headerHeight = AppSpace.s20 + AppSpace.s56;

  /// The pinned footer: 12 above the 56-point button, 24 under it.
  static const double footerHeight = AppSpace.s12 + AppCards.formRow + AppSpace.s24;

  /// How tall the sheet rests, in points: just tall enough that its list ends in a gap between two sections.
  ///
  /// So at rest every heading on show has its first row of chips whole under it, and nothing is left half-hidden
  /// in the fade above the button (review round 2, capture 07: the PRICE chips peeked out as a row of tops). It
  /// ends after the PRICE section when that fits in 85 % of the screen, and otherwise after the CATEGORY chips
  /// (since SRS slice 2 the price section has two boxes as well as its chips, and the sort list a fifth row, so at
  /// the reference phone's text size it rests after CATEGORY; PRICE and FORMAT are one short scroll away). Worked
  /// out from the same sizes the list is drawn with, at the phone's text size and width.
  static double restingHeight(BuildContext context, ListingFilters filters, CategoryCatalog catalog) {
    final Size screen = MediaQuery.sizeOf(context);
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final TextStyle base = DefaultTextStyle.of(context).style;
    // The sheet floats 8 in from each side; the list has 24 of padding each side inside it.
    final double listWidth = screen.width - 2 * AppSpace.s8 - 2 * AppSpace.s24;
    double lineOf(TextStyle style) => scaler.scale(style.fontSize!) * style.height!;
    final double label = lineOf(AppType.kicker) + AppSpace.s8 + AppSpace.s2;
    final double sortRow = lineOf(AppType.headline) > AppCards.sortRow ? lineOf(AppType.headline) : AppCards.sortRow;
    final double categories = InsetChipWrap.heightFor(
      <String>[for (final CatalogCategory c in catalog.offeredTopLevel) c.name],
      maxWidth: listWidth,
      scaler: scaler,
      base: base,
      ticked: <String>{
        for (final CatalogCategory c in catalog.offeredTopLevel)
          if (filters.categories.contains(c.slug)) c.name,
      },
    );
    final double prices = InsetChipWrap.heightFor(
      <String>['Any', for (final int band in priceBands) priceBandLabel(band)],
      maxWidth: listWidth,
      scaler: scaler,
      base: base,
      ticked: <String>{priceRangeLabel(filters.minPrice, filters.maxPrice) ?? 'Any'},
    );
    final double boxRow = lineOf(AppType.body) + 2 * AppSpace.s16 > AppCards.formRow
        ? lineOf(AppType.body) + 2 * AppSpace.s16
        : AppCards.formRow;
    final double throughCategories =
        AppMetrics.chromeFade + label + ListingSort.values.length * sortRow + AppSpace.s24 + label + categories;
    final double throughPrices = throughCategories + AppSpace.s24 + label + boxRow + AppSpace.s12 + prices;
    // The list's own fade above the button, which the last chips on show must stay clear of.
    double sheetFor(double list) => headerHeight + list + AppMetrics.chromeFade + footerHeight;
    final double most = screen.height * 0.85;
    if (sheetFor(throughPrices) <= most) return sheetFor(throughPrices);
    final double afterCategories = sheetFor(throughCategories);
    return afterCategories < most ? afterCategories : most;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ListingFilters filters = ref.watch(listingFiltersProvider);
    final ListingFiltersNotifier change = ref.read(listingFiltersProvider.notifier);
    final List<String> majors = ref.watch(listingMajorsProvider);
    final ListingCount count = ref.watch(visibleListingCountProvider);
    // The keyboard (for the price boxes) covers the bottom of a glass sheet, so the list gets that much more room
    // at its end and the box being typed in can scroll up above the keyboard.
    final double keyboard = MediaQuery.viewInsetsOf(context).bottom;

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
        // very end of the list) nothing is dimmed, and the sheet rests at a height that ends between two sections
        // (restingHeight).
        Expanded(
          child: FadeMask(
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(
                AppSpace.s24,
                AppMetrics.chromeFade,
                AppSpace.s24,
                AppMetrics.chromeFade + keyboard,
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
                    for (final CatalogCategory category in ref.watch(categoryCatalogProvider).offeredTopLevel)
                      InsetChip(
                        key: Key('filter-category-${category.slug}'),
                        label: category.name,
                        selected: filters.categories.contains(category.slug),
                        onTap: () => tapped(() => change.toggleCategory(category.slug)),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpace.s24),
                const _SectionLabel('Price'),
                _PriceRange(keyboard: keyboard),
                const SizedBox(height: AppSpace.s12),
                InsetChipWrap(
                  children: <Widget>[
                    InsetChip(
                      key: const Key('filter-price-any'),
                      label: 'Any',
                      selected: !filters.hasPriceRange,
                      onTap: () => tapped(change.setPriceRange),
                    ),
                    for (final int band in priceBands)
                      InsetChip(
                        key: Key('filter-price-$band'),
                        label: priceBandLabel(band),
                        selected: (filters.minPrice ?? 0) == 0 && filters.maxPrice == maxPriceForBand(band),
                        onTap: () => tapped(() => change.setPriceRange(max: maxPriceForBand(band))),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpace.s24),
                const _SectionLabel('Format'),
                InsetChipWrap(
                  children: <Widget>[
                    for (final SaleFormat format in SaleFormat.values)
                      InsetChip(
                        key: Key('filter-format-${format.name}'),
                        label: format.filterLabel,
                        selected: filters.formats.contains(format),
                        onTap: () => tapped(() => change.toggleFormat(format)),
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
            onPressed: count.isNone ? null : () => Navigator.of(context).maybePop(),
          ),
        ),
      ],
    );
  }
}

/// The two price boxes, "From $" and "To $", in whole dollars. What is typed sets the range at once (so the count
/// on the button follows); a chip below, or Reset, writes its range back into the boxes.
class _PriceRange extends ConsumerStatefulWidget {
  const _PriceRange({required this.keyboard});

  /// How tall the keyboard is right now (0 when it is down), so a box scrolls clear of it.
  final double keyboard;

  @override
  ConsumerState<_PriceRange> createState() => _PriceRangeState();
}

class _PriceRangeState extends ConsumerState<_PriceRange> {
  late final TextEditingController _min =
      TextEditingController(text: _words(ref.read(listingFiltersProvider).minPrice));
  late final TextEditingController _max =
      TextEditingController(text: _words(ref.read(listingFiltersProvider).maxPrice));

  static String _words(int? dollars) => dollars == null ? '' : '$dollars';

  static int? _dollars(String text) => int.tryParse(text.trim());

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  void _typed() {
    ref.read(listingFiltersProvider.notifier).setPriceRange(min: _dollars(_min.text), max: _dollars(_max.text));
  }

  /// Puts [value] in [box] when the box does not already say it (so typing is never interrupted).
  static void _show(TextEditingController box, int? value) {
    if (_dollars(box.text) != value) box.text = _words(value);
  }

  @override
  Widget build(BuildContext context) {
    // A chip or Reset changed the range: write it into the boxes.
    ref.listen<ListingFilters>(listingFiltersProvider, (ListingFilters? before, ListingFilters now) {
      _show(_min, now.minPrice);
      _show(_max, now.maxPrice);
    });
    final ListingFilters filters = ref.watch(listingFiltersProvider);
    final int? min = filters.minPrice;
    final int? max = filters.maxPrice;
    final bool backwards = min != null && max != null && min > max;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: _PriceBox(
                key: const Key('filter-price-min'),
                controller: _min,
                placeholder: 'From',
                spoken: 'Lowest price, in dollars',
                error: backwards,
                keyboard: widget.keyboard,
                onChanged: _typed,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8),
              child: Text('to', style: AppType.subhead.copyWith(color: AppColors.inkSecondary)),
            ),
            Expanded(
              child: _PriceBox(
                key: const Key('filter-price-max'),
                controller: _max,
                placeholder: 'To',
                spoken: 'Highest price, in dollars',
                error: backwards,
                keyboard: widget.keyboard,
                onChanged: _typed,
              ),
            ),
          ],
        ),
        if (backwards) ...<Widget>[
          const SizedBox(height: AppSpace.s8),
          const ErrorLine('The lowest price is above the highest. Lower "From" or raise "To".'),
        ],
      ],
    );
  }
}

/// One price box: solid white with an outline (red while the range is backwards), a dollar sign in front, the
/// number keypad, whole dollars only.
class _PriceBox extends StatelessWidget {
  const _PriceBox({
    required this.controller,
    required this.placeholder,
    required this.spoken,
    required this.error,
    required this.keyboard,
    required this.onChanged,
    super.key,
  });

  final TextEditingController controller;
  final String placeholder;
  final String spoken;
  final bool error;
  final double keyboard;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: spoken,
      textField: true,
      child: CupertinoTextField(
        controller: controller,
        placeholder: placeholder,
        placeholderStyle: AppType.body.copyWith(color: AppColors.inkTertiary),
        style: AppType.body,
        cursorColor: AppColors.brandBlue,
        keyboardType: TextInputType.number,
        inputFormatters: <TextInputFormatter>[
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(6),
        ],
        // The number keypad has no return key: tapping anywhere else puts it away.
        onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
        // Keeps the box clear of the keyboard, which covers the bottom of the sheet.
        scrollPadding: EdgeInsets.only(bottom: keyboard + AppSpace.s24),
        prefix: Padding(
          padding: const EdgeInsets.only(left: AppSpace.s16),
          child: Text('\$', style: AppType.body.copyWith(color: AppColors.inkSecondary)),
        ),
        padding: const EdgeInsets.fromLTRB(AppSpace.s4, AppSpace.s16, AppSpace.s16, AppSpace.s16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.field),
          border: Border.all(
            color: error ? AppColors.danger : AppColors.fieldBorder,
            width: error ? AppGate.errorOutline : 1,
          ),
        ),
        onChanged: (_) => onChanged(),
      ),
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
