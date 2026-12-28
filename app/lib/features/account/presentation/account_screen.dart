// The Account page (slides in over the tabs): who is signed in, what they own, and the way out. Spec 4.11, changed
// by the SRS on 2026-10-25 (SRS 3.1 and 4.1.4).
//
// Top to bottom: the big disc (the student's picture, or their initials; the header's small disc flies here and
// grows into it), their name (or username), their major (and class year when known), their rating (since slice 5:
// SRS 3.7, ratings from settled Looking For posts; it opens the list of the ratings about them, with Report, since
// ratings were approved on 2026-12-14), the "Verified ... student" chip, then the SECTIONS the router
// hands in, then DETAILS and "Sign out", which asks first.
//
// This page is a FRAME: it imports neither listings nor businesses. Each kind of thing a student owns is a section
// built in its own world and handed in by core/router/app_router.dart (the items section, since slice 3 the services
// section with "Create Service", and since slice 5 the Looking For requests with "Settle Bounty"), so the two kinds
// of data never meet here (AGENTS.md rule 7). The "Business Owner" chip beside "Verified" is handed in the same way:
// only the services world knows whether the student owns an approved service (SRS 3.4).
//
// IN THE STUDENTS' LAPTOP FRAME the page is TWO COLUMNS:
//
//   ┌───────────────────────────┬────────────────────────────────────────────────┐
//   │ who you are               │ your things                                    │
//   │  (disc) name, username    │  the items section   (its numbers, My listings │
//   │  studies, rating, chips   │                       as a table, Post)        │
//   │  DETAILS                  │  the services section                          │
//   │  the dashboard row        │  the requests section                          │
//   │  Sign out                 │                                                │
//   └───────────────────────────┴────────────────────────────────────────────────┘
//
// The left one is as wide as a card reads well at and holds who is signed in, their rating with a button that opens
// "Ratings about you", the details, the dashboard row when it shows, and Sign out (a button as wide as its words,
// which asks in a dialog). The right one has the rest of the room and holds the sections, one under the other, each
// given the column's whole width. A section keeps the phone's own panel margin (16 points each side of its boxes),
// and so does everything this page draws, so every box in a column shares its left and right edges, whichever world
// built it.
//
// The MAJOR row has "Change" (change_major_sheet.dart). A student whose major has left the list keeps it, and the row
// says so until they pick another.
//
// The page's WORDS at laptop width never call the device a phone: the sign-out question says the account stays "on
// this device" there (a laptop, or a tablet held sideways), and keeps "on this phone" in the phone's sheet.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/app_info.dart';
import '../../../core/backend/backend.dart';
import '../../../core/glass/lcm_glass.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/util/words.dart';
import '../../../core/widgets/account_avatar.dart';
import '../../../core/widgets/confirm_sheet.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/dashboard/dashboard_parts.dart';
import '../../../core/widgets/dashboard/dashboard_sheets.dart';
import '../../../core/widgets/email_text.dart';
import '../../../core/widgets/grouped_panel.dart';
import '../../../core/widgets/main_button.dart';
import '../../../core/widgets/pushed_page.dart';
import '../../../core/widgets/rating_line.dart';
import '../../../core/widgets/student_desk.dart';
import '../../auth/data/account.dart';
import '../../auth/data/major_providers.dart';
import '../../auth/data/ratings.dart';
import '../../auth/data/session.dart';
import '../../auth/data/tenants.dart';
import 'change_major_sheet.dart';
import 'demo_person_switch.dart';
import 'ratings_about_me_screen.dart' show myRatingsTitle;

/// The line under a major that is not offered any more.
const String majorLeftTheListWords = 'No longer on the list. Pick another one.';

class AccountScreen extends ConsumerWidget {
  const AccountScreen({
    required this.itemsSection,
    this.servicesSection,
    this.requestsSection,
    this.ownerChip,
    this.dashboardSection,
    super.key,
  });

  /// The student's items for sale: their numbers, "Post a listing" and MY LISTINGS. Built by the listings world
  /// (features/listings/presentation/my_items_section.dart) and handed in by the router.
  final Widget itemsSection;

  /// The student's services: "Create Service" and MY SERVICES with each one's status, Edit and Delete. Built by the
  /// businesses world (features/businesses/presentation/my_services_section.dart) and handed in by the router.
  final Widget? servicesSection;

  /// The student's Looking For requests: "Post what you're looking for", then each request with its status and
  /// "Settle Bounty", Edit and Take down (SRS 3.7, Settle A Bounty; SRS 4.1.4). Built by the Bounty Board
  /// (features/bounties/presentation/my_bounties_section.dart) and handed in by the router.
  final Widget? requestsSection;

  /// The "Business Owner" chip, which shows itself only once one of the student's services is approved. Built by
  /// the businesses world and handed in by the router.
  final Widget? ownerChip;

  /// The row that opens the staff or developer dashboard (server build). It shows itself only when the server says
  /// this person may open one, and brings its own gap above, so for a student nothing is here at all. Built by the
  /// dashboards' feature (features/admin/presentation/dashboard_entry.dart) and handed in by the router.
  final Widget? dashboardSection;

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    Widget sheet(BuildContext sheetContext) => _SignOutSheet(
          onSignOut: () => Navigator.of(sheetContext).pop(true),
          onStay: () => Navigator.of(sheetContext).pop(false),
        );
    // In the students' laptop frame the question is a dialog in the middle of the window.
    final bool? out = StudentDesk.at(context)
        ? await showDeskDialog<bool>(context, builder: sheet)
        : await showLcmGlassSheet<bool>(
            context: context,
            // As tall as what it holds (it is laid out as the app's confirm sheet is), so it ends right under "Stay
            // signed in" on every phone. (It was 34 % of the screen: about 88 empty points under it on a tall one.)
            panelHeight: ConfirmSheet.fittedHeight(
              context,
              title: _SignOutSheet.title,
              message: _SignOutSheet._staysWords(laptop: isDesktopWidth(context)),
            ),
            builder: sheet,
          );
    if (out != true) return;
    // The router watches the session: with nobody signed in it shows the login screen, over everything.
    ref.read(sessionProvider.notifier).signOut();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Account? account = ref.watch(currentAccountProvider);
    // Signing out takes this page away; for the one frame before it goes there is nobody to show.
    if (account == null) return const PushedPage(title: 'Account', slivers: <Widget>[]);
    final Tenant? college = tenantById(account.tenantId);
    final RatingSummary? rating = ref.watch(ratingSummaryProvider(account.id));
    final int? classYear = account.classYear;
    final String studies = classYear == null ? account.major : '${account.major} · Class of $classYear';
    // Everyone who has a major can change it. Staff have none, and nor does an account whose major is empty.
    final VoidCallback? changeMajor = account.major.isEmpty || account.role.usesDashboardOnly
        ? null
        : () => unawaited(changeMyMajor(context, ref));
    final String? majorNote =
        changeMajor == null || ref.watch(majorCatalogProvider).offers(account.major) ? null : majorLeftTheListWords;

    // The laptop's two columns. See the top of this file.
    if (StudentDesk.of(context)) {
      final Widget who = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          DeskGroup(
            children: <Widget>[
              _DeskProfile(account: account, studies: studies, rating: rating, college: college, ownerChip: ownerChip),
            ],
          ),
          if (appIsDemo) ...const <Widget>[SizedBox(height: AppSpace.groupGap), DemoPersonSwitch()],
          const SizedBox(height: AppSpace.groupGap),
          DeskGroup(
            label: 'Details',
            dividerInset: AppSpace.s16 + AppMetrics.discIcon + AppSpace.s12,
            children: <Widget>[
              _DeskFact(icon: AppIcons.username, label: 'Username', value: account.username),
              _DeskFact(
                key: const Key('account-college'),
                icon: AppIcons.college,
                label: 'College',
                value: college?.name ?? account.tenantId,
              ),
              _DeskFact(
                key: const Key('account-email'),
                icon: AppIcons.email,
                label: 'School email',
                value: account.email,
                email: true,
              ),
              _DeskFact(
                key: const Key('account-major-row'),
                icon: AppIcons.major,
                label: 'Major',
                value: account.major,
                note: majorNote,
                onChange: changeMajor,
              ),
              if (classYear != null) _DeskFact(icon: AppIcons.classYear, label: 'Class year', value: '$classYear'),
            ],
          ),
          // It brings its own gap above, and shows nothing at all for a student.
          ?dashboardSection,
          const SizedBox(height: AppSpace.s20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.chromeInset),
            child: Align(
              alignment: Alignment.centerLeft,
              child: DeskButton(
                key: const Key('account-sign-out'),
                label: 'Sign out',
                icon: AppIcons.signOut,
                colour: AppColors.danger,
                height: DeskButton.dialogHeight,
                onTap: () => unawaited(_confirmSignOut(context, ref)),
              ),
            ),
          ),
        ],
      );
      final Widget things = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          itemsSection,
          if (servicesSection != null) ...<Widget>[const SizedBox(height: AppSpace.groupGap), servicesSection!],
          if (requestsSection != null) ...<Widget>[const SizedBox(height: AppSpace.groupGap), requestsSection!],
        ],
      );
      return PushedPage(
        title: 'Account',
        slivers: <Widget>[
          SliverToBoxAdapter(
            child: Padding(
              // The boxes set themselves in by 16; 4 more makes the page's 20.
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter - AppSpace.chromeInset),
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints room) => Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    // No gap of its own between the two: each column's boxes are set in by 16, which makes 32.
                    SizedBox(
                      key: const Key('account-who'),
                      width: room.maxWidth >= _whoWideFrom ? _whoWide : _whoNarrow,
                      child: who,
                    ),
                    Expanded(child: KeyedSubtree(key: const Key('account-things'), child: things)),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }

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
                    key: const Key('account-avatar'),
                    initials: initialsFromName(account.displayName),
                    photo: account.photo,
                    size: AppCards.profileDisc,
                    hero: true,
                  ),
                ),
                const SizedBox(height: AppSpace.s16),
                Semantics(
                  header: true,
                  child: Text(
                    account.displayName,
                    key: const Key('account-name'),
                    textAlign: TextAlign.center,
                    style: AppType.title1,
                  ),
                ),
                // A student with a real name also shows their username; one without already shows it above.
                if (account.name != null) ...<Widget>[
                  const SizedBox(height: AppSpace.s2),
                  Text(
                    '@${account.username}',
                    key: const Key('account-username'),
                    textAlign: TextAlign.center,
                    style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
                  ),
                ],
                const SizedBox(height: AppSpace.s4),
                Text(
                  studies,
                  key: const Key('account-major'),
                  textAlign: TextAlign.center,
                  style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
                ),
                const SizedBox(height: AppSpace.s4),
                // Their rating, from the Looking For posts other students settled with them (SRS 3.7). It opens the
                // list of the ratings about them, each with Report (rules approved 2026-12-14).
                Center(
                  key: const Key('account-rating'),
                  child: Semantics(
                    button: true,
                    label: '${rating?.spoken ?? 'No ratings yet'}. Open the ratings about you.',
                    excludeSemantics: true,
                    child: GestureDetector(
                      key: const Key('account-rating-open'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => unawaited(context.push<void>(RoutePaths.myRatings)),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Flexible(
                              child: rating == null
                                  ? Text(
                                      'No ratings yet',
                                      style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
                                    )
                                  : RatingLine(words: rating.words, spoken: rating.spoken, style: AppType.subhead),
                            ),
                            const SizedBox(width: AppSpace.s4),
                            const Icon(AppIcons.chevron, size: AppSpace.s16, color: AppColors.inkTertiary),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (college != null || ownerChip != null) ...<Widget>[
                  const SizedBox(height: AppSpace.s12),
                  // A Wrap: at large text sizes the second chip moves under the first instead of being squeezed.
                  // No gap of its own: the owner chip brings its gap with it, so when it shows nothing the
                  // verified chip stays exactly in the middle.
                  Wrap(
                    alignment: WrapAlignment.center,
                    runSpacing: AppSpace.s8,
                    children: <Widget>[
                      if (college != null) _VerifiedChip(college: college),
                      ?ownerChip,
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        if (appIsDemo) ...const <Widget>[
          SliverPadding(padding: EdgeInsets.only(top: AppSpace.s24)),
          SliverToBoxAdapter(child: DemoPersonSwitch()),
        ],
        const SliverPadding(padding: EdgeInsets.only(top: AppSpace.s24)),
        SliverToBoxAdapter(child: itemsSection),
        if (servicesSection != null) ...<Widget>[
          const SliverPadding(padding: EdgeInsets.only(top: AppSpace.groupGap)),
          SliverToBoxAdapter(child: servicesSection),
        ],
        if (requestsSection != null) ...<Widget>[
          const SliverPadding(padding: EdgeInsets.only(top: AppSpace.groupGap)),
          SliverToBoxAdapter(child: requestsSection),
        ],
        if (dashboardSection != null) SliverToBoxAdapter(child: dashboardSection),
        const SliverPadding(padding: EdgeInsets.only(top: AppSpace.groupGap)),
        SliverToBoxAdapter(
          child: GroupedPanel(
            label: 'Details',
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
            dividers: true,
            children: <Widget>[
              FactRow(icon: AppIcons.username, label: 'Username', value: account.username),
              FactRow(
                key: const Key('account-college'),
                icon: AppIcons.college,
                label: 'College',
                value: college?.name ?? account.tenantId,
              ),
              FactRow(
                key: const Key('account-email'),
                icon: AppIcons.email,
                label: 'School email',
                value: account.email,
                email: true,
              ),
              _MajorRow(major: account.major, note: majorNote, onChange: changeMajor),
              if (classYear != null) FactRow(icon: AppIcons.classYear, label: 'Class year', value: '$classYear'),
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

  /// The laptop's left column (with the 16 points each side its boxes are set in by): narrower in the narrowest
  /// rooms, so My listings keeps the room for its table.
  static const double _whoNarrow = 336;
  static const double _whoWide = 368;
  static const double _whoWideFrom = 1040;
}

/// Who is signed in, on the laptop's left column: their disc beside their name and username, what they study, their
/// rating with a button that opens "Ratings about you", and their chips.
class _DeskProfile extends StatelessWidget {
  const _DeskProfile({
    required this.account,
    required this.studies,
    required this.rating,
    required this.college,
    required this.ownerChip,
  });

  final Account account;
  final String studies;
  final RatingSummary? rating;
  final Tenant? college;
  final Widget? ownerChip;

  /// The disc: smaller than the phone's, which stands alone in the middle of the screen.
  static const double disc = 64;

  @override
  Widget build(BuildContext context) {
    final RatingSummary? rating = this.rating;
    final Tenant? college = this.college;
    return Padding(
      padding: const EdgeInsets.all(AppSpace.s20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              AccountAvatar(
                key: const Key('account-avatar'),
                initials: initialsFromName(account.displayName),
                photo: account.photo,
                size: disc,
              ),
              const SizedBox(width: AppSpace.s16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Semantics(
                      header: true,
                      child: Text(account.displayName, key: const Key('account-name'), style: AppType.title3),
                    ),
                    // A student with a real name also shows their username; one without already shows it above.
                    if (account.name != null) ...<Widget>[
                      const SizedBox(height: AppSpace.s2),
                      Text(
                        '@${account.username}',
                        key: const Key('account-username'),
                        style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s16),
          Text(
            studies,
            key: const Key('account-major'),
            style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
          ),
          const SizedBox(height: AppSpace.s12),
          // Their rating (SRS 3.7), and beside it (under it, where the column is narrow) the way to the list of the
          // ratings about them: a button that says where it goes.
          Wrap(
            key: const Key('account-rating'),
            spacing: AppSpace.s12,
            runSpacing: AppSpace.s8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              if (rating == null)
                Text('No ratings yet', style: AppType.subhead.copyWith(color: AppColors.inkSecondary))
              else
                RatingLine(words: rating.words, spoken: rating.spoken, style: AppType.subhead),
              DeskButton(
                key: const Key('account-rating-open'),
                label: myRatingsTitle,
                semantics: '${rating?.spoken ?? 'No ratings yet'}. Open the ratings about you.',
                height: AppDesk.rowControl,
                onTap: () => unawaited(context.push<void>(RoutePaths.myRatings)),
              ),
            ],
          ),
          if (college != null || ownerChip != null) ...<Widget>[
            const SizedBox(height: AppSpace.s16),
            // No gap of its own: the owner chip brings its gap with it, and drops it on a line of its own (it is
            // the businesses world's chip, which knows where it stands), so the two chips start on the same edge
            // whether they share a line or not. The lines start at the column's left edge: the chip counts on that.
            Wrap(
              runSpacing: AppSpace.s8,
              children: <Widget>[
                if (college != null) _VerifiedChip(college: college),
                ?ownerChip,
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// The Major row on a phone: the fact as every other row has it, then "Change" (under it at large text sizes, where
/// the row has no room beside its value), and the line that says the major left the list.
class _MajorRow extends StatelessWidget {
  const _MajorRow({required this.major, required this.note, required this.onChange})
      : super(key: const Key('account-major-row'));

  final String major;
  final String? note;

  /// Null leaves "Change" out.
  final VoidCallback? onChange;

  @override
  Widget build(BuildContext context) {
    final Widget fact = FactRow(icon: AppIcons.major, label: 'Major', value: major);
    final VoidCallback? onChange = this.onChange;
    if (onChange == null) return fact;
    final bool stacked = MediaQuery.textScalerOf(context).scale(1) > AppType.stackRowsAbove;
    final Widget change = DashAction(
      key: const Key('account-major-change'),
      label: 'Change',
      semantics: 'Change your major',
      onTap: onChange,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (stacked)
          fact
        else
          Row(
            // From the top, so "Change" is on the line of the value's first line.
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[Expanded(child: fact), const SizedBox(width: AppSpace.s16), change],
          ),
        if (note != null)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.s12),
            child: Text(note!, key: const Key('account-major-gone'), style: AppType.footnoteStrong),
          ),
        if (stacked) change,
      ],
    );
  }
}

/// One fact on the laptop's left column: its small label over its value, so a long value (a school email) has the
/// column's whole width and is never broken down one side of the row. With [email] the value is an email address,
/// broken after its "@" when even that is too narrow ([EmailText]). [note] is a line under the value, and [onChange]
/// puts a "Change" button at the row's end (the major has both).
class _DeskFact extends StatelessWidget {
  const _DeskFact({
    required this.icon,
    required this.label,
    required this.value,
    this.email = false,
    this.note,
    this.onChange,
    super.key,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool email;
  final String? note;
  final VoidCallback? onChange;

  @override
  Widget build(BuildContext context) {
    final VoidCallback? onChange = this.onChange;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s12),
      child: Row(
        children: <Widget>[
          Expanded(
            // MergeSemantics: a screen reader says the label and its value as one line.
            child: MergeSemantics(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpace.s2),
                    child: Icon(icon, size: AppMetrics.discIcon, color: AppColors.inkSecondary),
                  ),
                  const SizedBox(width: AppSpace.s12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(label, style: AppType.footnote),
                        const SizedBox(height: AppSpace.s2),
                        if (email)
                          EmailText(value, style: AppType.subheadStrong)
                        else
                          Text(value, style: AppType.subheadStrong),
                        if (note != null) ...<Widget>[
                          const SizedBox(height: AppSpace.s2),
                          Text(note!, key: const Key('account-major-gone'), style: AppType.footnoteStrong),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (onChange != null) ...<Widget>[
            const SizedBox(width: AppSpace.s12),
            DeskButton(
              key: const Key('account-major-change'),
              label: 'Change',
              semantics: 'Change your major',
              height: AppDesk.rowControl,
              onTap: onChange,
            ),
          ],
        ],
      ),
    );
  }
}

/// "Verified Lander student": a pale blue chip with the tick-in-a-badge icon, naming the student's college. Its
/// words carry the meaning; the colour only helps (spec 7). "Verified" means the school email passed the shape
/// check in the wizard; real verification arrives with AWS Cognito.
class _VerifiedChip extends StatelessWidget {
  const _VerifiedChip({required this.college});

  final Tenant college;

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
              'Verified ${college.shortName} student',
              style: AppType.footnoteStrong.copyWith(color: AppColors.brandBlue),
            ),
          ),
        ],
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

  /// The question.
  static const String title = 'Sign out of LCM?';

  /// What the student keeps. The phone's sheet says "on this phone"; a laptop's dialog says "on this device", and
  /// keeps the sentence's last two words together, so no word ends up alone on the last line.
  static String _staysWords({required bool laptop}) {
    if (usesServer) {
      const String kept = 'To come back, sign in again. Your listings, services, bookmarks and chats are kept on LCM.';
      return laptop ? keepLastTwo(kept) : kept;
    }
    return laptop
        ? 'To come back, sign in again. Your account and your bookmarks stay on this\u00A0device.'
        : 'To come back, sign in again. Your account and your bookmarks stay on this phone.';
  }

  @override
  Widget build(BuildContext context) {
    // In a laptop's dialog: the same words from the left, and the two buttons side by side at its foot.
    if (DashDesktop.of(context)) {
      return DashSheetBody(
        children: <Widget>[
          Semantics(header: true, child: const Text(title, style: AppType.title3)),
          const SizedBox(height: AppSpace.s8),
          Text(
            _staysWords(laptop: true),
            key: const Key('sign-out-words'),
            style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
          ),
          const SizedBox(height: AppSpace.s16),
          DashSheetButtons(
            mainKey: const Key('sign-out-confirm'),
            label: 'Sign out',
            danger: true,
            onPressed: onSignOut,
            cancelKey: const Key('sign-out-cancel'),
            cancelLabel: 'Stay signed in',
            onCancel: onStay,
          ),
        ],
      );
    }
    // Laid out as the app's confirm sheet is (core/widgets/confirm_sheet.dart), whose measure sets this sheet's height:
    // change one and change the other. Scrolls, so at the largest text sizes the buttons are still reachable.
    return SingleChildScrollView(
      // The top 20 points of a sheet hold its drag handle.
      padding: const EdgeInsets.fromLTRB(AppSpace.s24, AppSpace.s20 + AppSpace.s16, AppSpace.s24, AppSpace.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Semantics(header: true, child: const Text(title, style: AppType.title3)),
          const SizedBox(height: AppSpace.s8),
          Text(
            // The sheet in a laptop-width window (a page outside the students' frame) is not on a phone either.
            _staysWords(laptop: isDesktopWidth(context)),
            key: const Key('sign-out-words'),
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
