// The flyer: a business's own page, opened by tapping its card (or a bookmark, or a search result). The board
// blurs and dims behind it, and a sheet of white paper held by two strips of flame tape hangs over it (design spec
// 4.9, changed by the SRS on 2026-10-25).
//
// What is on it: the category, the name, what they do, the price, the hours, where on campus, who runs it, a Message
// button, the SRS bookmark in the paper's top right corner (SRS 3.3: "the bookmark icon in the top right corner of
// every listing/service"; it replaced the "Pin to my board" button in slice 3), and a tear-off strip along the
// bottom (decoration that also opens the message sheet). Since ratings were approved (2026-12-14), the service's OWN
// rating, "Rate this service" and the ratings students gave it (service_ratings_section.dart). The page shows the
// service's rating only: the owner's rating as a person (from settled Looking For posts) is not on it, so the page
// never shows two unlabelled ratings. Never "Book now", or anything that leads to an item for sale.
//
// It is opened by its address, /service/<id> (core/router/app_router.dart builds [ServiceFlyerPage]), and reads the
// service by id, so an edit shows here at once. What it offers depends on the service and on who is looking
// (SRS 4.1.2, unavailable saved content; 4.1.3):
//   - a delisted service (opened from a bookmark, inside its 30 days): a grey banner "Service No Longer
//     Available", the bookmark (to remove it), and no way to contact the owner;
//   - the owner's own service, or one waiting for review or turned down: a line saying so, and no Message;
//   - an admin: no bookmark and no Message (admins review; they do not shop).
//
// The paper sits in the middle of the screen when it opens, below the header row, so the close button top right
// never touches the tape on the paper's corner. From then on its top edge stays where it is while its ratings open
// and fold, so the ratings row stays under the finger (it grew from the middle until 2026-12-14, and the row ran away
// from a second press).
//
// "Message" (and the tear-off strip) opens the message sheet wired to the Chat Archives (slice 4, SRS 3.5): the words
// go into a conversation with the owner about this service, the owner is told, and "Open chat" opens it. A simulated
// owner answers a few seconds later.
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/rendering.dart';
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
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/fade_mask.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/main_button.dart';
import '../../../core/widgets/whole_word_text.dart';
import '../../auth/data/account.dart';
import '../../auth/data/session.dart';
import '../../messages/presentation/message_someone.dart';
import '../data/business.dart';
import '../data/business_category_icons.dart';
import '../data/business_chat.dart';
import '../data/businesses_providers.dart';
import 'service_ratings_section.dart';

/// Opens [business]'s flyer over the whole screen (over the tab bar too), at its address `/service/<id>`.
Future<void> showBusinessFlyer(BuildContext context, Business business) =>
    context.push<void>(RoutePaths.service(business.id));

/// The page the router shows at `/service/<id>`: the flyer of that service. A see-through page, so the blurred page
/// it was opened from shows behind the paper.
class ServiceFlyerPage extends Page<void> {
  const ServiceFlyerPage({
    required this.businessId,
    this.openRating = false,
    this.openRatings = false,
    super.key,
    super.name,
  });

  final String businessId;

  /// True opens the rating sheet once the ratings have loaded (the ask to rate a service leads here).
  final bool openRating;

  /// True starts the page with its ratings open (every other notification about its ratings leads here).
  final bool openRatings;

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
      BusinessFlyer(businessId: _page.businessId, openRating: _page.openRating, openRatings: _page.openRatings);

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
  const BusinessFlyer({required this.businessId, this.openRating = false, this.openRatings = false, super.key});

  final String businessId;

  /// True opens the rating sheet once the ratings have loaded.
  final bool openRating;

  /// True starts the ratings open.
  final bool openRatings;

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
        // The paper, in the middle of the room left under the header row when the page opens; from then on its top
        // edge stays put while its ratings open and fold, so the row pressed stays under the finger. A tall flyer
        // (large text, or its ratings open) fills the room down to the bottom and scrolls inside.
        Positioned(
          left: AppSpace.chromeInset,
          right: AppSpace.chromeInset,
          top: safe.top + AppMetrics.headerHeight + paperTopGap,
          bottom: safe.bottom + AppSpace.chromeInset,
          child: _HeldTop(
            serviceId: businessId,
            child: business == null
                ? const _GonePaper()
                : _FlyerPaper(
                    business: business,
                    viewer: viewer,
                    bookmarked: bookmarked,
                    openRating: openRating,
                    openRatings: openRatings,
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

/// Places the paper in the room it is given: in the middle the first time (and again for another service, or when
/// the room changes size), then with its top edge held where it is, so the paper grows and shrinks at the bottom only
/// and the ratings row stays under the finger as the ratings open and fold. Grown past the bottom of the room, the
/// paper fills it and scrolls inside; folding a scrolled paper lets its scroll come back as far as the folded paper
/// needs, so the row returns to where it was before the paper was scrolled.
class _HeldTop extends SingleChildRenderObjectWidget {
  const _HeldTop({required this.serviceId, super.child});

  final String serviceId;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderHeldTop(serviceId);

  @override
  void updateRenderObject(BuildContext context, _RenderHeldTop renderObject) => renderObject.serviceId = serviceId;
}

class _RenderHeldTop extends RenderShiftedBox {
  _RenderHeldTop(this._serviceId) : super(null);

  String _serviceId;
  set serviceId(String value) {
    if (value == _serviceId) return;
    _serviceId = value;
    _top = null;
    markNeedsLayout();
  }

  /// Where the paper's top edge is held, from the top of the room; null until the paper is first placed.
  double? _top;

  /// The room the paper was placed in: a room of another size places it in the middle again.
  BoxConstraints? _placedIn;

  @override
  void performLayout() {
    size = constraints.biggest;
    final RenderBox? paper = child;
    if (paper == null) return;
    if (_placedIn != constraints) {
      _placedIn = constraints;
      _top = null;
    }
    final BoxConstraints loose = constraints.loosen();
    // Laid out once, in the room under its top edge: grown past it, it fills that much and scrolls inside. (Laid out
    // first in the whole room and then again shorter, its scroll saw a taller window for a moment and was pulled
    // back to fit it, by the room above the paper, and the shorter window did not give it back: a report on a
    // paper scrolled to its end moved the page.) Only the first time is it laid out in the whole room, to find
    // the middle; a paper taller than the room is then at the top and fits it, so once is enough there too.
    final double? held = _top;
    if (held == null) {
      paper.layout(loose, parentUsesSize: true);
      _top = math.max(0, (size.height - paper.size.height) / 2);
    } else {
      paper.layout(loose.copyWith(maxHeight: size.height - held), parentUsesSize: true);
    }
    (paper.parentData! as BoxParentData).offset = Offset((size.width - paper.size.width) / 2, _top!);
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
    required this.openRating,
    required this.openRatings,
    required this.now,
    required this.onBookmark,
    required this.onMessage,
  });

  final Business business;
  final _Viewer viewer;
  final bool bookmarked;
  final bool openRating;
  final bool openRatings;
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
                // Words scrolled up past the paper's top fade out there, as on the app's other scrolling surfaces,
                // and are not cut off in a hard line. (At rest the words start below the fade.)
                FadeMask(
                  key: const Key('flyer-paper-fade'),
                  end: false,
                  child: SingleChildScrollView(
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
                              _RunBy(business: b, stamp: b.category.icon),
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
                              // The service's own rating in one row, which opens to "Rate this service" and what
                              // students wrote. A service that was never on the Service Hub has no ratings to show
                              // anyone but its owner.
                              if (b.isAvailable ||
                                  b.status == BusinessStatus.unlisted ||
                                  viewer == _Viewer.owner) ...<Widget>[
                                const DottedRule(),
                                const SizedBox(height: AppSpace.s16),
                                ServiceRatingsSection(
                                  business: b,
                                  canRate: viewer == _Viewer.student,
                                  openSheet: openRating,
                                  startOpen: openRatings,
                                  // On a phone the row's chevron keeps clear of the bookmark pinned at the paper's
                                  // edge, as the stamp does. In a laptop-width window the ratings keep to a reading
                                  // width far from the bookmark, so the row ends where what it opens ends.
                                  endInset: isDesktopWidth(context) ? 0 : _RunBy._stampRight,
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

/// "RUN BY": the owner's initials in a disc, their name and their class year, with the stamp beside them: the
/// category's icon, big and faint, turned a little, at the right. (The stamp sat top right until the SRS bookmark
/// took that corner in slice 3, then low on the paper's right edge; once the ratings came under the Message button
/// it sat behind their dates and words on a phone, so it now travels with RUN BY.) The stamp keeps clear of the
/// paper's right edge, where the bookmark stays pinned while the paper scrolls, so the two never overlap. No rating
/// here: the page shows the service's own rating only (service_ratings_section.dart).
class _RunBy extends StatelessWidget {
  const _RunBy({required this.business, required this.stamp});

  final Business business;
  final IconData stamp;

  /// The stamp's size, and how far in from this column's right edge it sits: the column stops 24 points inside the
  /// paper and the pinned bookmark's 44-point tap area stops 56 points inside it, so 36 keeps 4 points between them.
  static const double _stampSize = 64;
  static const double _stampRight = AppSpace.s40 - AppSpace.s4;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        Positioned(
          right: _stampRight,
          bottom: -AppSpace.s4,
          child: ExcludeSemantics(
            key: const Key('flyer-stamp'),
            child: Transform.rotate(
              angle: 8 * math.pi / 180,
              child: Icon(stamp, size: _stampSize, color: AppBoard.flyerStamp),
            ),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text('RUN BY', style: AppType.kicker),
            const SizedBox(height: AppSpace.s8),
            Row(
              children: <Widget>[
                ExcludeSemantics(child: AccountAvatar(initials: initialsFromName(business.ownerName), size: 40)),
                const SizedBox(width: AppSpace.s12),
                Expanded(
                  child: Padding(
                    // Room on the right so the name never runs under the stamp.
                    padding: const EdgeInsets.only(right: _stampRight + _stampSize),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(business.ownerName, key: const Key('flyer-owner'), style: AppType.body),
                        if (business.classYear != null)
                          Text('Class of ${business.classYear}', style: AppType.footnote),
                      ],
                    ),
                  ),
                ),
              ],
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
                              // A long name ends between two words with "…", never cut through a letter.
                              SizedBox(
                                width: height - AppSpace.s16,
                                child: WholeWordText(
                                  business.name,
                                  key: const Key('flyer-tab-name'),
                                  maxLines: 1,
                                  style: AppType.caption,
                                ),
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
