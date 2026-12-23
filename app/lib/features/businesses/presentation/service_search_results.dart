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

/// How many services match [query], and the ways to show them (empty boxes when none do): [section], all of them,
/// one row each; and for the laptop, where the listings come first, the first [peek] of them two ways: [top], the
/// same rows (for a column beside the listings), and [strip], side by side on one line (over the listings, where the
/// room has no column to spare). Neither of the short two is ever cut: it holds whole services, and the label still
/// counts them all. Watching through [ref] means Home's results redraw when a service is edited, approved or
/// delisted.
({int count, Widget section, Widget top, Widget strip}) serviceSearchResults(WidgetRef ref, String query) {
  final List<Business> found = ref.watch(serviceSearchProvider(query.trim()));
  const Widget none = SizedBox.shrink();
  if (found.isEmpty) return (count: 0, section: none, top: none, strip: none);
  final List<Business> first = found.take(peek).toList();
  return (
    count: found.length,
    section: ServiceResultsSection(services: found, query: query.trim()),
    top: ServiceResultsSection(services: first, query: query.trim(), total: found.length),
    strip: ServiceResultsStrip(services: first, query: query.trim(), total: found.length),
  );
}

/// How many services the laptop's short results show before "Show all".
const int peek = 3;

/// "3 services match “es”": the label over the results, counting every match.
String servicesMatchWords(int count, String query) =>
    '${count == 1 ? '1 service matches' : '$count services match'} “$query”';

/// "SERVICES · 2 MATCH": one row per matching service, best match first. Tapping a row opens its flyer.
class ServiceResultsSection extends ConsumerWidget {
  const ServiceResultsSection({required this.services, required this.query, this.total, super.key});

  final List<Business> services;
  final String query;

  /// How many match in all, when [services] are only the first of them.
  final int? total;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.groupGap),
      child: GroupedPanel(
        key: const Key('results-services'),
        label: servicesMatchWords(total ?? services.length, query),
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

/// The laptop's short strip of matching services over the listings: the label, then the first [peek] services side
/// by side, each a small white card as wide as a third of the line (the same width however many there are), with its
/// emblem, its name and its kind and price. Clicking one opens its page.
class ServiceResultsStrip extends ConsumerWidget {
  const ServiceResultsStrip({required this.services, required this.query, required this.total, super.key});

  final List<Business> services;
  final String query;
  final int total;

  /// Between two cards.
  static const double gap = AppSpace.s12;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      key: const Key('results-services'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(left: AppSpace.s4, bottom: AppSpace.s8),
          child: Semantics(
            header: true,
            child: Text(servicesMatchWords(total, query).toUpperCase(), style: AppType.kicker),
          ),
        ),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (int i = 0; i < peek; i++) ...<Widget>[
                if (i > 0) const SizedBox(width: gap),
                Expanded(
                  child: i < services.length
                      ? _ServiceResultCard(
                          business: services[i],
                          onTap: () {
                            playHaptic(ref, Haptic.light);
                            showBusinessFlyer(context, services[i]);
                          },
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// One service in the laptop's strip: a white card that tints under the mouse.
class _ServiceResultCard extends StatefulWidget {
  const _ServiceResultCard({required this.business, required this.onTap});

  final Business business;
  final VoidCallback onTap;

  @override
  State<_ServiceResultCard> createState() => _ServiceResultCardState();
}

class _ServiceResultCardState extends State<_ServiceResultCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final Business b = widget.business;
    return Semantics(
      button: true,
      label: 'Service: ${businessSentence(b)}',
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          key: Key('result-service-${b.id}'),
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: Container(
            padding: const EdgeInsets.all(AppSpace.s12),
            decoration: ShapeDecoration(
              color: _hovered ? AppColors.rowHover : AppColors.surface,
              shape: const RoundedSuperellipseBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.panel))),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                CategoryEmblem(category: b.category, size: 32, iconSize: 18),
                const SizedBox(width: AppSpace.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      // Plain text (it can be measured before it is laid out, which the strip's one height needs),
                      // with room for whole names.
                      Text(b.name, maxLines: 3, overflow: TextOverflow.ellipsis, style: AppType.subheadStrong),
                      const SizedBox(height: AppSpace.s2),
                      Text(
                        '${b.category.label} · ${b.priceNote}',
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.footnote,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
