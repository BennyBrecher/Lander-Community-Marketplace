// The Riverpod providers for the services corkboard: the businesses, the category filter, and pinned businesses.
//
// Everything here is about businesses only. The Saved tab's listing ids live in the listings feature; the pinned
// business ids live HERE, under their own storage key, so the two never share data.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/preferences.dart';
import 'business.dart';
import 'businesses_repository.dart';

/// Where businesses come from. Today the demo data; later the AWS-backed repository replaces this one line.
final Provider<BusinessesRepository> businessesRepositoryProvider =
    Provider<BusinessesRepository>((Ref ref) => const DemoBusinessesRepository());

/// Every business, unfiltered.
final Provider<List<Business>> allBusinessesProvider =
    Provider<List<Business>>((Ref ref) => ref.watch(businessesRepositoryProvider).all());

/// The category the corkboard is showing, or null for "all categories".
class BusinessCategoryFilter extends Notifier<BusinessCategory?> {
  @override
  BusinessCategory? build() => null;

  /// Shows only [category]; picking the category already shown goes back to "all".
  void select(BusinessCategory category) => state = state == category ? null : category;

  void showAll() => state = null;
}

final NotifierProvider<BusinessCategoryFilter, BusinessCategory?> businessCategoryFilterProvider =
    NotifierProvider<BusinessCategoryFilter, BusinessCategory?>(BusinessCategoryFilter.new);

/// The businesses the corkboard shows under the current category filter, most-vouched first.
final Provider<List<Business>> visibleBusinessesProvider = Provider<List<Business>>((Ref ref) {
  final BusinessCategory? category = ref.watch(businessCategoryFilterProvider);
  final List<Business> shown = ref
      .watch(allBusinessesProvider)
      .where((Business b) => category == null || b.category == category)
      .toList();
  shown.sort((Business a, Business b) => b.vouchCount.compareTo(a.vouchCount));
  return shown;
});

/// Whether the corkboard shows only the businesses the student pinned. Off by default.
///
/// It is a separate switch from the category filter: "Pinned" is a chip on the same strip as the categories,
/// so choosing a category turns this off, and choosing Pinned clears the category (services_screen.dart does
/// both taps in one place).
class PinnedOnlyFilter extends Notifier<bool> {
  @override
  bool build() => false;

  void set({required bool pinnedOnly}) => state = pinnedOnly;
}

final NotifierProvider<PinnedOnlyFilter, bool> pinnedOnlyProvider =
    NotifierProvider<PinnedOnlyFilter, bool>(PinnedOnlyFilter.new);

/// What the corkboard pins up: the visible businesses (category filter applied), cut down to the pinned ones
/// when the Pinned chip is on.
final Provider<List<Business>> boardBusinessesProvider = Provider<List<Business>>((Ref ref) {
  final List<Business> visible = ref.watch(visibleBusinessesProvider);
  if (!ref.watch(pinnedOnlyProvider)) return visible;
  final Set<String> pinned = ref.watch(pinnedBusinessIdsProvider);
  return visible.where((Business b) => pinned.contains(b.id)).toList();
});

/// The one business the board features at the top, or null when there is none to show.
///
/// THE RULE IS A PLACEHOLDER: the business the most students vouched for. A real rule (paid placement, a
/// weekly rotation, the newest business) is a decision for Benny. The board never shows the vouch count
/// itself (design spec, section 10, question 2).
///
/// A filter applies to the featured card too: with "Barbers" chosen, a sandwich business must not sit at the
/// top of the board. So while a category (or Pinned) is on, the featured business shows only if the filter
/// lets it through.
final Provider<Business?> featuredBusinessProvider = Provider<Business?>((Ref ref) {
  final List<Business> all = ref.watch(allBusinessesProvider);
  if (all.isEmpty) return null;
  Business best = all.first;
  for (final Business b in all) {
    if (b.vouchCount > best.vouchCount) best = b;
  }
  final bool filtered = ref.watch(businessCategoryFilterProvider) != null || ref.watch(pinnedOnlyProvider);
  if (filtered && !ref.watch(boardBusinessesProvider).contains(best)) return null;
  return best;
});

/// The storage key the pinned business ids live under. Only this file reads or writes it.
const String pinnedBusinessIdsKey = 'lcm.businesses.pinned_ids';

/// The businesses the student pinned on their corkboard, remembered on the phone across restarts.
class PinnedBusinessIds extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    final List<String> stored =
        ref.watch(sharedPreferencesProvider).getStringList(pinnedBusinessIdsKey) ?? const <String>[];
    return Set<String>.unmodifiable(stored);
  }

  bool isPinned(String businessId) => state.contains(businessId);

  /// Pins the business if it is not pinned, un-pins it if it is.
  void toggle(String businessId) {
    final Set<String> next = state.contains(businessId)
        ? (Set<String>.of(state)..remove(businessId))
        : <String>{...state, businessId};
    state = Set<String>.unmodifiable(next);
    unawaited(ref.read(sharedPreferencesProvider).setStringList(pinnedBusinessIdsKey, next.toList()));
  }
}

final NotifierProvider<PinnedBusinessIds, Set<String>> pinnedBusinessIdsProvider =
    NotifierProvider<PinnedBusinessIds, Set<String>>(PinnedBusinessIds.new);
