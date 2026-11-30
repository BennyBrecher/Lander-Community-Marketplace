// The services part of Home's search results (SRS 3.3, Search: the student "has a specific item/service in mind";
// SRS 3.4, Editing A Service: an edit shows "everywhere including Homepage, SERP, Service Hub, and Bookmarks").
//
// Home lives in the listings world and must not import this one, so the router hands Home the plain function
// [serviceSearchResults] below. Home calls it with the words typed and gets back how many services match and the
// section to show; it never sees a Business. Only services the student can browse appear: Available ones of their
// own college (a delisted or waiting service never does).
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/grouped_panel.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/whole_word_text.dart';
import '../data/business.dart';
import '../data/service_search.dart';
import 'business_card.dart';
import 'business_flyer.dart';

/// How many services match [query], and the section that shows them (an empty box when none do). Watching through
/// [ref] means Home's results redraw when a service is edited, approved or delisted.
({int count, Widget section}) serviceSearchResults(WidgetRef ref, String query) {
  final List<Business> found = ref.watch(serviceSearchProvider(query.trim()));
  if (found.isEmpty) return (count: 0, section: const SizedBox.shrink());
  return (count: found.length, section: ServiceResultsSection(services: found, query: query.trim()));
}

/// "SERVICES · 2 MATCH": one row per matching service, best match first. Tapping a row opens its flyer.
class ServiceResultsSection extends ConsumerWidget {
  const ServiceResultsSection({required this.services, required this.query, super.key});

  final List<Business> services;
  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String count = services.length == 1 ? '1 service matches' : '${services.length} services match';
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.groupGap),
      child: GroupedPanel(
        key: const Key('results-services'),
        label: '$count “$query”',
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
        dividers: true,
        children: <Widget>[
          for (final Business b in services)
            _ServiceResultRow(
              business: b,
              onTap: () {
                playHaptic(ref, Haptic.light);
                showBusinessFlyer(context, b);
              },
            ),
        ],
      ),
    );
  }
}

/// One matching service: its emblem, its name, and its kind and price, with a chevron saying it opens.
class _ServiceResultRow extends StatelessWidget {
  const _ServiceResultRow({required this.business, required this.onTap});

  final Business business;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Business b = business;
    return Semantics(
      button: true,
      label: 'Service: ${businessSentence(b)}',
      excludeSemantics: true,
      child: GestureDetector(
        key: Key('result-service-${b.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppCards.formRow),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
            child: Row(
              children: <Widget>[
                CategoryEmblem(category: b.category, size: 40, iconSize: 22),
                const SizedBox(width: AppSpace.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      WholeWordText(b.name, maxLines: 2, style: AppType.subheadStrong),
                      const SizedBox(height: AppSpace.s2),
                      Text(
                        '${b.category.label} · ${b.priceNote}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.footnote,
                      ),
                    ],
                  ),
                ),
                const Icon(AppIcons.chevron, size: AppSpace.s24, color: AppColors.inkTertiary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
