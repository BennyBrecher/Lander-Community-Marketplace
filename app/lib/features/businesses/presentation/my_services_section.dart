// The Account page's services section (SRS 4.1.4, owner management; SRS 3.4): "Create Service", then MY SERVICES,
// each with its status word (Waiting for review, Available, Not approved) and its Edit and Delete controls. Once the
// student has a service, its first row opens their business dashboard (business_dashboard_screen.dart). And the
// "Business Owner" chip, which the Account page shows under the student's name once one of their services is
// approved (SRS 3.4: "this user is now recognized as a Business Owner").
//
// Both live in the businesses world and are handed to the Account page by the router, so the Account page itself
// imports neither listings nor businesses (it is a "frame"; docs/srs-conformance-plan.md, section 2.3).
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/badge.dart';
import '../../../core/widgets/grouped_panel.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/whole_word_text.dart';
import '../data/business.dart';
import '../data/businesses_providers.dart';
import '../data/my_business.dart';
import '../data/my_business_providers.dart';
import '../data/my_business_words.dart';
import 'business_card.dart';
import 'business_flyer.dart';
import 'service_form_screen.dart';

/// The status word's colours: green for a service that is up, yellow while it waits, grey when turned down.
BadgeTone serviceStatusTone(BusinessStatus status) => switch (status) {
      BusinessStatus.available => BadgeTone.active,
      BusinessStatus.waiting => BadgeTone.pending,
      BusinessStatus.notApproved || BusinessStatus.unlisted => BadgeTone.sold,
    };

class MyServicesSection extends ConsumerWidget {
  const MyServicesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<Business> mine = ref.watch(myServicesProvider);
    // The way to the business dashboard, once the student has a service to see on it. An unlisted one still inside
    // its days counts: this list hides it, the dashboard shows its countdown.
    final MyBusiness? business = ref.watch(myBusinessProvider)?.businessOrNull;
    return GroupedPanel(
      key: const Key('account-services'),
      label: 'My services',
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
      dividers: true,
      note: 'A new service waits for college staff to approve it, then goes on the Service Hub.',
      children: <Widget>[
        if (business != null && business.services.isNotEmpty)
          _BusinessDashboardRow(
            summary: myBusinessSummaryWords(business),
            onTap: () {
              playHaptic(ref, Haptic.selection);
              context.push(RoutePaths.business);
            },
          ),
        _CreateServiceRow(
          onTap: () {
            playHaptic(ref, Haptic.selection);
            context.push(RoutePaths.newService);
          },
        ),
        if (mine.isEmpty)
          const _QuietRow(key: Key('account-no-services'), text: 'No services yet. Yours will show here.')
        else
          for (final Business b in mine)
            _MyServiceRow(
              business: b,
              onOpen: () => showBusinessFlyer(context, b),
              onEdit: () {
                playHaptic(ref, Haptic.selection);
                context.push(RoutePaths.editService(b.id));
              },
              onDelete: () => unawaited(showDelistSheet(context, ref, b)),
            ),
      ],
    );
  }
}

/// "Business dashboard": the row that opens the student's business dashboard, with one line saying what is on it
/// ("3 services. 2 chats waiting for your reply."). Drawn like the row that opens the staff dashboard: the name in
/// link blue, the line under it, and a chevron.
class _BusinessDashboardRow extends StatelessWidget {
  const _BusinessDashboardRow({required this.summary, required this.onTap});

  final String summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$myBusinessTitle. $summary',
      excludeSemantics: true,
      child: GestureDetector(
        key: const Key('account-business-dashboard'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppCards.formRow),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
            child: Row(
              children: <Widget>[
                const Icon(AppIcons.businessOwner, size: AppMetrics.discIcon, color: AppColors.brandBlueBright),
                const SizedBox(width: AppSpace.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(myBusinessTitle, style: AppType.headline.copyWith(color: AppColors.brandBlueBright)),
                      Text(summary, key: const Key('account-business-dashboard-summary'), style: AppType.footnote),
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

/// "Create Service" (SRS 3.4: "In the account page press the 'Create Service' button"): a whole row in link blue.
/// Not a second solid blue button: the page's one main button is "Post a listing" (spec 4.7, one per screen).
class _CreateServiceRow extends StatelessWidget {
  const _CreateServiceRow({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Create Service',
      excludeSemantics: true,
      child: GestureDetector(
        key: const Key('account-create-service'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppCards.formRow),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
            child: Row(
              children: <Widget>[
                const Icon(AppIcons.createService, size: AppMetrics.discIcon, color: AppColors.brandBlueBright),
                const SizedBox(width: AppSpace.s12),
                Expanded(
                  child: Text('Create Service', style: AppType.headline.copyWith(color: AppColors.brandBlueBright)),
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

/// One of the student's services: its emblem, name, status word and what the status means, then Edit and Delete.
class _MyServiceRow extends StatelessWidget {
  const _MyServiceRow({required this.business, required this.onOpen, required this.onEdit, required this.onDelete});

  final Business business;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  /// One sentence on what the status means for the owner.
  static String explain(Business b) => switch (b.status) {
        BusinessStatus.waiting => 'College staff are reviewing it. It is not on the Service Hub yet.',
        BusinessStatus.available => 'On the Service Hub and in search.',
        BusinessStatus.notApproved =>
          'Not approved: ${_ended(b.reviewNote ?? 'no reason given')} Edit it to send it again.',
        BusinessStatus.unlisted => 'Delisted.',
      };

  /// [words] ending in one full stop, whether or not staff typed one (it read "like this one.. Edit it").
  static String _ended(String words) {
    final String trimmed = words.trimRight();
    return RegExp(r'[.!?]$').hasMatch(trimmed) ? trimmed : '$trimmed.';
  }

  @override
  Widget build(BuildContext context) {
    final Business b = business;
    return Column(
      key: Key('account-service-${b.id}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Semantics(
          button: true,
          label: '${b.name}, ${b.status.label}. ${explain(b)}',
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onOpen,
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpace.s12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  CategoryEmblem(category: b.category, size: 40, iconSize: 22),
                  const SizedBox(width: AppSpace.s12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        WholeWordText(b.name, maxLines: 2, style: AppType.subheadStrong),
                        const SizedBox(height: AppSpace.s4),
                        LcmBadge(
                          key: Key('account-service-status-${b.id}'),
                          label: b.status.label,
                          tone: serviceStatusTone(b.status),
                        ),
                        const SizedBox(height: AppSpace.s4),
                        Text(explain(b), style: AppType.footnote),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        // Edit and Delete at the row's right-hand end, under the words, so the name keeps the whole width.
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: <Widget>[
            _RowAction(
              key: Key('account-service-edit-${b.id}'),
              label: 'Edit',
              semantics: 'Edit ${b.name}',
              icon: AppIcons.edit,
              colour: AppColors.brandBlueBright,
              onTap: onEdit,
            ),
            const SizedBox(width: AppSpace.s16),
            _RowAction(
              key: Key('account-service-delete-${b.id}'),
              label: 'Delete',
              semantics: 'Delete ${b.name}',
              icon: AppIcons.delete,
              colour: AppColors.danger,
              onTap: onDelete,
            ),
          ],
        ),
      ],
    );
  }
}

/// A small text button with an icon and a 44 tap area: Edit (link blue) or Delete (red).
class _RowAction extends StatelessWidget {
  const _RowAction({
    required this.label,
    required this.semantics,
    required this.icon,
    required this.colour,
    required this.onTap,
    super.key,
  });

  final String label;
  final String semantics;
  final IconData icon;
  final Color colour;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semantics,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget, minWidth: AppMetrics.minTapTarget),
          child: Center(
            widthFactor: 1,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(icon, size: AppSpace.s16, color: colour),
                const SizedBox(width: AppSpace.s4),
                Text(label, style: AppType.subheadStrong.copyWith(color: colour)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One quiet sentence filling a panel row (the empty "My services").
class _QuietRow extends StatelessWidget {
  const _QuietRow({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppCards.formRow),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s16),
        child: Text(text, style: AppType.subhead.copyWith(color: AppColors.inkSecondary)),
      ),
    );
  }
}

/// "Business Owner": a pale blue chip with a shop-front icon, shown only once the signed-in student owns an approved
/// service (SRS 2.3 B and 3.4). Nothing at all otherwise. Its words carry the meaning; the colour only helps.
class BusinessOwnerChip extends ConsumerWidget {
  const BusinessOwnerChip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(isBusinessOwnerProvider)) return const SizedBox.shrink();
    // The 8-point gap before it travels with it, so the Account page centres the verified chip alone when this one
    // is not shown.
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: AppSpace.s8),
      child: _chip(),
    );
  }

  Widget _chip() {
    return Container(
      key: const Key('account-business-owner'),
      constraints: const BoxConstraints(minHeight: AppCards.verifiedChipHeight),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12, vertical: AppSpace.s4),
      decoration: const ShapeDecoration(color: AppColors.emblemFill, shape: StadiumBorder()),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(AppIcons.businessOwner, size: AppSpace.s16, color: AppColors.brandBlue),
          const SizedBox(width: AppSpace.s4 + AppSpace.s2),
          Flexible(child: Text('Business Owner', style: AppType.footnoteStrong.copyWith(color: AppColors.brandBlue))),
        ],
      ),
    );
  }
}
