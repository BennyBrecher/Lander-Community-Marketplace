// The flyer: a business's own page, opened by tapping its card (or a bookmark, or a search result). The board
// blurs and dims behind it, and a sheet of white paper held by two strips of flame tape hangs over it (design spec
// 4.9, changed by the SRS on 2026-10-25).
//
// What is on it: the category, the name, what they do, the price, the hours, where on campus, who runs it, a Message
// button, the SRS bookmark in the paper's top right corner (SRS 3.3: "the bookmark icon in the top right corner of
// every listing/service"; it replaced the "Pin to my board" button in slice 3), and a tear-off strip along the
// bottom (decoration that also opens the message sheet). Since slice 5, the owner's rating under RUN BY (SRS 3.7:
// ratings come from settled Looking For posts). Never "Book now", or anything that leads to an item for sale.
//
// It is opened by its address, /service/<id> (core/router/app_router.dart builds [ServiceFlyerPage]), and reads the
// service by id, so an edit shows here at once. What it offers depends on the service and on who is looking
// (SRS 4.1.2, unavailable saved content; 4.1.3):
//   - a delisted service (opened from a bookmark, inside its 30 days): a grey banner "Service No Longer
//     Available", the bookmark (to remove it), and no way to contact the owner;
//   - the owner's own service, or one waiting for review or turned down: a line saying so, and no Message;
//   - an admin: no bookmark and no Message (admins review; they do not shop).
//
// The paper sits in the middle of the screen, below the header row, so the close button top right never
// touches the tape on the paper's corner.
//
// "Message" (and the tear-off strip) opens the message sheet wired to the Chat Archives (slice 4, SRS 3.5): the words
// go into a conversation with the owner about this service, the owner is told, and "Open chat" opens it. A simulated
// owner answers a few seconds later.
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/glass/lcm_glass.dart';
import '../../../core/router/leave_page.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/account_avatar.dart';
import '../../../core/widgets/bookmark_disc.dart';
import '../../../core/widgets/corkboard/cork_painters.dart';
import '../../../core/widgets/corkboard/cork_pieces.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/main_button.dart';
import '../../../core/widgets/rating_line.dart';
import '../../auth/data/account.dart';
import '../../auth/data/ratings.dart';
import '../../auth/data/session.dart';
import '../../messages/presentation/message_someone.dart';
import '../data/business.dart';
import '../data/business_category_icons.dart';
import '../data/business_chat.dart';
import '../data/businesses_providers.dart';

/// Opens [business]'s flyer over the whole screen (over the tab bar too), at its address `/service/<id>`.
Future<void> showBusinessFlyer(BuildContext context, Business business) =>
    context.push<void>(RoutePaths.service(business.id));

/// The page the router shows at `/service/<id>`: the flyer of that service. A see-through page, so the blurred page
/// it was opened from shows behind the paper.
class ServiceFlyerPage extends Page<void> {
  const ServiceFlyerPage({required this.businessId, super.key, super.name});

  final String businessId;

  @override
  Route<void> createRoute(BuildContext context) => _FlyerRoute(this);
}

/// The route that shows a flyer. See-through, so the blurred board shows behind the paper.
///
/// It never lets Flutter re-wrap it when something is pushed on top (`canTransitionTo` is false): the message
/// sheet opens over it, and the glass close button on the flyer must not be rebuilt in one go (the glass
/// package fails when that happens; see StillPage in core/router/app_router.dart).
class _FlyerRoute extends PageRoute<void> {
  _FlyerRoute(ServiceFlyerPage page) : super(settings: page);

  // Flutter swaps in a new page whenever the router rebuilds, so the id is always read fresh.
  ServiceFlyerPage get _page => settings as ServiceFlyerPage;

  @override
  bool get opaque => false;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  bool canTransitionTo(TransitionRoute<dynamic> nextRoute) => false;

  @override
  Duration get transitionDuration => AppMotion.travel;

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) =>
      BusinessFlyer(businessId: _page.businessId);

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final bool still = MediaQuery.disableAnimationsOf(context);
    final CurvedAnimation eased = CurvedAnimation(parent: animation, curve: AppMotion.travelCurve);
    if (still) return FadeTransition(opacity: eased, child: child);
    // The dim and blur fade in; the paper grows the last few percent into place as it fades in.
    return FadeTransition(
      opacity: eased,
      child: ScaleTransition(scale: Tween<double>(begin: 0.94, end: 1).animate(eased), child: child),
    );
  }
}

/// Who is looking at a flyer, and so what it may offer them.
enum _Viewer {
  /// Another student: the service is theirs to bookmark and to contact.
  student,

  /// The student who runs it.
  owner,

  /// College staff or a developer.
  admin,
}

class BusinessFlyer extends ConsumerWidget {
  const BusinessFlyer({required this.businessId, super.key});

  final String businessId;

  /// The least room between the header row (where the close button sits) and the paper's top edge. The tape
  /// overhangs the paper by about 9 points, so this keeps it clear of the button.
  static const double paperTopGap = AppSpace.s16;

  void _message(BuildContext context, WidgetRef ref, Business business) {
    playHaptic(ref, Haptic.medium);
    showMessageSheetTo(
      context,
      peerId: business.ownerId,
      peerName: business.ownerName,
      subject: serviceChatSubject(business),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final EdgeInsets safe = MediaQuery.paddingOf(context);
    final Business? business = ref.watch(businessByIdProvider(businessId));
    final bool bookmarked = ref.watch(bookmarkedBusinessIdsProvider).contains(businessId);
    final Account? me = ref.watch(currentAccountProvider);
    final _Viewer viewer = me != null && me.role.isAdmin
        ? _Viewer.admin
        : business != null && me != null && business.ownerId == me.id
            ? _Viewer.owner
            : _Viewer.student;

    return Stack(
      children: <Widget>[
        // The board, blurred and dimmed. Tapping it closes the flyer.
        Positioned.fill(
          child: Semantics(
            button: true,
            label: 'Close',
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => leavePage(context, orElse: RoutePaths.services),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: const ColoredBox(color: AppBoard.flyerDim),
              ),
            ),
          ),
        ),
        // The paper, in the middle of the room left under the header row. A tall flyer (large text) fills the
        // room and scrolls inside.
        Positioned(
          left: AppSpace.chromeInset,
          right: AppSpace.chromeInset,
          top: safe.top + AppMetrics.headerHeight + paperTopGap,
          bottom: safe.bottom + AppSpace.chromeInset,
          child: Align(
            alignment: Alignment.center,
            child: business == null
                ? const _GonePaper()
                : _FlyerPaper(
                    business: business,
                    viewer: viewer,
                    bookmarked: bookmarked,
                    now: ref.watch(servicesNowProvider),
                    onBookmark: () => ref.read(bookmarkedBusinessIdsProvider.notifier).toggle(business.id),
                    onMessage: () => _message(context, ref, business),
                  ),
          ),
        ),
        // The close button: clear board glass, top right, in the header's row.
        Positioned(
          top: safe.top + AppSpace.s2,
          right: AppSpace.chromeInset,
          child: LcmGlassIconButton(
            key: const Key('flyer-close'),
            label: 'Close',
            icon: AppIcons.close,
            scheme: GlassScheme.board,
            onPressed: () => leavePage(context, orElse: RoutePaths.services),
          ),
        ),
      ],
    );
  }
}

/// The paper shown when the flyer's service cannot be opened: it was delisted more than 30 days ago (gone without a
/// trace, SRS 3.4), or it belongs to another college.
class _GonePaper extends StatelessWidget {
  const _GonePaper();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      key: const Key('flyer-gone'),
      decoration: const BoxDecoration(
        color: AppBoard.paperWhite,
        borderRadius: BorderRadius.all(Radius.circular(AppSpace.s4)),
        boxShadow: AppShadows.lift,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.s24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Semantics(header: true, child: const Text('This service is not on LCM', style: AppType.title2)),
            const SizedBox(height: AppSpace.s8),
            Text(
              'Its owner delisted it, or it belongs to another college.',
              style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

/// The sheet of paper itself: tape over its top corners, a faint stamp of the category, the bookmark top right, a
/// status line when there is something to say, the words, Message, and the tear-off strip along the bottom. It
/// scrolls inside if it is taller than the screen.
class _FlyerPaper extends StatelessWidget {
  const _FlyerPaper({
    required this.business,
    required this.viewer,
    required this.bookmarked,
    required this.now,
    required this.onBookmark,
    required this.onMessage,
  });

  final Business business;
  final _Viewer viewer;
  final bool bookmarked;
  final DateTime now;
  final VoidCallback onBookmark;
  final VoidCallback onMessage;

  static const Size tapeSize = Size(72, 22);

  @override
  Widget build(BuildContext context) {
    final Business b = business;
    // Only another student may contact the owner, and only while the service is up (SRS 4.1.2: no messaging
    // action on an unavailable entry; SRS 4.1.3: "an action for contacting that owner").
    final bool contactable = viewer == _Viewer.student && b.isAvailable;
    // The bookmark: for students, on a service that is up, or delisted (so the same button can take it off).
    final bool canBookmark =
        viewer != _Viewer.admin && (b.isAvailable || b.status == BusinessStatus.unlisted);
    final _Status? status = _Status.of(b, viewer, now);
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        DecoratedBox(
          key: const Key('flyer-paper'),
          decoration: const BoxDecoration(
            color: AppBoard.paperWhite,
            borderRadius: BorderRadius.all(Radius.circular(AppSpace.s4)),
            boxShadow: AppShadows.lift,
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.all(Radius.circular(AppSpace.s4)),
            child: Stack(
              children: <Widget>[
                // The stamp: the category's icon, big and faint, turned a little, low on the right beside RUN BY.
                // (It sat top right until the SRS bookmark took that corner in slice 3; under the bookmark it ran
                // into the description and the status box, seen in the simulator.)
                Positioned(
                  bottom: (contactable ? _TearOffStrip.height + 52 + AppSpace.s24 : 0) + AppSpace.s24,
                  right: AppSpace.s20,
                  child: ExcludeSemantics(
                    child: Transform.rotate(
                      angle: 8 * math.pi / 180,
                      child: Icon(b.category.icon, size: 64, color: AppBoard.flyerStamp),
                    ),
                  ),
                ),
                SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(AppSpace.s24, AppSpace.s32 + AppSpace.s4, AppSpace.s24, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Padding(
                              // Room on the right for the bookmark in the corner.
                              padding: const EdgeInsets.only(right: AppSpace.s40),
                              child: Text(
                                b.category.label.toUpperCase(),
                                key: const Key('flyer-category'),
                                style: AppType.kicker.copyWith(color: AppColors.brandBlue),
                              ),
                            ),
                            const SizedBox(height: AppSpace.s4 + AppSpace.s2),
                            Semantics(
                              header: true,
                              child: Padding(
                                // Room on the right so the name never runs under the bookmark or the stamp.
                                padding: const EdgeInsets.only(right: AppSpace.s56),
                                child: Text(b.name, key: const Key('flyer-name'), style: AppType.title1),
                              ),
                            ),
                            if (status != null) ...<Widget>[
                              const SizedBox(height: AppSpace.s12),
                              _StatusBanner(status: status),
                            ],
                            const SizedBox(height: AppSpace.s12),
                            Text(
                              b.description,
                              key: const Key('flyer-description'),
                              style: AppType.bodyReading.copyWith(color: AppColors.inkSecondary),
                            ),
                            const SizedBox(height: AppSpace.s16),
                            const DottedRule(),
                            const SizedBox(height: AppSpace.s16),
                            _Fact(label: 'Price', value: b.priceNote, valueKey: const Key('flyer-price')),
                            const SizedBox(height: AppSpace.s12),
                            _Fact(label: 'Hours', value: b.hours, valueKey: const Key('flyer-hours')),
                            const SizedBox(height: AppSpace.s12),
                            _Fact(label: 'Where', value: b.area, valueKey: const Key('flyer-area')),
                            const SizedBox(height: AppSpace.s12),
                            _RunBy(business: b),
                            const SizedBox(height: AppSpace.s24),
                            // The way to get in touch: one clear, full-width button. (The tear-off tabs below
                            // open the same message sheet, but they are tiny and turned on their side.)
                            if (contactable) ...<Widget>[
                              MainButton(
                                key: const Key('flyer-message-button'),
                                label: 'Message ${b.name}',
                                height: 52,
                                onPressed: onMessage,
                              ),
                              const SizedBox(height: AppSpace.s24),
                            ],
                          ],
                        ),
                      ),
                      if (contactable) _TearOffStrip(business: b, onTap: onMessage),
                    ],
                  ),
                ),
                // The bookmark, in the paper's top right corner (SRS 3.3).
                if (canBookmark)
                  Positioned(
                    top: AppSpace.s12,
                    right: AppSpace.s12,
                    child: BookmarkDisc(
                      key: const Key('flyer-bookmark'),
                      bookmarked: bookmarked,
                      title: b.name,
                      onPicture: false,
                      onToggle: onBookmark,
                    ),
                  ),
              ],
            ),
          ),
        ),
        // Two strips of flame tape over the top corners, outside the paper's clip so they overhang its edge.
        Positioned(
          left: AppSpace.s12,
          top: -tapeSize.height / 2 + AppSpace.s2,
          child: _tape(-8),
        ),
        Positioned(
          right: AppSpace.s12,
          top: -tapeSize.height / 2 + AppSpace.s2,
          child: _tape(6),
        ),
      ],
    );
  }

  Widget _tape(double degrees) => IgnorePointer(
        child: ExcludeSemantics(
          child: Transform.rotate(
            angle: degrees * math.pi / 180,
            child: CustomPaint(size: tapeSize, painter: const TapePainter(kind: TapeKind.flame)),
          ),
        ),
      );
}

/// The line under the name that says where the service stands, when that matters to the person looking.
class _Status {
  const _Status({required this.icon, required this.title, required this.detail, required this.text, required this.fill});

  final IconData icon;
  final String title;
  final String detail;
  final Color text;
  final Color fill;

  /// What to say about [b] to [viewer] at [now], or null when a student looks at a service that is up (nothing to
  /// say: the flyer itself is the point).
  static _Status? of(Business b, _Viewer viewer, DateTime now) {
    switch (b.status) {
      case BusinessStatus.unlisted:
        final int days = b.daysLeftInBookmarks(now);
        return _Status(
          icon: AppIcons.unavailable,
          title: 'Service No Longer Available',
          detail: 'Its owner delisted it, so it cannot be contacted. It stays in bookmarks for '
              '${days == 1 ? '1 more day' : '$days more days'}, then it is gone for good.',
          text: AppColors.ink,
          fill: AppColors.statusSoldFill,
        );
      case BusinessStatus.waiting:
        return const _Status(
          icon: AppIcons.reviewQueue,
          title: 'Waiting for review',
          detail: 'College staff check every new service before it goes on the Service Hub.',
          text: AppColors.statusPendingText,
          fill: AppColors.statusPendingFill,
        );
      case BusinessStatus.notApproved:
        return _Status(
          icon: AppIcons.reject,
          title: 'Not approved',
          detail: b.reviewNote ?? 'An admin turned it down.',
          text: AppColors.statusSoldText,
          fill: AppColors.statusSoldFill,
        );
      case BusinessStatus.available:
        if (viewer == _Viewer.student) return null;
        return _Status(
          icon: AppIcons.done,
          title: viewer == _Viewer.owner ? 'Your service is on the Service Hub' : 'Available',
          detail: viewer == _Viewer.owner
              ? 'Edit or delist it from your Account page.'
              : 'Students of its college see it on the Service Hub and in search.',
          text: AppColors.statusActiveText,
          fill: AppColors.statusActiveFill,
        );
    }
  }
}

/// [status] as a soft box: its icon, its words in bold, and one sentence.
class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.status});

  final _Status status;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('flyer-status'),
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpace.s12),
      decoration: ShapeDecoration(
        color: status.fill,
        shape: const RoundedSuperellipseBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.panel))),
      ),
      child: MergeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(status.icon, size: AppMetrics.discIcon, color: status.text),
            const SizedBox(width: AppSpace.s8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(status.title, style: AppType.headline.copyWith(color: status.text)),
                  const SizedBox(height: AppSpace.s2),
                  Text(status.detail, style: AppType.subhead.copyWith(color: AppColors.inkSecondary)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A small label in capitals over a value in body type.
class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value, required this.valueKey});

  final String label;
  final String value;
  final Key valueKey;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(label.toUpperCase(), style: AppType.kicker),
        const SizedBox(height: AppSpace.s4),
        Text(value, key: valueKey, style: AppType.body),
      ],
    );
  }
}

/// "RUN BY": the owner's initials in a disc, their name, their class year and, since slice 5, their rating from
/// settled Looking For posts (SRS 3.7; changed by the SRS: the flyer used to show no rating).
class _RunBy extends ConsumerWidget {
  const _RunBy({required this.business});

  final Business business;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final RatingSummary? rating = ref.watch(ratingSummaryProvider(business.ownerId));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Text('RUN BY', style: AppType.kicker),
        const SizedBox(height: AppSpace.s8),
        Row(
          children: <Widget>[
            ExcludeSemantics(child: AccountAvatar(initials: initialsFromName(business.ownerName), size: 40)),
            const SizedBox(width: AppSpace.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(business.ownerName, key: const Key('flyer-owner'), style: AppType.body),
                  if (business.classYear != null) Text('Class of ${business.classYear}', style: AppType.footnote),
                  if (rating != null)
                    RatingLine(key: const Key('flyer-owner-rating'), words: rating.words, spoken: rating.spoken),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// The tear-off strip along the bottom of the flyer: under a dashed line, six tabs each reading "MESSAGE" and the
/// business's name from bottom to top, with dashed cuts between them. One button: tapping any tab opens the
/// message sheet.
class _TearOffStrip extends StatelessWidget {
  const _TearOffStrip({required this.business, required this.onTap});

  final Business business;
  final VoidCallback onTap;

  static const int tabs = 6;
  static const double height = 84;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Message ${business.ownerName} about ${business.name}',
      excludeSemantics: true,
      child: GestureDetector(
        key: const Key('flyer-message'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: height,
          // The lettering on the tabs is decoration that repeats six times, so like the chip strip and the
          // title pill it follows the text size only up to 130 % (a screen reader gets the whole sentence).
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: AppType.chromeMaxTextScale,
            child: CustomPaint(
              painter: const _TearCutsPainter(tabs: tabs),
              child: Row(
                children: <Widget>[
                  for (int i = 0; i < tabs; i++)
                    Expanded(
                      child: Center(
                        // quarterTurns 3 = a quarter turn anticlockwise: the words read from bottom to top.
                        child: RotatedBox(
                          quarterTurns: 3,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'MESSAGE',
                                maxLines: 1,
                                softWrap: false,
                                overflow: TextOverflow.fade,
                                style: AppType.kicker.copyWith(color: AppColors.brandBlue),
                              ),
                              SizedBox(
                                width: height - AppSpace.s16,
                                child: Text(business.name, maxLines: 1, overflow: TextOverflow.fade, softWrap: false,
                                    style: AppType.caption),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The dashed line above the strip and the dashed cuts between its tabs: one point wide, ink at 35 %.
class _TearCutsPainter extends CustomPainter {
  const _TearCutsPainter({required this.tabs});

  final int tabs;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = AppBoard.tearOffDash
      ..strokeWidth = 1;
    _dashed(canvas, Offset(0, 0.5), Offset(size.width, 0.5), paint);
    final double tabWidth = size.width / tabs;
    for (int i = 1; i < tabs; i++) {
      _dashed(canvas, Offset(tabWidth * i, AppSpace.s8), Offset(tabWidth * i, size.height - AppSpace.s8), paint);
    }
  }

  void _dashed(Canvas canvas, Offset from, Offset to, Paint paint) {
    const double dash = 4;
    const double gap = 4;
    final double length = (to - from).distance;
    final Offset step = (to - from) / length;
    for (double d = 0; d < length; d += dash + gap) {
      final double end = d + dash > length ? length : d + dash;
      canvas.drawLine(from + step * d, from + step * end, paint);
    }
  }

  @override
  bool shouldRepaint(_TearCutsPainter old) => old.tabs != tabs;
}
