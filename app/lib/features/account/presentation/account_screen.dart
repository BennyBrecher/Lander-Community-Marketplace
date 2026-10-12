// The Account page (slides in over the tabs): who is signed in, what they have posted, and the way out. Spec 4.11.
//
// Top to bottom: the big initials disc (the header's small disc flies here and grows into it), the student's
// name, major and class year, the "Verified Lander student" chip, three numbers counted from the data, the
// "Post a listing" button, MY LISTINGS (each with an Edit button and a status word), DETAILS, and "Sign out",
// which asks first.
//
// The profile is the invented demo student in listings/data/demo_listings.dart until real accounts arrive with
// the AWS backend; the email is the one that was typed at the gate.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/glass/lcm_glass.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/account_avatar.dart';
import '../../../core/widgets/badge.dart';
import '../../../core/widgets/grouped_panel.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/main_button.dart';
import '../../../core/widgets/price_tag.dart';
import '../../../core/widgets/pushed_page.dart';
import '../../../core/widgets/whole_word_text.dart';
import '../../auth/data/session.dart';
import '../../listings/data/listing.dart';
import '../../listings/data/listing_words.dart';
import '../../listings/data/listings_providers.dart';
import '../../listings/presentation/tiles/listing_tile.dart';
import '../../saved/data/saved_listings.dart';

/// The signed-in student's own listings, newest first.
final Provider<List<Listing>> myListingsProvider = Provider<List<Listing>>((Ref ref) {
  final String me = ref.watch(currentStudentProvider).id;
  final List<Listing> mine = ref.watch(allListingsProvider).where((Listing l) => l.seller.id == me).toList()
    ..sort((Listing a, Listing b) => b.postedAt.compareTo(a.postedAt));
  return List<Listing>.unmodifiable(mine);
});

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final bool? out = await showLcmGlassSheet<bool>(
      context: context,
      halfHeight: 0.34,
      builder: (BuildContext sheetContext) => _SignOutSheet(
        onSignOut: () => Navigator.of(sheetContext).pop(true),
        onStay: () => Navigator.of(sheetContext).pop(false),
      ),
    );
    if (out != true) return;
    // The router watches the session: with nobody signed in it shows the gate, over everything.
    ref.read(sessionProvider.notifier).signOut();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String? email = ref.watch(sessionProvider);
    final Seller student = ref.watch(currentStudentProvider);
    final List<Listing> mine = ref.watch(myListingsProvider);
    final int saved = ref.watch(savedListingsProvider).length;
    final int viewed = ref.watch(viewingHistoryProvider).length;
    final String? pickup = ref.watch(usualPickupSpotProvider);
    final DateTime now = ref.watch(listingsNowProvider);

    return PushedPage(
      title: 'Account',
      slivers: <Widget>[
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.gutter, AppSpace.s8, AppSpace.gutter, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // The header's small disc flies here and grows into this one (they share a hero tag).
                Center(
                  child: AccountAvatar(
                    initials: initialsFromName(student.name),
                    size: AppCards.profileDisc,
                    hero: true,
                  ),
                ),
                const SizedBox(height: AppSpace.s16),
                Semantics(
                  header: true,
                  child: Text(
                    student.name,
                    key: const Key('account-name'),
                    textAlign: TextAlign.center,
                    style: AppType.title1,
                  ),
                ),
                const SizedBox(height: AppSpace.s4),
                Text(
                  '${student.major} · Class of ${student.classYear}',
                  key: const Key('account-major'),
                  textAlign: TextAlign.center,
                  style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
                ),
                if (student.verified) ...<Widget>[
                  const SizedBox(height: AppSpace.s12),
                  const Center(child: _VerifiedChip()),
                ],
                const SizedBox(height: AppSpace.s24),
                Row(
                  children: <Widget>[
                    _StatPanel(key: const Key('account-stat-listings'), number: mine.length, word: 'Listings'),
                    const SizedBox(width: AppSpace.cardGap),
                    _StatPanel(key: const Key('account-stat-saved'), number: saved, word: 'Saved'),
                    const SizedBox(width: AppSpace.cardGap),
                    _StatPanel(key: const Key('account-stat-viewed'), number: viewed, word: 'Viewed'),
                  ],
                ),
                const SizedBox(height: AppSpace.s24),
                MainButton(
                  key: const Key('account-post'),
                  label: 'Post a listing',
                  height: 52,
                  onPressed: () {
                    playHaptic(ref, Haptic.selection);
                    context.push(RoutePaths.postListing);
                  },
                ),
              ],
            ),
          ),
        ),
        const SliverPadding(padding: EdgeInsets.only(top: AppSpace.groupGap)),
        SliverToBoxAdapter(
          child: GroupedPanel(
            label: 'My listings',
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
            dividers: true,
            children: <Widget>[
              if (mine.isEmpty)
                const _QuietRow(
                  key: Key('account-no-listings'),
                  text: 'Nothing posted yet. Your listings will show here.',
                )
              else
                for (final Listing listing in mine)
                  _MyListingRow(
                    listing: listing,
                    now: now,
                    onOpen: () => context.push(RoutePaths.listing(listing.id, from: 'account')),
                    onEdit: () {
                      playHaptic(ref, Haptic.selection);
                      context.push(RoutePaths.editListing(listing.id));
                    },
                  ),
            ],
          ),
        ),
        const SliverPadding(padding: EdgeInsets.only(top: AppSpace.groupGap)),
        SliverToBoxAdapter(
          child: GroupedPanel(
            label: 'Details',
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
            dividers: true,
            note: 'The pickup spot is set in Settings.',
            children: <Widget>[
              FactRow(
                key: const Key('account-email'),
                icon: AppIcons.email,
                label: 'School email',
                value: email ?? '',
              ),
              FactRow(icon: AppIcons.major, label: 'Major', value: student.major),
              FactRow(icon: AppIcons.classYear, label: 'Class year', value: '${student.classYear}'),
              FactRow(
                key: const Key('account-pickup'),
                icon: AppIcons.pickup,
                label: 'Pickup spot',
                value: pickup ?? 'Not set',
              ),
            ],
          ),
        ),
        const SliverPadding(padding: EdgeInsets.only(top: AppSpace.groupGap)),
        SliverToBoxAdapter(
          child: GroupedPanel(
            padding: EdgeInsets.zero,
            children: <Widget>[
              _SignOutRow(onTap: () => unawaited(_confirmSignOut(context, ref))),
            ],
          ),
        ),
      ],
    );
  }
}

/// "Verified Lander student": a pale blue chip with the tick-in-a-badge icon. Its words carry the meaning; the
/// colour only helps (spec 7).
class _VerifiedChip extends StatelessWidget {
  const _VerifiedChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('account-verified'),
      constraints: const BoxConstraints(minHeight: AppCards.verifiedChipHeight),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12, vertical: AppSpace.s4),
      decoration: const ShapeDecoration(color: AppColors.emblemFill, shape: StadiumBorder()),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(AppIcons.verified, size: AppSpace.s16, color: AppColors.brandBlue),
          const SizedBox(width: AppSpace.s4 + AppSpace.s2),
          Flexible(
            child: Text(
              'Verified Lander student',
              style: AppType.footnoteStrong.copyWith(color: AppColors.brandBlue),
            ),
          ),
        ],
      ),
    );
  }
}

/// One of the three numbers: a big figure over a word, on a white panel.
class _StatPanel extends StatelessWidget {
  const _StatPanel({required this.number, required this.word, super.key});

  final int number;
  final String word;

  @override
  Widget build(BuildContext context) {
    // MergeSemantics: a screen reader says "3 Listings" as one thing.
    return Expanded(
      child: MergeSemantics(
        child: Container(
          constraints: const BoxConstraints(minHeight: AppCards.statPanelHeight),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8, vertical: AppSpace.s12),
          decoration: const ShapeDecoration(
            color: AppColors.surface,
            shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.panel))),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Text('$number', style: AppType.title2.copyWith(fontFeatures: AppType.price.fontFeatures)),
              const SizedBox(height: AppSpace.s2),
              Text(word, maxLines: 1, style: AppType.footnote),
            ],
          ),
        ),
      ),
    );
  }
}

/// One of the student's own listings: its small picture, title, price, a status word, and Edit.
class _MyListingRow extends StatelessWidget {
  const _MyListingRow({required this.listing, required this.now, required this.onOpen, required this.onEdit});

  final Listing listing;
  final DateTime now;
  final VoidCallback onOpen;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final Auction? auction = listing.auction;
    // The status is a WORD (spec 7): a listing that is up is Active; an auction that closed has Ended.
    final (String status, BadgeTone tone) = auction != null && !auction.isLiveAt(now)
        ? ('Ended', BadgeTone.sold)
        : ('Active', BadgeTone.active);

    final Widget details = Semantics(
      button: true,
      label: '${displayTitle(listing)}, ${PriceTag.format(listing.currentPrice.toDouble())}, $status',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onOpen,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppCards.myListingRow),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
            child: Row(
              children: <Widget>[
                SizedBox(
                  width: AppCards.myListingThumbWidth,
                  height: AppCards.myListingThumbHeight,
                  child: ListingTile(
                    listing: listing,
                    corners: const BorderRadius.all(Radius.circular(AppRadius.thumb)),
                  ),
                ),
                const SizedBox(width: AppSpace.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      WholeWordText(
                        keepLastWordAttached(displayTitle(listing)),
                        maxLines: 2,
                        style: AppType.subheadStrong,
                      ),
                      const SizedBox(height: AppSpace.s4),
                      // Wrap, not Row: at large text sizes the status word drops under the price.
                      Wrap(
                        spacing: AppSpace.s8,
                        runSpacing: AppSpace.s4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          PriceTag(
                            amount: listing.currentPrice.toDouble(),
                            size: PriceSize.small,
                            perMonth: pricedPerMonth(listing.category),
                          ),
                          LcmBadge(label: status, tone: tone),
                        ],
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
    final Widget edit =
        _EditButton(key: Key('account-edit-${listing.id}'), title: displayTitle(listing), onTap: onEdit);

    // At large text sizes a big "Edit" beside the words would leave the title a sliver of the row, cut to a word
    // or two. So Edit drops under them, at the same right-hand end, and the title gets the width.
    if (MediaQuery.textScalerOf(context).scale(1) > AppType.stackRowsAbove) {
      return Column(
        key: Key('account-listing-${listing.id}'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          details,
          Align(alignment: AlignmentDirectional.centerEnd, child: edit),
        ],
      );
    }
    return Row(
      key: Key('account-listing-${listing.id}'),
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Expanded(child: details),
        edit,
      ],
    );
  }
}

/// "Edit" in link blue, with a 44 tap area, at the right end of a listing's row.
class _EditButton extends StatelessWidget {
  const _EditButton({required this.title, required this.onTap, super.key});

  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Edit $title',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget, minWidth: AppMetrics.minTapTarget),
          child: Center(
            widthFactor: 1,
            child: Padding(
              padding: const EdgeInsets.only(left: AppSpace.s12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Icon(AppIcons.edit, size: AppSpace.s16, color: AppColors.brandBlueBright),
                  const SizedBox(width: AppSpace.s4),
                  Text('Edit', style: AppType.subheadStrong.copyWith(color: AppColors.brandBlueBright)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One quiet sentence filling a panel row (the empty "My listings").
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

/// The "Sign out" row: red, with the door icon, the whole row one tap area.
class _SignOutRow extends StatelessWidget {
  const _SignOutRow({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Sign out',
      excludeSemantics: true,
      child: GestureDetector(
        key: const Key('account-sign-out'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppCards.formRow),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                const Icon(AppIcons.signOut, size: AppMetrics.discIcon, color: AppColors.danger),
                const SizedBox(width: AppSpace.s8),
                Text('Sign out', style: AppType.headline.copyWith(color: AppColors.danger)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The sheet that asks before signing out. Nothing on it is glass (it sits ON glass, spec 3.4).
class _SignOutSheet extends StatelessWidget {
  const _SignOutSheet({required this.onSignOut, required this.onStay});

  final VoidCallback onSignOut;
  final VoidCallback onStay;

  @override
  Widget build(BuildContext context) {
    // Scrolls, so at large text sizes the buttons are still reachable inside the sheet's fixed height.
    return SingleChildScrollView(
      // The top 20 points of a sheet hold its drag handle.
      padding: const EdgeInsets.fromLTRB(AppSpace.s24, AppSpace.s20 + AppSpace.s16, AppSpace.s24, AppSpace.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Semantics(header: true, child: const Text('Sign out of LCM?', style: AppType.title3)),
          const SizedBox(height: AppSpace.s8),
          Text(
            'You will need your Lander email to sign back in. Your saved listings stay on this phone.',
            style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
          ),
          const SizedBox(height: AppSpace.s24),
          MainButton(key: const Key('sign-out-confirm'), label: 'Sign out', danger: true, onPressed: onSignOut),
          const SizedBox(height: AppSpace.s8),
          Semantics(
            button: true,
            label: 'Stay signed in',
            excludeSemantics: true,
            child: GestureDetector(
              key: const Key('sign-out-cancel'),
              behavior: HitTestBehavior.opaque,
              onTap: onStay,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
                child: Center(
                  child: Text(
                    'Stay signed in',
                    style: AppType.subheadStrong.copyWith(color: AppColors.brandBlueBright),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
