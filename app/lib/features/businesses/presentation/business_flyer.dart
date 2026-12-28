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
//   - an unlisted service (opened from a bookmark, inside its 30 days): a grey banner "Service No Longer
//     Available", the bookmark (to remove it), and no way to contact the owner;
//   - the owner's own service, or one waiting for review or turned down: a line saying so, to them ("You unlisted
//     this service"), and no Message;
//   - an admin: no bookmark and no Message (admins review; they do not shop).
//
// ON A PHONE the paper sits in the middle of the screen when it opens, below the header row, so the close button top
// right never touches the tape on the paper's corner. From then on its top edge stays where it is while its ratings
// open and fold, so the ratings row stays under the finger (it grew from the middle until 2026-12-14, and the row ran
// away from a second press). A paper taller than the screen scrolls inside itself; its bookmark stays pinned in its
// corner on a disc of the paper's own white, so what scrolls under it is covered and never shows through it.
//
// "Message" (and the tear-off strip) opens the message sheet wired to the Chat Archives (slice 4, SRS 3.5): the words
// go into a conversation with the owner about this service, the owner is told, and "Open chat" opens it. A simulated
// owner answers a few seconds later.
//
// IN THE STUDENTS' LAPTOP FRAME (core/router/student_frame.dart) the page is TWO pieces of paper side by side over
// the dimmed board, in the middle of the room beside the rail ([_DeskFlyer]):
//   - the flyer, no wider than a column reads well at: the category, the name, the status line, what they do, then
//     Price, Hours and Where across one line, the folded ratings row (which opens in place, as wide as everything
//     above it), and the tear-off strip;
//   - a smaller white sheet beside it: who runs it (with the category's stamp), then "Message" and the bookmark as
//     buttons with their words, each as wide as its words.
// The ratings stay on the flyer and are not on the side sheet: a list of ratings reads better at the flyer's width
// than in a narrow column. The two hang from near the top of the room, so there is room under them for the ratings
// to open into, and the WHOLE PAGE scrolls as one when they run past the window's foot: the flyer never scrolls
// inside itself there, so no line, title or strip is cut at its edge. The side sheet stays put while the flyer goes
// past it (BoardBeside), with its buttons one under the other so that "Bookmark" turning into "Bookmarked" moves
// nothing. Opening, folding, saving and reporting move nothing either: the flyer only grows at its foot. The owner
// of the service gets the way to its edit form on the sheet, and no bookmark. The same words, keys and actions as
// the phone otherwise; an admin, who gets no rail, keeps the one paper.
//
// Escape closes the page, as the close button does. Opened by its address with nothing under it (a notification, a
// pasted link), the laptop's page draws the board's wall behind itself, so it never floats on the bare page colour.
//
// The server build: a bookmark change the server refused is said in a toast (service_bookmark_trouble.dart). And
// while the college's services are still arriving for the first time, a service that is not held yet shows a quiet
// "Loading" paper, not "This service is not on LCM" ([_LoadingPaper]).
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/backend/backend.dart';
import '../../../core/backend/server_bookmarks.dart';
import '../../../core/glass/lcm_glass.dart';
import '../../../core/router/leave_page.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/account_avatar.dart';
import '../../../core/widgets/bookmark_disc.dart';
import '../../../core/widgets/corkboard/board_desk.dart';
import '../../../core/widgets/corkboard/cork_painters.dart';
import '../../../core/widgets/corkboard/cork_pieces.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/fade_mask.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/main_button.dart';
import '../../../core/widgets/student_desk.dart';
import '../../../core/widgets/toast.dart';
import '../../../core/widgets/whole_word_text.dart';
import '../../auth/data/account.dart';
import '../../auth/data/session.dart';
import '../../messages/presentation/message_someone.dart';
import '../data/business.dart';
import '../data/business_category_icons.dart';
import '../data/business_chat.dart';
import '../data/businesses_providers.dart';
import '../data/my_business_words.dart';
import '../data/server_service_bookmarks.dart';
import '../data/server_services.dart';
import 'service_bookmark_trouble.dart';
import 'service_ratings_section.dart';

/// Opens [business]'s flyer over the whole screen (over the tab bar too), at its address `/service/<id>`.
Future<void> showBusinessFlyer(BuildContext context, Business business) =>
    context.push<void>(RoutePaths.service(business.id));

/// The Bounty Board's line on an owner's own service: who may be looking for it.
typedef ServiceRequestsLine = Widget Function({
  required String id,
  required String name,
  required String details,
  required EdgeInsets padding,
});

/// The page the router shows at `/service/<id>`: the flyer of that service. A see-through page, so the blurred page
/// it was opened from shows behind the paper.
class ServiceFlyerPage extends Page<void> {
  const ServiceFlyerPage({
    required this.businessId,
    this.openRating = false,
    this.openRatings = false,
    this.frame,
    this.requestsLine,
    super.key,
    super.name,
  });

  final String businessId;

  /// For the owner: the line that says students may be looking for the service (the Bounty Board's; the router hands it
  /// in).
  final ServiceRequestsLine? requestsLine;

  /// Puts the flyer in the students' laptop frame (the router hands it in: core/router/student_frame.dart). In a
  /// laptop-width window the rail then stays beside the dimmed board; on a phone it changes nothing.
  final Widget Function(Widget flyer)? frame;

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
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) {
    final Widget flyer = BusinessFlyer(
      businessId: _page.businessId,
      openRating: _page.openRating,
      openRatings: _page.openRatings,
      requestsLine: _page.requestsLine,
    );
    return _page.frame?.call(flyer) ?? flyer;
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final bool still = MediaQuery.disableAnimationsOf(context);
    final CurvedAnimation eased = CurvedAnimation(parent: animation, curve: AppMotion.travelCurve);
    // In a laptop-width window the page holds the rail too, which must stay still: it only fades.
    if (still || (_page.frame != null && isDesktopWidth(context))) return FadeTransition(opacity: eased, child: child);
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

  /// College staff. (A developer is a student here: the owner's decision of 2026-12-17.)
  admin,
}

class BusinessFlyer extends ConsumerWidget {
  const BusinessFlyer({
    required this.businessId,
    this.openRating = false,
    this.openRatings = false,
    this.requestsLine,
    super.key,
  });

  final String businessId;

  /// True opens the rating sheet once the ratings have loaded.
  final bool openRating;

  /// True starts the ratings open.
  final bool openRatings;

  /// See [ServiceFlyerPage.requestsLine].
  final ServiceRequestsLine? requestsLine;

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
    final _Viewer viewer = me != null && me.role.usesDashboardOnly
        ? _Viewer.admin
        : business != null && me != null && business.ownerId == me.id
            ? _Viewer.owner
            : _Viewer.student;
    // A bookmark change the server refused: the mark has gone back already, and the sentence says why.
    ref.listen<BookmarkTrouble?>(
      serviceBookmarkTroubleProvider,
      (_, BookmarkTrouble? trouble) => sayServiceBookmarkTrouble(
        context,
        trouble,
        page: RoutePaths.service(businessId),
        bottomGap: toastGapWithoutTabBar,
      ),
    );
    // The server build, opened from a pasted address: until the college's services have answered for the first time
    // the app may simply not hold this one yet, so the paper says it is loading and does not say it is gone.
    final bool arriving = usesServer &&
        business == null &&
        ref.watch(serverServicesProvider.select((ServerServicesState s) => s.loading));
    // The laptop's two pieces of paper (see the top of this file).
    final bool desk = StudentDesk.of(context);
    final double gutter = desk ? deskGutter(context) : AppSpace.chromeInset;
    // Where the paper's room starts and ends: under the header row, above the window's foot.
    final double roomTop = safe.top + AppMetrics.headerHeight + paperTopGap;
    final double roomBottom = safe.bottom + gutter;
    // Nothing under this page (it was opened by its address): the laptop's page then hangs on the board's wall.
    final bool alone = desk && (ModalRoute.of(context)?.isFirst ?? false);
    void close() => leavePage(context, orElse: RoutePaths.services);

    Widget paper({required bool desk}) => _FlyerPaper(
          business: business!,
          viewer: viewer,
          bookmarked: bookmarked,
          openRating: openRating,
          openRatings: openRatings,
          requestsLine: requestsLine,
          now: ref.watch(servicesNowProvider),
          onBookmark: () => ref.read(bookmarkedBusinessIdsProvider.notifier).toggle(business.id),
          onMessage: () => _message(context, ref, business),
          desk: desk,
        );

    return ClosesOnEscape(
      onClose: close,
      child: Stack(
        children: <Widget>[
          if (alone)
            const Positioned.fill(
              child: DecoratedBox(key: Key('flyer-wall'), decoration: BoxDecoration(gradient: AppBoard.wall)),
            ),
          // The board, blurred and dimmed. Tapping it closes the flyer.
          Positioned.fill(
            child: Semantics(
              button: true,
              label: 'Close',
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: close,
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                  child: const ColoredBox(color: AppBoard.flyerDim),
                ),
              ),
            ),
          ),
          if (business != null && desk)
            // The laptop: the two pieces hang from the top of their room, and the whole page scrolls as one.
            Positioned.fill(
              child: _DeskFlyer(
                top: roomTop,
                bottom: roomBottom,
                gutter: gutter,
                onClose: close,
                flyer: paper(desk: true),
                side: _FlyerSide(
                  business: business,
                  contactable: viewer == _Viewer.student && business.isAvailable,
                  canBookmark: _canBookmark(business, viewer, desk: true),
                  bookmarked: bookmarked,
                  onBookmark: () {
                    playHaptic(ref, Haptic.light);
                    ref.read(bookmarkedBusinessIdsProvider.notifier).toggle(business.id);
                  },
                  onMessage: () => _message(context, ref, business),
                  // The owner's way to the edit form. An unlisted service cannot be edited.
                  onEdit: viewer == _Viewer.owner && business.status != BusinessStatus.unlisted
                      ? () {
                          playHaptic(ref, Haptic.selection);
                          context.push(RoutePaths.editService(business.id));
                        }
                      : null,
                ),
              ),
            )
          else
            // The phone's paper (and, at every width, the small paper that says a service is loading or gone), in
            // the middle of the room left under the header row when the page opens; from then on its top edge stays
            // put while its ratings open and fold, so the row pressed stays under the finger. A tall flyer (large
            // text, or its ratings open) fills the room down to the bottom and scrolls inside.
            Positioned(
              left: gutter,
              right: gutter,
              top: roomTop,
              bottom: roomBottom,
              child: _HeldTop(
                // A service that arrives after the page opened (the server build) is placed afresh, in the middle:
                // the small "loading" paper's top edge is not where a whole flyer should hang from.
                serviceId: business == null ? '$businessId, not here' : businessId,
                child: business == null
                    ? _NarrowOnDesk(desk: desk, child: arriving ? const _LoadingPaper() : const _GonePaper())
                    : paper(desk: false),
              ),
            ),
          // The close button: clear board glass, top right, in the header's row.
          Positioned(
            top: safe.top + (desk ? AppSpace.s12 : AppSpace.s2),
            right: gutter,
            child: LcmGlassIconButton(
              key: const Key('flyer-close'),
              label: 'Close',
              icon: AppIcons.close,
              scheme: GlassScheme.board,
              onPressed: close,
            ),
          ),
        ],
      ),
    );
  }

  /// The bookmark: on a service that is up, or unlisted (so the same button can take it off). On a phone for anyone
  /// but an admin; on a laptop's side sheet for another student only (a bookmark is a buyer's, and the owner's sheet
  /// holds the way to the edit form instead).
  static bool _canBookmark(Business b, _Viewer viewer, {required bool desk}) =>
      (desk ? viewer == _Viewer.student : viewer != _Viewer.admin) &&
      (b.isAvailable || b.status == BusinessStatus.unlisted);
}

/// The laptop's two pieces of paper: the flyer and the sheet beside it, their widths worked out from the room they
/// are given (never from the window: the rail has taken part of it). They hang from the top of the room, tops level,
/// in its middle; the room scrolls as one page when the flyer is taller than it, and the side sheet stays put while
/// the flyer goes past it. Clicking the dimmed board round them closes the page, wherever the page has scrolled to.
class _DeskFlyer extends StatelessWidget {
  const _DeskFlyer({
    required this.flyer,
    required this.side,
    required this.top,
    required this.bottom,
    required this.gutter,
    required this.onClose,
  });

  final Widget flyer;
  final Widget side;

  /// The room above the papers (the header row and the tape's overhang) and under them, and at each side.
  final double top;
  final double bottom;
  final double gutter;
  final VoidCallback onClose;

  /// The widest the flyer is: a column of reading ([AppDesk.readingWidth]) and the paper's margin each side, so the
  /// ratings row runs exactly as wide as the words above it.
  static const double flyerMost = AppDesk.readingWidth + 2 * _FlyerPaper.sidePadding;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (BuildContext context, BoxConstraints room) {
          final BoardPairWidths widths = BoardPairWidths.forRoom(room.maxWidth - 2 * gutter, mainMost: flyerMost);
          return SingleChildScrollView(
            key: const Key('flyer-page-scroll'),
            child: ConstrainedBox(
              // At least the room's height, so the dimmed board under the papers closes the page all the way down.
              constraints: BoxConstraints(minHeight: room.maxHeight),
              child: Stack(
                children: <Widget>[
                  Positioned.fill(
                    child: ExcludeSemantics(
                      child: GestureDetector(
                        key: const Key('flyer-desk-backdrop'),
                        behavior: HitTestBehavior.opaque,
                        onTap: onClose,
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(gutter, top, gutter, bottom),
                    child: Align(
                      alignment: Alignment.topCenter,
                      heightFactor: 1,
                      child: SizedBox(
                        width: widths.total,
                        child: BoardBeside(
                          main: flyer,
                          side: side,
                          mainWidth: widths.main,
                          sideWidth: widths.side,
                          gap: BoardPairWidths.gap,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
}

/// On a laptop a paper with one sentence on it (gone, loading) keeps to a note's width in the middle of the room.
class _NarrowOnDesk extends StatelessWidget {
  const _NarrowOnDesk({required this.desk, required this.child});

  final bool desk;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      desk ? ConstrainedBox(constraints: const BoxConstraints(maxWidth: AppDesk.dialogWidth), child: child) : child;
}

/// The sheet beside the flyer on a laptop: who runs the service (with the category's stamp), then what the person
/// looking can do, one button under the other, each as wide as its words: "Message" and the bookmark for another
/// student (what the phone's flyer has under its facts and in its corner); the way to the edit form for the owner.
/// One under the other always, so the sheet is the same for every service and nothing on it moves when "Bookmark"
/// becomes "Bookmarked".
class _FlyerSide extends StatelessWidget {
  const _FlyerSide({
    required this.business,
    required this.contactable,
    required this.canBookmark,
    required this.bookmarked,
    required this.onBookmark,
    required this.onMessage,
    required this.onEdit,
  });

  final Business business;
  final bool contactable;
  final bool canBookmark;
  final bool bookmarked;
  final VoidCallback onBookmark;
  final VoidCallback onMessage;

  /// Opens the service's edit form: the owner's own, while it can still be edited. Null for everyone else.
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final Business b = business;
    final VoidCallback? edit = onEdit;
    return BoardSidePaper(
      key: const Key('flyer-side'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _RunBy(business: b, stamp: b.category.icon, desk: true),
          if (contactable || canBookmark || edit != null) ...<Widget>[
            const SizedBox(height: AppSpace.s24),
            BoardSideActions(
              stacked: true,
              children: <Widget>[
                if (contactable)
                  BoardPaperButton(
                    key: const Key('flyer-message-button'),
                    label: 'Message ${b.name}',
                    onTap: onMessage,
                  ),
                if (canBookmark)
                  BoardPaperButton(
                    key: const Key('flyer-bookmark'),
                    filled: false,
                    label: bookmarked ? 'Bookmarked' : 'Bookmark',
                    semantics: bookmarked ? 'Remove ${b.name} from Bookmarks' : 'Bookmark ${b.name}',
                    icon: bookmarked ? AppIcons.savedOn : AppIcons.savedOff,
                    onTap: onBookmark,
                  ),
                if (edit != null)
                  BoardPaperButton(
                    key: const Key('flyer-edit'),
                    // Turned down: the form is also how it is sent again, as the business dashboard says.
                    label: b.status == BusinessStatus.notApproved ? 'Edit and send again' : 'Edit service',
                    semantics: 'Edit ${b.name}',
                    icon: AppIcons.edit,
                    onTap: edit,
                  ),
              ],
            ),
          ],
        ],
      ),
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

/// The paper shown when the flyer's service cannot be opened: it was unlisted more than 30 days ago (gone without a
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
              'Its owner unlisted it, or it belongs to another college.',
              style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

/// The paper shown in the server build while the service's page has not arrived and the college's services are
/// still loading for the first time: the same paper as [_GonePaper], saying only that it is on its way.
class _LoadingPaper extends StatelessWidget {
  const _LoadingPaper();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      key: const Key('flyer-loading'),
      decoration: const BoxDecoration(
        color: AppBoard.paperWhite,
        borderRadius: BorderRadius.all(Radius.circular(AppSpace.s4)),
        boxShadow: AppShadows.lift,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.s24),
        child: Semantics(
          liveRegion: true,
          child: Text('Loading this service…', style: AppType.subhead.copyWith(color: AppColors.inkSecondary)),
        ),
      ),
    );
  }
}

/// The sheet of paper itself: tape over its top corners, a faint stamp of the category, the bookmark top right, a
/// status line when there is something to say, the words, Message, and the tear-off strip along the bottom. It
/// scrolls inside if it is taller than the screen.
///
/// With [desk] (the students' laptop frame) the owner, Message and the bookmark are on the sheet beside it
/// ([_FlyerSide]), so the paper keeps the service's own words: its three facts across one line, and its ratings. It
/// is as tall as its words there and never scrolls inside itself: the page it is on scrolls ([_DeskFlyer]).
class _FlyerPaper extends StatelessWidget {
  const _FlyerPaper({
    required this.business,
    required this.viewer,
    required this.bookmarked,
    required this.openRating,
    required this.openRatings,
    required this.requestsLine,
    required this.now,
    required this.onBookmark,
    required this.onMessage,
    this.desk = false,
  });

  final Business business;
  final _Viewer viewer;
  final bool bookmarked;
  final bool openRating;
  final bool openRatings;
  final ServiceRequestsLine? requestsLine;
  final DateTime now;
  final VoidCallback onBookmark;
  final VoidCallback onMessage;
  final bool desk;

  static const Size tapeSize = Size(72, 22);

  /// The margin between the paper's side edges and its words.
  static const double sidePadding = AppSpace.s24;

  /// The white disc under the pinned bookmark on a phone: the bookmark's own disc and a thin ring of paper round it.
  static const double bookmarkGround = AppCards.saveDisc + AppSpace.s4;

  @override
  Widget build(BuildContext context) {
    final Business b = business;
    // Only another student may contact the owner, and only while the service is up (SRS 4.1.2: no messaging
    // action on an unavailable entry; SRS 4.1.3: "an action for contacting that owner").
    final bool contactable = viewer == _Viewer.student && b.isAvailable;
    // The bookmark in the paper's corner. On a laptop it is a button on the sheet beside the paper.
    final bool canBookmark = !desk && BusinessFlyer._canBookmark(b, viewer, desk: false);
    final _Status? status = _Status.of(b, viewer, now, desk: desk);
    final List<_Fact> facts = <_Fact>[
      _Fact(label: 'Price', value: b.priceNote, valueKey: const Key('flyer-price')),
      _Fact(label: 'Hours', value: b.hours, valueKey: const Key('flyer-hours')),
      _Fact(label: 'Where', value: b.area, valueKey: const Key('flyer-area')),
    ];
    // The paper's words, top to bottom.
    final Widget words = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(sidePadding, AppSpace.s32 + AppSpace.s4, sidePadding, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                // Room on the right for the bookmark in the corner.
                padding: EdgeInsets.only(right: desk ? 0 : AppSpace.s40),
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
                  padding: EdgeInsets.only(right: desk ? 0 : AppSpace.s56),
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
              if (desk)
                // The laptop: the three facts across one line, each as wide as its own words need.
                _FactsAcross(facts: facts)
              else ...<Widget>[
                facts[0],
                const SizedBox(height: AppSpace.s12),
                facts[1],
                const SizedBox(height: AppSpace.s12),
                facts[2],
                const SizedBox(height: AppSpace.s12),
                _RunBy(business: b, stamp: b.category.icon),
              ],
              const SizedBox(height: AppSpace.s24),
              // The way to get in touch: one clear, full-width button. (The tear-off tabs below
              // open the same message sheet, but they are tiny and turned on their side.)
              if (contactable && !desk) ...<Widget>[
                MainButton(
                  key: const Key('flyer-message-button'),
                  label: 'Message ${b.name}',
                  height: 52,
                  onPressed: onMessage,
                ),
                const SizedBox(height: AppSpace.s24),
              ],
              if (viewer == _Viewer.owner && b.isAvailable && requestsLine != null)
                requestsLine!(
                  id: b.id,
                  name: b.name,
                  details: b.description,
                  padding: const EdgeInsets.only(bottom: AppSpace.s24),
                ),
              // The service's own rating in one row, which opens to "Rate this service" and what
              // students wrote. A service that was never on the Service Hub has no ratings to show
              // anyone but its owner.
              if (b.isAvailable || b.status == BusinessStatus.unlisted || viewer == _Viewer.owner) ...<Widget>[
                const DottedRule(),
                const SizedBox(height: AppSpace.s16),
                ServiceRatingsSection(
                  business: b,
                  canRate: viewer == _Viewer.student,
                  openSheet: openRating,
                  startOpen: openRatings,
                  messageAbove: !desk,
                ),
                const SizedBox(height: AppSpace.s24),
              ],
            ],
          ),
        ),
        if (contactable) _TearOffStrip(business: b, onTap: onMessage, byWidth: desk),
      ],
    );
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
                if (desk)
                  words
                else
                  // Words scrolled up past the paper's top fade out there, as on the app's other scrolling surfaces,
                  // and are not cut off in a hard line. (At rest the words start below the fade.)
                  FadeMask(
                    key: const Key('flyer-paper-fade'),
                    end: false,
                    child: SingleChildScrollView(child: words),
                  ),
                // The bookmark, in the paper's top right corner (SRS 3.3). It stays there while the paper scrolls
                // under it, on a disc of the paper's own white: the disc's own grey is see-through, and the stamp
                // and the ratings going up under it showed through it.
                if (canBookmark)
                  Positioned(
                    top: AppSpace.s12,
                    right: AppSpace.s12,
                    child: Stack(
                      alignment: Alignment.center,
                      children: <Widget>[
                        const IgnorePointer(
                          child: SizedBox.square(
                            key: Key('flyer-bookmark-ground'),
                            dimension: bookmarkGround,
                            child: DecoratedBox(
                              decoration: ShapeDecoration(color: AppBoard.paperWhite, shape: CircleBorder()),
                            ),
                          ),
                        ),
                        BookmarkDisc(
                          key: const Key('flyer-bookmark'),
                          bookmarked: bookmarked,
                          title: b.name,
                          onPicture: false,
                          onToggle: onBookmark,
                        ),
                      ],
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
  /// say: the flyer itself is the point). [desk] is the students' laptop frame, where the owner's way to the edit form
  /// is a button on the sheet beside the flyer, and where an owner looking at their own unlisted service is spoken to
  /// as "you" (the phone keeps the words every student sees, as it had them before the laptop's review). An owner
  /// whose service LCM staff unlisted is told so on both, each with its own days-left line (export F): the laptop
  /// said "You unlisted this service" and the phone "Its owner unlisted it", and neither was true.
  static _Status? of(Business b, _Viewer viewer, DateTime now, {bool desk = false}) {
    switch (b.status) {
      case BusinessStatus.unlisted:
        final int days = b.daysLeftInBookmarks(now);
        final String left = days == 1 ? '1 more day' : '$days more days';
        final bool byStaff = viewer == _Viewer.owner && b.takenDownByStaff;
        if (viewer == _Viewer.owner && desk) {
          return _Status(
            icon: AppIcons.unavailable,
            title: byStaff ? staffUnlistedServiceTitle : 'You unlisted this service',
            detail: 'It is off the Service Hub and out of search. Students who bookmarked it can still open it for '
                '$left, then it is deleted for good.',
            text: AppColors.ink,
            fill: AppColors.statusSoldFill,
          );
        }
        return _Status(
          icon: AppIcons.unavailable,
          title: 'Service No Longer Available',
          detail: '${byStaff ? staffUnlistedServiceWords : 'Its owner unlisted it, so it cannot be contacted.'} '
              'It stays in bookmarks for $left, then it is gone for good.',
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
              ? (desk ? ownerCanEditHereWords : ownerCanEditOnAccountWords)
              : 'Students of its college see it on the Service Hub and in search.',
          text: AppColors.statusActiveText,
          fill: AppColors.statusActiveFill,
        );
    }
  }

  /// What the owner is told under "Your service is on the Service Hub": where to change it or take it off. On a
  /// phone that is the Account page; on a laptop the button is on the sheet beside the flyer.
  static const String ownerCanEditOnAccountWords = 'Edit or unlist it from your Account page.';
  static const String ownerCanEditHereWords = 'To change or unlist it, press Edit service.';

  /// What the owner of a service LCM staff unlisted is told: on a phone in place of "Its owner unlisted it", and on a
  /// laptop as the heading in place of "You unlisted this service" (a heading there has no full stop).
  static const String staffUnlistedServiceWords = staffTookServiceDownWords;
  static const String staffUnlistedServiceTitle = 'LCM staff took this service down';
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

/// The three facts on the laptop's flyer, each as wide as its own words need, so a short fact (the hours) does not
/// hold room a long one (the price) would have to wrap in. When the line has room for the three, they are side by
/// side on it, tops level, and share what is over. When it has not (the narrowest laptop window, a long price, large
/// text), they are not squeezed into columns that break them ("$5 beard line-" / "up"): as many as fit share the
/// first line, each whole, and the rest go on the next.
class _FactsAcross extends StatelessWidget {
  const _FactsAcross({required this.facts});

  final List<_Fact> facts;

  /// The room between two facts side by side, and between two lines of them.
  static const double gap = AppSpace.s24;
  static const double lineGap = AppSpace.s12;

  /// How wide [fact]'s label or its value is on one line, whichever is wider.
  static double _naturalWidth(_Fact fact, BuildContext context) {
    final TextStyle base = DefaultTextStyle.of(context).style;
    double wide(String text, TextStyle style) {
      final TextPainter painter = TextPainter(
        text: TextSpan(text: text, style: base.merge(style)),
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      final double width = painter.width;
      painter.dispose();
      return width;
    }

    // A point over, so a width that was rounded never sends the last word to a second line.
    return math.max(wide(fact.label.toUpperCase(), AppType.kicker), wide(fact.value, AppType.body)).ceilToDouble() + 1;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (BuildContext context, BoxConstraints box) {
          final List<double> natural = <double>[for (final _Fact fact in facts) _naturalWidth(fact, context)];
          final double needed =
              natural.fold<double>(0, (double sum, double w) => sum + w) + (facts.length - 1) * gap;
          if (needed <= box.maxWidth) {
            // Room for the three on one line: each as wide as its words, and an even share of what is over.
            final double spare = (box.maxWidth - needed) / facts.length;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                for (int i = 0; i < facts.length; i++) ...<Widget>[
                  if (i > 0) const SizedBox(width: gap),
                  SizedBox(width: natural[i] + spare, child: facts[i]),
                ],
              ],
            );
          }
          // Not room for the three: each keeps its own width (the whole line at most), and they go on as many lines
          // as that takes.
          return Wrap(
            spacing: gap,
            runSpacing: lineGap,
            children: <Widget>[
              for (int i = 0; i < facts.length; i++)
                SizedBox(width: math.min(natural[i], box.maxWidth), child: facts[i]),
            ],
          );
        },
      );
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
  const _RunBy({required this.business, required this.stamp, this.desk = false});

  final Business business;
  final IconData stamp;

  /// True on the laptop's side sheet, which has no bookmark pinned at its edge: the stamp sits at the sheet's own
  /// right margin.
  final bool desk;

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
          right: desk ? 0 : _stampRight,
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
                    padding: EdgeInsets.only(right: (desk ? AppSpace.s8 : _stampRight) + _stampSize),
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
///
/// On the laptop's flyer ([byWidth]) there are as many tabs as keep each about a phone's tab wide, and the strip is
/// taller, with the name on up to three lines in the middle of each tab: on a phone's six short tabs most names end
/// in "…", which ten of them in a row only repeated.
class _TearOffStrip extends StatelessWidget {
  const _TearOffStrip({required this.business, required this.onTap, this.byWidth = false});

  final Business business;
  final VoidCallback onTap;

  /// True on the laptop's flyer, which is wider than a phone.
  final bool byWidth;

  /// The phone's six tabs, about how wide one of them is there, and the strip's height.
  static const int phoneTabs = 6;
  static const double tabWidth = 72;
  static const double height = 84;

  /// The laptop's strip: taller, so a line of the name is longer, and the name on up to this many lines.
  static const double deskHeight = 112;
  static const int deskNameLines = 3;

  /// The room kept clear at each end of a tab's lines, and each side of them across the tab.
  static const double _endRoom = AppSpace.s8;
  static const double _sideRoom = AppSpace.s4;

  @override
  Widget build(BuildContext context) {
    if (!byWidth) return _strip(context, tabs: phoneTabs, height: height, nameLines: 1, centred: false);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        // Never narrower than a phone's tab: as many whole tabs as fit.
        final int tabs = math.max(phoneTabs, (box.maxWidth / tabWidth).floor());
        // The lines lie across the tab (they read from bottom to top): as many of the name as the tab is wide
        // enough for under "MESSAGE", at the text size the strip is drawn at.
        final double scale =
            math.min(MediaQuery.textScalerOf(context).scale(1), AppType.chromeMaxTextScale).toDouble();
        final double across = box.maxWidth / tabs - 2 * _sideRoom;
        final double kickerLine = AppType.kicker.fontSize! * AppType.kicker.height! * scale;
        final double nameLine = AppType.caption.fontSize! * AppType.caption.height! * scale;
        final int lines = ((across - kickerLine) / nameLine).floor().clamp(1, deskNameLines);
        return _strip(context, tabs: tabs, height: deskHeight, nameLines: lines, centred: true);
      },
    );
  }

  Widget _strip(
    BuildContext context, {
    required int tabs,
    required double height,
    required int nameLines,
    required bool centred,
  }) {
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
              painter: _TearCutsPainter(tabs: tabs),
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
                            // On the laptop's taller strip the lines sit in the middle of the tab's height.
                            crossAxisAlignment: centred ? CrossAxisAlignment.center : CrossAxisAlignment.start,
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
                                width: height - 2 * _endRoom,
                                child: WholeWordText(
                                  business.name,
                                  key: const Key('flyer-tab-name'),
                                  maxLines: nameLines,
                                  style: AppType.caption,
                                  textAlign: centred ? TextAlign.center : null,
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
