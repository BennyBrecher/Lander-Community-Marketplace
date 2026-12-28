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
//
// IN A LAPTOP-WIDTH WINDOW the same filters are a dialog laid out for a laptop ([_FiltersDialogBody]), in the middle
// of the window:
//   - the order is ONE line: "Sort by" and the five ways side by side in the dashboards' segmented control;
//   - the five other sections stand in TWO COLUMNS (category, format, condition | price, major), so at a laptop's
//     768 points of height every filter is in view with nothing to scroll;
//   - at the foot "Cancel" and the count button, side by side. The filters still change as each chip is pressed
//     (so the count on the button is live, and Home behind the dialog follows), and "Show 23 listings" keeps them.
//     Closing it any other way ("Cancel", Escape, a click outside) puts the filters back as they were when it opened.
// The dialog is the dashboards' own (core/widgets/dashboard: showDeskDialog), drawn here a second time only because
// that one is fixed at one column of words (520 points) and two columns of chips need more ([_showFiltersDialog]).
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Material, MaterialType;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/glass/lcm_glass.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/error_line.dart';
import '../../../core/widgets/fade_mask.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/inset_chip.dart';
import '../../../core/widgets/main_button.dart';
import '../../../core/widgets/message_sheet.dart' show SheetDialogButtons;
import '../../../core/widgets/whole_dollars.dart';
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
Future<void> showFiltersSheet(BuildContext context) async {
  final ProviderContainer providers = ProviderScope.containerOf(context, listen: false);
  // In a laptop-width window: a dialog in the middle of it. Only its count button keeps what was chosen in it.
  if (isDesktopWidth(context)) {
    final ListingFilters before = providers.read(listingFiltersProvider);
    final bool? kept = await _showFiltersDialog(context);
    if (kept != true) putFiltersBack(providers, before);
    return;
  }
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

class FiltersSheet extends ConsumerStatefulWidget {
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

  /// The laptop's dialog: this wide at most (two columns of chips and the margin around them), and no taller than
  /// most of the window. (840 until 2026-12-15, when a laptop's chip began keeping its tick's room chosen or not, so
  /// choosing one never moves the others: the chips grew, and the dialog with them, so every filter still shows.)
  static const double dialogWidth = 900;

  /// The dialog's most height, as a share of the window's. (0.88 until export F: the fifth condition, Worn, takes a
  /// second line of chips, and a window 768 tall then had to scroll to show it.)
  static const double dialogMostOfWindow = 0.92;

  @override
  ConsumerState<FiltersSheet> createState() => _FiltersSheetState();
}

class _FiltersSheetState extends ConsumerState<FiltersSheet> {
  /// What is in the two price boxes. Kept here, over the boxes, because Reset answers to it too: a refused amount
  /// ("12.50") is in no filter, and Reset must still take it away.
  late final TextEditingController _min = _priceBox(ref.read(listingFiltersProvider).minPrice);
  late final TextEditingController _max = _priceBox(ref.read(listingFiltersProvider).maxPrice);

  /// True while either box holds any text.
  bool _priceTyped = false;

  @override
  void initState() {
    super.initState();
    _priceTyped = _min.text.isNotEmpty || _max.text.isNotEmpty;
  }

  TextEditingController _priceBox(int? dollars) =>
      TextEditingController(text: _PriceRangeState._words(dollars))..addListener(_priceTextChanged);

  void _priceTextChanged() {
    final bool typed = _min.text.isNotEmpty || _max.text.isNotEmpty;
    if (typed != _priceTyped) setState(() => _priceTyped = typed);
  }

  /// Every filter off, and both boxes empty (a refused amount too, whose red sentence goes with it).
  void _reset() {
    ref.read(listingFiltersProvider.notifier).reset();
    _min.clear();
    _max.clear();
  }

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // The laptop's dialog has its own layout (see the top of this file).
    if (DashDesktop.of(context)) {
      return _FiltersDialogBody(min: _min, max: _max, priceTyped: _priceTyped, onReset: _reset);
    }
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

    const double side = AppSpace.s24;
    final VoidCallback? reset = filters == ListingFilters.none && !_priceTyped ? null : () => tapped(_reset);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // The header. The first 20 points of a sheet hold its drag handle.
        Padding(
          padding: const EdgeInsets.fromLTRB(side, AppSpace.s20, AppSpace.s12, 0),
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
                  onTap: reset,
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
              padding: EdgeInsets.fromLTRB(side, AppMetrics.chromeFade, side, AppMetrics.chromeFade + keyboard),
              // (The laptop's dialog draws the same six sections itself: [_FiltersDialogBody].)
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
                _PriceRange(min: _min, max: _max, keyboard: keyboard),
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
                // No heading over nothing: until a listing carries a major there is none to filter by.
                if (majors.isNotEmpty) ...<Widget>[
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
                ],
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

/// Puts the app's filters back to [before]: what closing the laptop's dialog without its count button does. (The
/// filters are changed one at a time, by the same calls the chips make.)
void putFiltersBack(ProviderContainer providers, ListingFilters before) {
  if (providers.read(listingFiltersProvider) == before) return;
  final ListingFiltersNotifier change = providers.read(listingFiltersProvider.notifier);
  change.reset();
  before.categories.forEach(change.toggleCategory);
  before.formats.forEach(change.toggleFormat);
  before.conditions.forEach(change.toggleCondition);
  before.majors.forEach(change.toggleMajor);
  change
    ..setPriceRange(min: before.minPrice, max: before.maxPrice)
    ..setSort(before.sort);
}

/// Opens the filters as the laptop's dialog; completes with true when its count button closed it. It is the
/// dashboards' dialog (core/widgets/dashboard, showDeskDialog: the same dimmed page, white box, corners, shadow,
/// fade and Escape), only wider.
Future<bool?> _showFiltersDialog(BuildContext context) => showGeneralDialog<bool>(
      context: context,
      // Above every page, like the phone's sheets.
      useRootNavigator: true,
      barrierDismissible: true,
      barrierLabel: 'Close',
      barrierColor: AppColors.scrim,
      transitionDuration: AppMotion.fade,
      pageBuilder: (BuildContext dialogContext, _, _) {
        final Size window = MediaQuery.sizeOf(dialogContext);
        return SafeArea(
          minimum: const EdgeInsets.all(AppSpace.s24),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: FiltersSheet.dialogWidth,
                maxHeight: math.max(240, window.height * FiltersSheet.dialogMostOfWindow),
              ),
              child: Semantics(
                scopesRoute: true,
                explicitChildNodes: true,
                child: const DecoratedBox(
                  decoration: ShapeDecoration(
                    color: AppColors.surface,
                    shadows: AppShadows.lift,
                    shape: RoundedSuperellipseBorder(
                      borderRadius: BorderRadius.all(Radius.circular(AppRadius.feature)),
                    ),
                  ),
                  child: ClipRSuperellipse(
                    borderRadius: BorderRadius.all(Radius.circular(AppRadius.feature)),
                    // Text needs a Material above it for its default style; this one paints nothing.
                    child: Material(
                      type: MaterialType.transparency,
                      child: DashDesktop(child: FiltersSheet()),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
      transitionBuilder: (BuildContext context, Animation<double> arriving, _, Widget dialog) {
        final Animation<double> eased = CurvedAnimation(parent: arriving, curve: AppMotion.fadeCurve);
        // With Reduce Motion on it only fades.
        if (MediaQuery.disableAnimationsOf(context)) return FadeTransition(opacity: eased, child: dialog);
        return FadeTransition(
          opacity: eased,
          child: ScaleTransition(scale: Tween<double>(begin: 0.97, end: 1).animate(eased), child: dialog),
        );
      },
    );

/// The filters laid out for the laptop's dialog. See the top of this file.
class _FiltersDialogBody extends ConsumerWidget {
  const _FiltersDialogBody({
    required this.min,
    required this.max,
    required this.priceTyped,
    required this.onReset,
  });

  /// What is in the two price boxes, whether either holds any text, and what Reset does ([_FiltersSheetState]).
  final TextEditingController min;
  final TextEditingController max;
  final bool priceTyped;
  final VoidCallback onReset;

  /// Between the dialog's two columns, and between two sections of a column.
  static const double _columnGap = AppSpace.s32;
  static const double _sectionGap = AppSpace.s16;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ListingFilters filters = ref.watch(listingFiltersProvider);
    final ListingFiltersNotifier change = ref.read(listingFiltersProvider.notifier);
    final List<String> majors = ref.watch(listingMajorsProvider);
    final ListingCount count = ref.watch(visibleListingCountProvider);

    void tapped(VoidCallback act) {
      playHaptic(ref, Haptic.selection);
      act();
    }

    Widget section(String label, Widget body) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[_SectionLabel(label), body],
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        // The header: the dialog's name, and Reset, which takes every filter off.
        Padding(
          padding: const EdgeInsets.fromLTRB(AppDesk.dialogPadding, AppSpace.s16, AppSpace.s20, AppSpace.s4),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Semantics(header: true, child: const Text('Filters', style: AppType.title3)),
              ),
              DeskButton(
                key: const Key('filters-reset'),
                label: 'Reset',
                kind: DeskButtonKind.plain,
                onTap: filters == ListingFilters.none && !priceTyped ? null : () => tapped(onReset),
              ),
            ],
          ),
        ),
        // The filters. They fit a laptop's window whole; in a shorter one they scroll, the header and foot staying.
        Flexible(
          child: DeskScroll(
            padding: const EdgeInsets.fromLTRB(AppDesk.dialogPadding, AppSpace.s8, AppDesk.dialogPadding, AppSpace.s8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                // The order: one line, the way chosen marked as every such choice is on the laptop.
                Row(
                  children: <Widget>[
                    Semantics(header: true, child: const Text('SORT BY', style: AppType.kicker)),
                    const SizedBox(width: AppSpace.s16),
                    Flexible(
                      // At a very large text size the five ways shrink to fit rather than run out of the dialog.
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: DeskSegmented(
                          key: const Key('filters-sort'),
                          segments: <DeskSegment>[
                            for (final ListingSort sort in ListingSort.values)
                              DeskSegment(
                                key: Key('sort-${sort.name}'),
                                label: sort.label,
                                selected: filters.sort == sort,
                                onTap: () => tapped(() => change.setSort(sort)),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.s20),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        key: const Key('filters-column-what'),
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          section(
                            'Category',
                            InsetChipWrap(
                              children: <Widget>[
                                for (final CatalogCategory category
                                    in ref.watch(categoryCatalogProvider).offeredTopLevel)
                                  InsetChip(
                                    key: Key('filter-category-${category.slug}'),
                                    label: category.name,
                                    selected: filters.categories.contains(category.slug),
                                    onTap: () => tapped(() => change.toggleCategory(category.slug)),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: _sectionGap),
                          section(
                            'Format',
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
                          ),
                          const SizedBox(height: _sectionGap),
                          section(
                            'Condition',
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
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: _columnGap),
                    Expanded(
                      child: Column(
                        key: const Key('filters-column-price'),
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          section(
                            'Price',
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                _PriceRange(min: min, max: max, keyboard: 0, compact: true),
                                const SizedBox(height: AppSpace.s8),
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
                                        selected:
                                            (filters.minPrice ?? 0) == 0 && filters.maxPrice == maxPriceForBand(band),
                                        onTap: () => tapped(() => change.setPriceRange(max: maxPriceForBand(band))),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          if (majors.isNotEmpty) ...<Widget>[
                            const SizedBox(height: _sectionGap),
                            section(
                              'Major',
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
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        // The foot: "Cancel" puts the filters back as they were; the count button keeps them. Each as wide as its
        // words, at the right.
        Padding(
          padding: const EdgeInsets.fromLTRB(AppDesk.dialogPadding, AppSpace.s12, AppDesk.dialogPadding, AppSpace.s20),
          child: SheetDialogButtons(
            mainKey: const Key('filters-show'),
            label: showListingsLabel(count),
            onPressed: count.isNone ? null : () => Navigator.of(context).pop(true),
            cancelKey: const Key('filters-cancel'),
            onCancel: () => Navigator.of(context).maybePop(),
          ),
        ),
      ],
    );
  }
}

/// The two price boxes, "From $" and "To $", in whole dollars. What is typed sets the range at once (so the count
/// on the button follows); a chip below, or Reset, writes its range back into the boxes. A dot is answered at once
/// (core/widgets/whole_dollars.dart): its box counts as empty, and one red sentence under the two says why.
class _PriceRange extends ConsumerStatefulWidget {
  const _PriceRange({required this.min, required this.max, required this.keyboard, this.compact = false});

  /// What is in the two boxes ([_FiltersSheetState] keeps it).
  final TextEditingController min;
  final TextEditingController max;

  /// How tall the keyboard is right now (0 when it is down), so a box scrolls clear of it.
  final double keyboard;

  /// True in the laptop's dialog: the boxes are a mouse's height (40), not a thumb's (56).
  final bool compact;

  @override
  ConsumerState<_PriceRange> createState() => _PriceRangeState();
}

class _PriceRangeState extends ConsumerState<_PriceRange> with AutomaticKeepAliveClientMixin<_PriceRange> {
  TextEditingController get _min => widget.min;
  TextEditingController get _max => widget.max;

  /// Kept while the phone's list is scrolled past the boxes, so they still follow the chips.
  @override
  bool get wantKeepAlive => true;

  static String _words(int? dollars) => dollars == null ? '' : '$dollars';

  static int? _dollars(String text) => hasCents(text) ? null : int.tryParse(text.trim());

  /// The filters as this file's own boxes last set them, and whether they are setting them now: the boxes are not
  /// written over by what was just typed in them.
  ListingFilters? _own;
  bool _typing = false;

  void _typed() {
    _typing = true;
    ref.read(listingFiltersProvider.notifier).setPriceRange(min: _dollars(_min.text), max: _dollars(_max.text));
    _own = ref.read(listingFiltersProvider);
    _typing = false;
    // The range can be the same as before while a dot came or went: the sentence and the outline follow the boxes.
    setState(() {});
  }

  /// Puts [value] in [box] when the box does not already say it. An amount with a dot in it is no amount, so it goes.
  static void _show(TextEditingController box, int? value) {
    if (box.text != _words(value)) box.text = _words(value);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    // A chip changed the range, or Reset took every filter off: write it into the boxes, over an amount with a dot in
    // it too. Not when they set it themselves, and not when some other filter changed.
    ref.listen<ListingFilters>(listingFiltersProvider, (ListingFilters? before, ListingFilters now) {
      if (_typing || identical(now, _own)) return;
      final bool sameRange = before?.minPrice == now.minPrice && before?.maxPrice == now.maxPrice;
      if (sameRange && now != ListingFilters.none) return;
      _show(_min, now.minPrice);
      _show(_max, now.maxPrice);
    });
    final ListingFilters filters = ref.watch(listingFiltersProvider);
    final int? min = filters.minPrice;
    final int? max = filters.maxPrice;
    final bool backwards = min != null && max != null && min > max;
    final bool minCents = hasCents(_min.text);
    final bool maxCents = hasCents(_max.text);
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
                error: backwards || minCents,
                keyboard: widget.keyboard,
                compact: widget.compact,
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
                error: backwards || maxCents,
                keyboard: widget.keyboard,
                compact: widget.compact,
                onChanged: _typed,
              ),
            ),
          ],
        ),
        if (backwards) ...<Widget>[
          const SizedBox(height: AppSpace.s8),
          const ErrorLine('The lowest price is above the highest. Lower "From" or raise "To".'),
        ],
        if (minCents || maxCents) ...<Widget>[
          const SizedBox(height: AppSpace.s8),
          const ErrorLine(wholeDollarsWords, key: Key('filter-price-error')),
        ],
      ],
    );
  }
}

/// One price box: solid white with an outline (red while the range is backwards or a dot is in it), a dollar sign in
/// front, the number keypad, whole dollars only.
class _PriceBox extends StatelessWidget {
  const _PriceBox({
    required this.controller,
    required this.placeholder,
    required this.spoken,
    required this.error,
    required this.keyboard,
    required this.onChanged,
    this.compact = false,
    super.key,
  });

  final TextEditingController controller;
  final String placeholder;
  final String spoken;
  final bool error;
  final double keyboard;
  final VoidCallback onChanged;

  /// True in the laptop's dialog: 40 tall with the dashboards' smaller words and corner.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final TextStyle words = compact ? AppType.subhead : AppType.body;
    // 16 above and below the words makes the phone's 56; 10 makes the laptop's 40.
    final double above = compact ? AppSpace.s8 + AppSpace.s2 : AppSpace.s16;
    // An entry of its own for a screen reader, named: the name joins the box's own entry. (It used to say "text
    // field" as well; two text fields never merge, so the name sat on an entry apart and the box itself went unnamed.)
    return Semantics(
      container: true,
      label: spoken,
      child: CupertinoTextField(
        controller: controller,
        placeholder: placeholder,
        placeholderStyle: words.copyWith(color: AppColors.inkTertiary),
        style: words,
        cursorColor: AppColors.brandBlue,
        keyboardType: TextInputType.number,
        inputFormatters: <TextInputFormatter>[
          // Digits, and a dot so that it is not dropped unseen: the sentence under the boxes answers it.
          FilteringTextInputFormatter.allow(dollarKeys),
          LengthLimitingTextInputFormatter(6),
        ],
        // The number keypad has no return key: tapping anywhere else puts it away.
        onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
        // Keeps the box clear of the keyboard, which covers the bottom of the sheet.
        scrollPadding: EdgeInsets.only(bottom: keyboard + AppSpace.s24),
        prefix: Padding(
          padding: EdgeInsets.only(left: compact ? AppSpace.s12 : AppSpace.s16),
          child: Text('\$', style: words.copyWith(color: AppColors.inkSecondary)),
        ),
        padding: EdgeInsets.fromLTRB(AppSpace.s4, above, compact ? AppSpace.s12 : AppSpace.s16, above),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(compact ? AppRadius.thumb : AppRadius.field),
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
