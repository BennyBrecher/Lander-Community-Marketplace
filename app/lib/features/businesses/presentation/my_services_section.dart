// The Account page's services section (SRS 4.1.4, owner management; SRS 3.4): "Create Service", then MY SERVICES,
// each with its status word (Waiting for review, Available, Not approved) and its Edit and Unlist controls. Once the
// student has a service, its first row opens their business dashboard (business_dashboard_screen.dart), and says how
// many services are listed here (and, apart, how many more are unlisted and only on the dashboard). And the
// "Business Owner" chip, which the Account page shows under the student's name once one of their services is
// approved (SRS 3.4: "this user is now recognized as a Business Owner").
//
// Both live in the businesses world and are handed to the Account page by the router, so the Account page itself
// imports neither listings nor businesses (it is a "frame"; docs/srs-conformance-plan.md, section 2.3).
//
// IN THE STUDENTS' LAPTOP FRAME (core/router/student_frame.dart; the Account page's right-hand column) MY SERVICES
// is a TABLE ([_MyServicesTable]), drawn as the Account page's other boxes are (DeskGroup): "Create Service" as a
// button at the end of the section's own heading line; the way to the business dashboard as the box's first row;
// then one row a service: the service (its emblem and its name open its page), its state as a word, its own rating
// (a column of its own where the table is wide enough; the row's second line where it is not), what the state means
// under the name, and Edit and Unlist at the row's end. The same rows, words, keys and actions as the phone's list;
// Unlist asks in a dialog there. Only in a room too narrow for any table (and on a phone) is it the list.
import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/util/words.dart';
import '../../../core/widgets/badge.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/desk_group_table.dart';
import '../../../core/widgets/grouped_panel.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/rating_line.dart';
import '../../../core/widgets/student_desk.dart';
import '../../../core/widgets/whole_word_text.dart';
import '../../auth/data/ratings.dart';
import '../data/business.dart';
import '../data/businesses_providers.dart';
import '../data/my_business.dart';
import '../data/my_business_providers.dart';
import '../data/my_business_words.dart';
import '../data/service_ratings_providers.dart';
import 'business_card.dart';
import 'business_flyer.dart';
import 'service_form_screen.dart';

/// The status word's colours: green for a service that is up, yellow while it waits, grey when turned down.
BadgeTone serviceStatusTone(BusinessStatus status) => switch (status) {
      BusinessStatus.available => BadgeTone.active,
      BusinessStatus.waiting => BadgeTone.pending,
      BusinessStatus.notApproved || BusinessStatus.unlisted => BadgeTone.sold,
    };

/// [name] as the My services table writes it: a last word of one or two letters stays with the word before it, so a
/// long name that wraps never leaves a letter alone on its second line ("...Before Shabbos" / "S").
String serviceNameForTable(String name) {
  final int at = name.lastIndexOf(' ');
  return at > 0 && name.length - at - 1 <= 2 ? name.replaceRange(at, at + 1, '\u00A0') : name;
}

class MyServicesSection extends ConsumerWidget {
  const MyServicesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Each opening of Account asks the server again, so a service staff approved meanwhile reads as up.
    ref.watch(myBusinessOpeningProvider);
    final List<Business> mine = ref.watch(myServicesProvider);
    // The way to the business dashboard, once the student has a service to see on it. An unlisted one still inside
    // its days counts: this list hides it, the dashboard shows its countdown.
    final MyBusiness? business = ref.watch(myBusinessProvider)?.businessOrNull;
    final String? dashboardSummary =
        business != null && business.services.isNotEmpty ? dashboardSummaryWords(business, listed: mine.length) : null;
    // This list hides an unlisted service, so with nothing else to show it must not say there is none.
    final String quiet = (business?.services.any((MyService s) => s.status == BusinessStatus.unlisted) ?? false)
        ? keepLastTwo(noListedServicesWords)
        : noServicesWords;
    void openDashboard() {
      playHaptic(ref, Haptic.selection);
      context.push(RoutePaths.business);
    }

    void create() {
      playHaptic(ref, Haptic.selection);
      context.push(RoutePaths.newService);
    }

    void edit(Business b) {
      playHaptic(ref, Haptic.selection);
      context.push(RoutePaths.editService(b.id));
    }

    void delete(Business b) => unawaited(showDelistSheet(context, ref, b));

    final Widget list = GroupedPanel(
      key: const Key('account-services'),
      label: sectionLabel,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
      dividers: true,
      note: sectionNote,
      children: <Widget>[
        if (dashboardSummary != null) _BusinessDashboardRow(summary: dashboardSummary, onTap: openDashboard),
        _CreateServiceRow(onTap: create),
        if (mine.isEmpty)
          _QuietRow(key: const Key('account-no-services'), text: quiet)
        else
          for (final Business b in mine)
            _MyServiceRow(
              business: b,
              onOpen: () => showBusinessFlyer(context, b),
              onEdit: () => edit(b),
              onDelete: () => delete(b),
            ),
      ],
    );
    // A phone, and any page outside the students' laptop frame: the list, as ever.
    if (!StudentDesk.of(context)) return list;
    // The laptop: a table when the page gives the section the room for one, the list when it does not.
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints room) => room.maxWidth < tableFrom
          ? list
          : _MyServicesTable(
              services: mine,
              quiet: quiet,
              dashboardSummary: dashboardSummary,
              onDashboard: openDashboard,
              onCreate: create,
              onOpen: (Business b) => showBusinessFlyer(context, b),
              onEdit: edit,
              onDelete: delete,
            ),
    );
  }

  /// The line under "Business dashboard": how many services are [listed] in this section, how many more the
  /// dashboard holds that are not (unlisted ones, counting down their days), and the chats waiting for an answer.
  /// "3 services, and 1 unlisted. No chats waiting for your reply." The first number is always the number of rows
  /// listed under it: it used to count the unlisted ones too, so "4 services" stood over a list of three.
  static String dashboardSummaryWords(MyBusiness business, {required int listed}) {
    final int unlisted =
        business.services.where((MyService s) => s.status == BusinessStatus.unlisted).length;
    final String services = unlisted == 0
        ? '${plural(listed, 'service')}.'
        : listed == 0
            ? '$unlisted unlisted.'
            : '${plural(listed, 'service')}, and $unlisted unlisted.';
    final int waiting = business.awaitingReply;
    return waiting == 0
        ? '$services No chats waiting for your reply.'
        : '$services ${plural(waiting, 'chat')} waiting for your reply.';
  }

  /// The section's name, the sentence under it and what it says while the student has no service.
  static const String sectionLabel = 'My services';
  static const String sectionNote =
      'A new service waits for college staff to approve it, then goes on the Service Hub.';
  static const String noServicesWords = 'No services yet. Yours will show here.';

  /// The same row once every service the student has is unlisted: they are on the dashboard, not in this list.
  static const String noListedServicesWords =
      'No listed services right now. The Business dashboard shows what is unlisted.';

  /// The narrowest room the table is drawn in: under it its columns would squeeze each other's words. (The Account
  /// page's column is about 600 wide in the narrowest laptop window.)
  static const double tableFrom = 520;
}

/// MY SERVICES as a table, in the students' laptop frame. See the top of this file.
class _MyServicesTable extends StatelessWidget {
  const _MyServicesTable({
    required this.services,
    required this.quiet,
    required this.dashboardSummary,
    required this.onDashboard,
    required this.onCreate,
    required this.onOpen,
    required this.onEdit,
    required this.onDelete,
  });

  final List<Business> services;

  /// What stands in the rows' place while there is none.
  final String quiet;

  /// "3 services. 2 chats waiting for your reply.", or null while the student has no business dashboard to open.
  final String? dashboardSummary;
  final VoidCallback onDashboard;
  final VoidCallback onCreate;
  final ValueChanged<Business> onOpen;
  final ValueChanged<Business> onEdit;
  final ValueChanged<Business> onDelete;

  /// As wide as "Waiting for review" needs as a status word; as "4.6 from 12 students" and its star need; and as
  /// Edit, the upright line and Delete need.
  static const double _stateWidth = 132;
  static const double _ratingWidth = 148;
  static const double _actionsWidth = 132;

  /// From this width of the section up the table has room for a Rating column of its own. Narrower (the Account
  /// page's column in a window under about 1360 wide), a service's rating is the second line of its row instead.
  static const double ratingColumnFrom = 700;

  @override
  Widget build(BuildContext context) {
    final String? summary = dashboardSummary;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints room) {
        final bool rated = room.maxWidth >= ratingColumnFrom;
        final List<DeskGroupColumn> columns = <DeskGroupColumn>[
          const DeskGroupColumn('Service'),
          const DeskGroupColumn('State', width: _stateWidth),
          if (rated) const DeskGroupColumn('Rating', width: _ratingWidth),
        ];
        // The Account page's own group: its name above its box in small capitals, with what the section is for at
        // the line's end; the box set in as far as every box of the page is; the quiet sentence under it.
        return DeskGroup(
          key: const Key('account-services'),
          label: MyServicesSection.sectionLabel,
          trailing: DeskButton(
            key: const Key('account-create-service'),
            label: 'Create Service',
            icon: AppIcons.createService,
            onTap: onCreate,
          ),
          note: MyServicesSection.sectionNote,
          dividerInset: 0,
          children: <Widget>[
            // The way to the business dashboard, as the phone's first row: the whole row opens it.
            if (summary != null)
              DeskGroupRow(
                key: const Key('account-business-dashboard'),
                onTap: onDashboard,
                semantics: '$myBusinessTitle. $summary',
                minHeight: AppDesk.tableRow,
                child: Row(
                  children: <Widget>[
                    const Icon(AppIcons.businessOwner, size: AppMetrics.discIcon, color: AppColors.brandBlueBright),
                    const SizedBox(width: AppSpace.s12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            myBusinessTitle,
                            style: AppType.subheadStrong.copyWith(color: AppColors.brandBlueBright),
                          ),
                          Text(
                            summary,
                            key: const Key('account-business-dashboard-summary'),
                            style: AppType.footnote,
                          ),
                        ],
                      ),
                    ),
                    const Icon(AppIcons.chevron, size: AppSpace.s20, color: AppColors.inkTertiary),
                  ],
                ),
              ),
            if (services.isEmpty)
              DeskGroupRow(
                minHeight: AppDesk.tableRow,
                child: Text(
                  quiet,
                  key: const Key('account-no-services'),
                  style: AppType.footnote,
                ),
              )
            else ...<Widget>[
              DeskGroupTableHead(
                key: const Key('account-services-head'),
                columns: columns,
                actionsWidth: _actionsWidth,
              ),
              for (final Business b in services)
                DeskGroupTableRow(
                  key: Key('account-service-${b.id}'),
                  columns: columns,
                  actionsWidth: _actionsWidth,
                  cells: <Widget>[
                    DeskGroupNameCell(
                      key: Key('account-service-open-${b.id}'),
                      picture: CategoryEmblem(category: b.category, size: DeskGroupNameCell.pictureSize, iconSize: 18),
                      name: serviceNameForTable(b.name),
                      spoken: '${b.name}, ${b.status.label}. ${_MyServiceRow.explain(b)}',
                      onOpen: () => onOpen(b),
                    ),
                    LcmBadge(
                      key: Key('account-service-status-${b.id}'),
                      label: b.status.label,
                      tone: serviceStatusTone(b.status),
                    ),
                    if (rated) _RatingCell(serviceId: b.id),
                  ],
                  // Under the name, across the columns: the service's own rating where it has no column, then what
                  // its status means.
                  underInset: DeskGroupNameCell.inset,
                  under: <Widget>[
                    if (!rated) _RatingCell(serviceId: b.id),
                    Text(_MyServiceRow.explain(b), style: AppType.footnote),
                  ],
                  actions: DeskRowActions(
                    soft: <Widget>[
                      DeskButton(
                        key: Key('account-service-edit-${b.id}'),
                        label: 'Edit',
                        semantics: 'Edit ${b.name}',
                        height: AppDesk.rowControl,
                        onTap: () => onEdit(b),
                      ),
                    ],
                    danger: DeskButton(
                      key: Key('account-service-delete-${b.id}'),
                      label: 'Unlist',
                      semantics: 'Unlist ${b.name}',
                      colour: AppColors.danger,
                      height: AppDesk.rowControl,
                      onTap: () => onDelete(b),
                    ),
                  ),
                ),
            ],
          ],
        );
      },
    );
  }
}

/// The Rating cell: the service's OWN rating, in words, or that nobody has rated it yet.
class _RatingCell extends ConsumerWidget {
  const _RatingCell({required this.serviceId});

  final String serviceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final RatingSummary? rating = ref.watch(serviceRatingSummaryProvider(serviceId));
    return KeyedSubtree(
      key: Key('account-service-rating-$serviceId'),
      child: rating == null
          ? const Text('No ratings yet', style: AppType.footnote)
          : RatingLine(words: rating.words, spoken: rating.spoken, style: DeskClip.plain),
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

/// One of the student's services: its emblem, name, status word and what the status means, then Edit and Unlist.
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
        BusinessStatus.unlisted => 'Unlisted.',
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
        // Edit and Unlist at the row's right-hand end, under the words, so the name keeps the whole width.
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
              label: 'Unlist',
              semantics: 'Unlist ${b.name}',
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

/// A small text button with an icon and a 44 tap area: Edit (link blue) or Unlist (red).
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
///
/// The 8-point gap before it travels with it, so the Account page centres the verified chip alone when this one is
/// not shown. In the students' laptop frame the two chips stand at the start of their line and this one often goes
/// onto a line of its own under the other; there the gap is dropped, so the two start level ([_GapUnlessFirst]).
class BusinessOwnerChip extends ConsumerWidget {
  const BusinessOwnerChip({super.key});

  /// The room between the verified chip and this one, when they share a line.
  static const double gap = AppSpace.s8;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(isBusinessOwnerProvider)) return const SizedBox.shrink();
    if (StudentDesk.of(context)) return _GapUnlessFirst(gap: gap, child: _chip());
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: gap),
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

/// Keeps [gap] of room before [child] while something stands before it on its line, and none when it is the first
/// thing on a line (a line that starts at the left, as the laptop's Account page sets its chips). The room is always
/// counted in its width, so whether it fits beside its neighbour does not depend on where it lands; only where the
/// child is drawn does.
class _GapUnlessFirst extends SingleChildRenderObjectWidget {
  const _GapUnlessFirst({required this.gap, required Widget super.child});

  final double gap;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderGapUnlessFirst(gap);

  @override
  void updateRenderObject(BuildContext context, _RenderGapUnlessFirst renderObject) => renderObject.gap = gap;
}

class _RenderGapUnlessFirst extends RenderShiftedBox {
  _RenderGapUnlessFirst(this._gap) : super(null);

  double _gap;
  set gap(double value) {
    if (value == _gap) return;
    _gap = value;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    final RenderBox box = child!;
    box.layout(constraints.deflate(EdgeInsets.only(left: _gap)), parentUsesSize: true);
    size = constraints.constrain(Size(box.size.width + _gap, box.size.height));
    (box.parentData! as BoxParentData).offset = Offset(_gap, 0);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    // Where the line put this box is known only once the line is laid out, which is after this box was: so the
    // child's place is settled here, as it is drawn. At the very start of a line it needs no room before it.
    final ParentData? mine = parentData;
    final bool first = mine is BoxParentData && mine.offset.dx == 0;
    (child!.parentData! as BoxParentData).offset = Offset(first ? 0 : _gap, 0);
    super.paint(context, offset);
  }
}
