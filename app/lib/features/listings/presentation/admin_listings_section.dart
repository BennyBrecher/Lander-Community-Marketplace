// The admin dashboard's listings section (SRS 2.3 C; SRS 4.1.4, administrative context): the item listings counted
// by status, and the ones their sellers deleted that are still inside their 30 days in bookmarks, with the days left.
//
// It shows only what the signed-in admin may see: college staff their own college, a developer every college or the
// one chosen in the dashboard's switcher ([tenantFilter]). It lives in the listings world; the admin dashboard
// (features/admin/) is a frame that imports neither world, and the router hands it this section.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/grouped_panel.dart';
import '../../auth/data/account.dart';
import '../../auth/data/session.dart';
import '../../auth/data/tenants.dart';
import '../data/listing.dart';
import '../data/listing_words.dart';
import '../data/listings_providers.dart';

/// The listings an admin may see, narrowed to the college [tenantFilter] (null = every college they may see). Empty
/// for a student. Listings deleted more than 30 days ago are gone for admins too.
final adminListingsProvider = Provider.family<List<Listing>, String?>((Ref ref, String? tenantFilter) {
  final Account? me = ref.watch(currentAccountProvider);
  if (me == null || !me.role.mayOpenDashboard) return const <Listing>[];
  final DateTime now = ref.watch(listingsNowProvider);
  return List<Listing>.unmodifiable(
    ref.watch(allListingsProvider).where(
          (Listing l) =>
              me.administers(l.tenantId) && (tenantFilter == null || l.tenantId == tenantFilter) && !l.isPurgedAt(now),
        ),
  );
});

class AdminListingsSection extends ConsumerWidget {
  const AdminListingsSection({required this.tenantFilter, super.key});

  /// The college the dashboard is narrowed to, or null for every college the admin may see.
  final String? tenantFilter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<Listing> all = ref.watch(adminListingsProvider(tenantFilter));
    final DateTime now = ref.watch(listingsNowProvider);
    final List<Listing> removed = all.where((Listing l) => !l.isAvailable).toList()
      ..sort((Listing a, Listing b) => a.daysLeftInBookmarks(now).compareTo(b.daysLeftInBookmarks(now)));
    final bool manyColleges = tenantFilter == null && all.map((Listing l) => l.tenantId).toSet().length > 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        GroupedPanel(
          key: const Key('admin-listings-counts'),
          label: 'Item listings by status',
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
          dividers: true,
          children: <Widget>[
            for (final ListingStatus status in ListingStatus.values)
              FactRow(
                key: Key('admin-listings-${status.name}'),
                label: status.label,
                value: '${all.where((Listing l) => l.status == status).length}',
              ),
          ],
        ),
        if (removed.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpace.groupGap),
          GroupedPanel(
            key: const Key('admin-listings-removed'),
            label: 'Deleted, still in bookmarks',
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
            dividers: true,
            children: <Widget>[
              for (final Listing l in removed)
                FactRow(
                  key: Key('admin-removed-${l.id}'),
                  label: manyColleges ? '${displayTitle(l)} · ${tenantById(l.tenantId)?.name ?? l.tenantId}' : displayTitle(l),
                  value: bookmarkDaysLeftWords(l.daysLeftInBookmarks(now)),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
