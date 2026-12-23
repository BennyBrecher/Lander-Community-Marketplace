// The PAGE side of the students' laptop frame: what a student page draws itself with in a laptop-width window, in
// the room the rail leaves (core/router/student_frame.dart draws the rail, and its header explains the whole frame).
//
//   ┌──────┬──────────────────────────────────────────────────────────────┐
//   │      │  ←                                                           │
//   │      │  Title            (the page's own controls)        [Action]  │  the BAR: stays put
//   │ rail │                                                              │
//   │      │  the page's content, no wider than [AppDesk.maxContent],     │
//   │      │  from the same left edge, scrolling under the bar            │
//   └──────┴──────────────────────────────────────────────────────────────┘
//
// - [StudentDesk] marks the room: `StudentDesk.of(context)` is true inside it, and only there. A page asks it, never
//   the window's width alone, because a page can be at laptop width with no rail (the staff's Settings, the sign-in
//   screen), and there it keeps the layout it has.
// - [StudentDeskPage] is the page: the bar (a back control and the title for a pushed page; the tab's name for a
//   tab's page), the content as slivers kept to a width and centred, and an optional foot that stays put (a form's
//   button). The two page frames every screen already uses, [PushedPage] and [TabPage], draw themselves with it
//   inside the room, so a screen built on either is in the frame with no change of its own.
// - ONE LEFT EDGE ON EVERY PAGE. The bar's title, the line of chips under it, the content and the foot all start at
//   the room's left margin (in a room wider than [AppDesk.maxContent], at the left edge of that width in its middle),
//   whatever the width of the page's content. A page narrower than the room ends early on the right, and its bar
//   ends with it, so the page's actions end where its content ends. The way back (or a form's close) stands on a
//   short line of its own above the title, so it never pushes the title right. (Until the review of 2026-12-15 the
//   content was centred in the room and Back sat before the title, so a listing, a form and Settings each started
//   at a different x.)
// - THE MOUSE WHEEL scrolls the page from anywhere in its room: over the content and the margins beside it (the
//   scrolling area fills the room), and over the bar, the line under it and the foot, which stay put (the page
//   hands a turn of the wheel there to its scrolling area).
// - [deskRoomLeft] and [DeskRoomEdge] tell what floats over the pages (a toast, the new-message card) where the room
//   of the page in front starts, so it keeps to the room and never lies across the rail.
// - [deskColumns] and [DeskSliverGrid] lay cards out in as many columns as fit.
// - [DeskGroup] and [DeskGroupRow] are the phone's grouped panel for a mouse: a labelled white box whose rows tint
//   under the mouse and can be reached with Tab (Settings, the notifications list, Chat Archives' list).
//
// Nothing here is glass and nothing here knows a feature: solid controls on the page colour, as on the dashboards.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart' show RenderBox, RenderObject, SliverConstraints;
import 'package:flutter/widgets.dart';

import '../glass/lcm_glass.dart';
import '../router/leave_page.dart';
import '../theme/app_tokens.dart';
import 'chrome_backing.dart';
import 'dashboard/dashboard_desktop_parts.dart';
import 'keep_in_view.dart';

/// Marks the room beside the students' rail. Put there by the frame, in a laptop-width window only.
class StudentDesk extends InheritedWidget {
  const StudentDesk({required super.child, this.centred = false, super.key});

  /// True on a page opened over the tabs while the rail is hidden: the page has the whole window, and a page narrower
  /// than it sits in its middle instead of hugging the left (2026-12-20: 100 to 250 points were left empty on the
  /// right at 1280).
  final bool centred;

  /// [centred] of the frame around [context], false outside one.
  static bool centredOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<StudentDesk>()?.centred ?? false;

  /// True inside the students' laptop frame. For use while building: the widget is built again if it moves in or out.
  static bool of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<StudentDesk>() != null;

  /// The same answer for code that runs later (after a button was pressed), where a widget must not sign up for
  /// rebuilds.
  static bool at(BuildContext context) => context.getInheritedWidgetOfExactType<StudentDesk>() != null;

  @override
  bool updateShouldNotify(StudentDesk oldWidget) => oldWidget.centred != centred;
}

/// How far from the window's left edge the room of the page IN FRONT starts: the rail's width inside the students'
/// laptop frame, 0 on a page with no students' rail (and on a phone). A toast and the new-message card float above
/// every page; they listen to this to keep to the page's room.
final ValueNotifier<double> deskRoomLeft = ValueNotifier<double>(0);

/// True while the page in front lies on the board's deep blue (the Service Hub, the Bounty Board, and a service's
/// page or a Looking For post over them): its rail is in the board's colours. A toast listens to it, so it is light
/// there and dark everywhere else, and stands out on both.
final ValueNotifier<bool> deskRoomOnBoard = ValueNotifier<bool>(false);

/// Tells [deskRoomLeft] where this page's room starts, for as long as it is the page in front. The students' frame
/// puts one around every student page (core/router/student_frame.dart) and the router one, with 0, around every
/// page that has no students' rail, so the page in front always has the last word.
///
/// "In front" is the one built last: pages are built bottom first and stay built while another covers them, and a
/// dialog over a page has none of these, so the page under it keeps the word.
class DeskRoomEdge extends StatefulWidget {
  const DeskRoomEdge({required this.left, required this.child, this.onBoard = false, super.key});

  final double left;

  /// True when the page lies on the board's deep blue ([deskRoomOnBoard]).
  final bool onBoard;
  final Widget child;

  @override
  State<DeskRoomEdge> createState() => _DeskRoomEdgeState();
}

class _DeskRoomEdgeState extends State<DeskRoomEdge> {
  /// The pages now built, bottom first.
  static final List<_DeskRoomEdgeState> _open = <_DeskRoomEdgeState>[];

  static void _tell() {
    final double left = _open.isEmpty ? 0 : _open.last.widget.left;
    if (deskRoomLeft.value != left) deskRoomLeft.value = left;
    final bool board = _open.isNotEmpty && _open.last.widget.onBoard;
    if (deskRoomOnBoard.value != board) deskRoomOnBoard.value = board;
  }

  @override
  void initState() {
    super.initState();
    _open.add(this);
  }

  @override
  void dispose() {
    _open.remove(this);
    // Just after this frame's work: what listens may not be rebuilt while the page is being taken down.
    scheduleMicrotask(_tell);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Just after this frame's work: what listens may not be rebuilt while this is building.
    if (identical(_open.last, this) &&
        (deskRoomLeft.value != widget.left || deskRoomOnBoard.value != widget.onBoard)) {
      scheduleMicrotask(_tell);
    }
    return widget.child;
  }
}

/// How far up from the window's bottom edge the bar pinned at the foot of the page in front reaches (its top edge,
/// the hairline over it included), or 0 when that page has none: a form's "Still needed…" line and its button. The
/// new-message card listens to it and rests above such a bar, never on it (notification_banner.dart).
final ValueNotifier<double> deskFootReach = ValueNotifier<double>(0);

/// The foot of a [StudentDeskPage]: tells [deskFootReach] how high it reaches while its page is the one in front.
class _FootReach extends StatefulWidget {
  const _FootReach({required this.child});

  final Widget child;

  @override
  State<_FootReach> createState() => _FootReachState();
}

class _FootReachState extends State<_FootReach> {
  /// Every foot now built, and how far up each reaches.
  static final Map<_FootReachState, double> _all = <_FootReachState, double>{};

  /// True while this foot's page is the page in front (not one covered by another page, nor one on its way out).
  bool _inFront = true;

  static void _tell() {
    double reach = 0;
    for (final MapEntry<_FootReachState, double> foot in _all.entries) {
      if (foot.key.mounted && foot.key._inFront) reach = math.max(reach, foot.value);
    }
    if (deskFootReach.value != reach) deskFootReach.value = reach;
  }

  @override
  void dispose() {
    _all.remove(this);
    // Just after this frame's work: what listens may not be rebuilt while the page is being taken down.
    scheduleMicrotask(_tell);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Built again whenever the page stops (or starts) being the one in front.
    _inFront = ModalRoute.of(context)?.isCurrent ?? true;
    final double window = MediaQuery.sizeOf(context).height;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final RenderObject? box = context.findRenderObject();
      if (box is! RenderBox || !box.hasSize || !box.attached) return;
      // The hairline above the foot counts as the foot's.
      _all[this] = window - box.localToGlobal(Offset.zero).dy + 1;
      _tell();
    });
    return widget.child;
  }
}

/// Set by the students' frame around the tabs' pages while its rail is hidden and the phone's glass tab bar floats at
/// the bottom of the window instead (core/router/student_frame.dart). The page's bar then carries what the phone's
/// header holds, [doors] (the bell, Settings, the account disc), at its right end, and the page leaves [bottomRoom]
/// under its last line, as a phone's tab page does, so the bar never covers it.
class DeskFloatingBar extends InheritedWidget {
  const DeskFloatingBar({required this.doors, required this.bottomRoom, required super.child, super.key});

  final List<Widget> doors;
  final double bottomRoom;

  static DeskFloatingBar? of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<DeskFloatingBar>();

  @override
  bool updateShouldNotify(DeskFloatingBar oldWidget) =>
      oldWidget.bottomRoom != bottomRoom || !identical(oldWidget.doors, doors);
}

/// The name of the tab a tab's page belongs to ("Service Hub"), for its bar. The shell puts one around each tab, so
/// a tab's page shows its own name even while another tab is fading in over it.
class DeskTabTitle extends InheritedWidget {
  const DeskTabTitle({required this.title, required super.child, super.key});

  final String title;

  static String? of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<DeskTabTitle>()?.title;

  @override
  bool updateShouldNotify(DeskTabTitle oldWidget) => oldWidget.title != title;
}

/// How far a desk page's content is set in from each side of its room, when the content brings the phone's own
/// margin with it ([AppSpace.gutter], which every phone-shaped row and section already has): together they make the
/// laptop's margin ([deskGutter]). A page laid out for the laptop uses [deskGutter] itself.
double deskSideInset(BuildContext context) => deskGutter(context) - AppSpace.gutter;

/// How many columns of at least [least] points fit in [width] with [gap] between them (never fewer than [floor]).
int deskColumns(double width, {required double least, double gap = deskCardGap, int floor = 1}) =>
    math.max(floor, ((width + gap) / (least + gap)).floor());

/// How wide each of [columns] columns is in [width] with [gap] between them.
double deskColumnWidth(double width, int columns, {double gap = deskCardGap}) =>
    (width - (columns - 1) * gap) / columns;

/// Between two cards side by side on a desk page, and between two lines of them.
const double deskCardGap = AppSpace.s20;
const double deskLineGap = AppSpace.s24;

/// One page of the students' laptop frame. See the top of this file.
///
/// The content scrolls under the bar with the app's soft edge ([ChromeBacking]): a line going up fades into the page
/// colour just under the bar instead of being sliced by it, as it does under the phone's glass header.
class StudentDeskPage extends StatefulWidget {
  const StudentDeskPage({
    required this.slivers,
    this.title,
    this.back = false,
    this.onBack,
    this.backLabel = 'Back',
    this.lead,
    this.middle,
    this.actions = const <Widget>[],
    this.under,
    this.foot,
    this.maxWidth = AppDesk.maxContent,
    this.inset = true,
    this.scheme = GlassScheme.light,
    this.controller,
    this.endRoom = AppSpace.s40,
    super.key,
  });

  /// The page's content, as slivers.
  final List<Widget> slivers;

  /// The page's name, at the start of the bar. Null leaves it out (a page whose bar starts with something else).
  final String? title;

  /// True puts a back control before the title: a page opened over another.
  final bool back;

  /// What the back control does. Null = leave the page ([leavePage]).
  final VoidCallback? onBack;
  final String backLabel;

  /// Used in place of the back control when a page has its own (a form's "Cancel").
  final Widget? lead;

  /// The page's own controls on the bar, after the title: they get the room between the title and [actions].
  final Widget? middle;

  /// What the page is for, at the bar's right end ("Post a listing").
  final List<Widget> actions;

  /// A second line under the bar that stays put too (a strip of chips).
  final Widget? under;

  /// Something that stays put at the bottom of the page (a form's line and button).
  final Widget? foot;

  /// The widest the content grows (and the bar, the line under it, and the foot). A page of reading or a form passes
  /// a narrower one: it starts at the same left edge as every page and ends earlier on the right.
  final double maxWidth;

  /// True (the default): the content brings the phone's own margins, so it is set in by [deskSideInset]. False: the
  /// content is laid out for the laptop and is set in by the whole [deskGutter].
  final bool inset;

  /// Which room the page is in: on the board the bar's words are white and the page paints no ground of its own.
  final GlassScheme scheme;
  final ScrollController? controller;

  /// The room left under the last thing on the page.
  final double endRoom;

  @override
  State<StudentDeskPage> createState() => _StudentDeskPageState();
}

class _StudentDeskPageState extends State<StudentDeskPage> {
  /// The page's scrolling area, when the screen brought no controller of its own: the wheel needs one to turn.
  ScrollController? _own;

  ScrollController get _scroll => widget.controller ?? (_own ??= ScrollController());

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_focusMoved);
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_focusMoved);
    _own?.dispose();
    super.dispose();
  }

  /// How much room is kept above and below the thing Tab moves to on the page: the soft edge at the end of the
  /// scrolling area, the focus ring, and a little air.
  static const double _tabRoom = AppMetrics.chromeFade + AppSpace.s24;

  /// The keyboard moved. When Tab brought it to something in this page's scrolling area, that thing is scrolled
  /// wholly into view with [_tabRoom] around it, clear of the soft edge and of the foot (2026-12-17: a box reached by
  /// Tab on the listing form could stay under the edge of the room above the foot). A box kept in view with what
  /// belongs under it ([KeepInView]: its note, its hint, its red line) is brought up with that too (2026-12-17: Tab to
  /// the listing form's description left "Meet somewhere public…" behind the foot). A click moves nothing.
  void _focusMoved() {
    if (!deskKeyboardInUse.value) return;
    final BuildContext? at = FocusManager.instance.primaryFocus?.context;
    if (at == null || !_scroll.hasClients || _scroll.positions.length != 1) return;
    if (Scrollable.maybeOf(at)?.position != _scroll.position) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !at.mounted) return;
      final RenderObject? box = at.findRenderObject();
      if (box is! RenderBox || !box.hasSize || !box.attached) return;
      final RenderBox? part = KeepInView.around(at);
      final double bottom = part == null
          ? box.size.height
          : math.max(box.size.height, box.globalToLocal(part.localToGlobal(Offset(0, part.size.height))).dy);
      box.showOnScreen(rect: Rect.fromLTRB(0, 0, box.size.width, bottom).inflate(_tabRoom));
    });
  }

  /// The wheel was turned with the pointer somewhere in the page's room. Whatever scrolls under the pointer has
  /// already asked for the turn (the deepest thing under the pointer is asked first, and the first to ask gets it);
  /// when nothing there can take it (the bar, the line under it, the foot), the page's own scrolling area does.
  void _wheel(PointerSignalEvent event) {
    if (event is! PointerScrollEvent || !_scroll.hasClients || _scroll.positions.length != 1) return;
    final ScrollPosition position = _scroll.position;
    final double turn = event.scrollDelta.dy;
    final double to = (position.pixels + turn).clamp(position.minScrollExtent, position.maxScrollExtent).toDouble();
    if (turn == 0 || to == position.pixels) return;
    GestureBinding.instance.pointerSignalResolver.register(event, (_) => position.pointerScroll(turn));
  }

  @override
  Widget build(BuildContext context) {
    final bool board = widget.scheme == GlassScheme.board;
    final double gutter = deskGutter(context);
    final double side = widget.inset ? deskSideInset(context) : gutter;
    final Widget? under = widget.under;
    final Widget? foot = widget.foot;
    final double maxWidth = widget.maxWidth;
    final bool centredRoom = StudentDesk.centredOf(context);
    final List<Widget> slivers = widget.slivers;
    // Under the glass tab bar (the rail hidden): the last line scrolls clear of the bar and its soft edge.
    final double barRoom = DeskFloatingBar.of(context)?.bottomRoom ?? 0;
    final double endRoom = math.max(widget.endRoom, barRoom);

    final Widget page = LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        // ONE LEFT EDGE (the top of this file): the bar, the line under it, the content and the foot all start at
        // the room's left margin (in the middle of a room wider than [AppDesk.maxContent], at that width's left
        // edge), and a page narrower than the room ends early on the right. [left] and [right] are the margins of
        // what is SEEN; the slivers are set in [carried] less, because the content brings the phone's own margin.
        final double room = box.maxWidth;
        final double carried = gutter - side;
        final double ownLeft = gutter + math.max(0, (room - 2 * gutter - AppDesk.maxContent) / 2);
        // A page narrower than the whole window, with the rail hidden, sits in the window's middle.
        final double left = centredRoom
            ? math.max(ownLeft, (room - math.min(maxWidth - 2 * carried, room - 2 * gutter)) / 2)
            : ownLeft;
        final double seen = math.max(0, math.min(maxWidth - 2 * carried, room - left - gutter));
        final double right = math.max(0, room - left - seen);
        Widget kept(Widget child) => Padding(padding: EdgeInsets.only(left: left, right: right), child: child);
        // Tab goes through the bar, the line under it, the content and the foot in that order, each as one group,
        // however far the content has scrolled (2026-12-17: with the content scrolled up past the bar, Tab went from
        // the last field to the bar's Back, as if Back came after it).
        Widget part(double order, Widget child) =>
            FocusTraversalOrder(order: NumericFocusOrder(order), child: FocusTraversalGroup(child: child));
        return FocusTraversalGroup(
          policy: OrderedTraversalPolicy(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.only(top: AppSpace.s20, bottom: AppSpace.s8),
                // The bar runs over the content: its title at the content's left edge and its actions ending where the
                // content ends.
                child: part(1, kept(
                  DeskPageBar(
                    title: widget.title,
                    back: widget.back,
                    onBack: widget.onBack,
                    backLabel: widget.backLabel,
                    lead: widget.lead,
                    middle: widget.middle,
                    actions: widget.actions,
                    onBoard: board,
                  ),
                )),
              ),
              if (under != null)
                Padding(padding: const EdgeInsets.only(bottom: AppSpace.s8), child: part(2, kept(under))),
              Expanded(
                child: part(3, Stack(
                  children: <Widget>[
                    // The scroll area itself fills the room, so its scrollbar sits at the window's edge and the wheel
                    // works anywhere; each sliver is set in from the sides.
                    Positioned.fill(
                      child: CustomScrollView(
                        controller: _scroll,
                        slivers: <Widget>[
                          // Content starts just past the soft edge, so at rest nothing is dimmed.
                          const SliverPadding(padding: EdgeInsets.only(top: AppMetrics.chromeFade)),
                          for (final Widget sliver in slivers)
                            SliverPadding(
                              padding: EdgeInsets.only(left: left - carried, right: math.max(0, right - carried)),
                              sliver: sliver,
                            ),
                          SliverPadding(padding: EdgeInsets.only(bottom: endRoom)),
                        ],
                      ),
                    ),
                    // The soft edge under the bar (and at the foot of the room): no band is kept for any bar, only the
                    // fade.
                    Positioned.fill(
                      child: ChromeBacking(
                        topCover: 0,
                        bottomCover: foot == null && barRoom > 0 ? AppMetrics.tabBarReach : null,
                        boardAmount: board ? 1 : 0,
                      ),
                    ),
                  ],
                )),
              ),
              if (foot != null) ...<Widget>[
                const SizedBox(height: 1, child: ColoredBox(color: AppColors.separator)),
                _FootReach(
                  child: Padding(
                    // A foot under the glass tab bar stands above it.
                    padding: EdgeInsets.only(
                      top: AppSpace.s12,
                      bottom: AppSpace.s12 + (barRoom > 0 ? AppMetrics.tabBarReach : 0),
                    ),
                    child: part(4, kept(foot)),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
    return GlassSchemeScope(
      scheme: widget.scheme,
      // The wheel, anywhere in the room ([_wheel]). Translucent: it listens over the whole room and is in nothing's
      // way.
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerSignal: _wheel,
        // On the board the shell's wall shows behind the page; everywhere else the page paints the page colour.
        child: board ? page : ColoredBox(color: AppColors.canvas, child: page),
      ),
    );
  }
}

/// The bar across the top of a desk page: a back control (or the page's own [lead]), the title, the page's own
/// controls, and its actions at the right end. One straight line, [AppDesk.field] tall at least.
class DeskPageBar extends StatelessWidget {
  const DeskPageBar({
    this.title,
    this.back = false,
    this.onBack,
    this.backLabel = 'Back',
    this.lead,
    this.middle,
    this.actions = const <Widget>[],
    this.onBoard = false,
    super.key,
  });

  final String? title;
  final bool back;
  final VoidCallback? onBack;
  final String backLabel;
  final Widget? lead;
  final Widget? middle;
  final List<Widget> actions;
  final bool onBoard;

  @override
  Widget build(BuildContext context) {
    final String? title = this.title;
    final Widget? lead = this.lead;
    final Widget? middle = this.middle;
    // The rail hidden: the header's three doors at the bar's right end, after the page's own actions.
    final List<Widget> actions = <Widget>[...this.actions, ...?DeskFloatingBar.of(context)?.doors];
    final Widget? name = title == null
        ? null
        : Semantics(
            // The same key the phone's title pill has: it holds the page's name in both layouts.
            key: const Key('title-pill'),
            header: true,
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppType.title2.copyWith(color: onBoard ? AppColors.white : AppColors.ink),
            ),
          );
    // The way back (or the page's own [lead], a form's close) stands on a short line of its own ABOVE the title,
    // so the title starts at the same left edge as the content under it, on every page (the top of this file).
    final Widget? leading = lead ??
        (back
            ? DeskIconButton(
                key: const Key('page-back'),
                icon: AppIcons.back,
                label: backLabel,
                size: AppDesk.control,
                onTap: onBack ?? () => leavePage(context),
              )
            : null);
    final Widget line = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppDesk.field),
      child: Row(
        children: <Widget>[
          // With controls of its own in the middle the title keeps its width (a tab's name is one or two words) and
          // they take the rest; without, the title takes the room and the actions sit at the far end.
          if (name != null) middle == null ? Expanded(child: name) : name,
          if (middle != null) ...<Widget>[
            if (name != null) const SizedBox(width: AppSpace.s24),
            Expanded(child: middle),
          ] else if (name == null)
            const Spacer(),
          if (actions.isNotEmpty) ...<Widget>[
            const SizedBox(width: AppSpace.s16),
            for (int i = 0; i < actions.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(width: AppSpace.s8),
              actions[i],
            ],
          ],
        ],
      ),
    );
    if (leading == null) return line;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        leading,
        const SizedBox(height: AppSpace.s4),
        line,
      ],
    );
  }
}

/// A grid of cards on a desk page, as a sliver: as many columns of at least [least] points as fit, [deskCardGap]
/// apart, each line as tall as [heightFor] says a card that wide is. Lines are built as they scroll into view.
class DeskSliverGrid extends StatelessWidget {
  const DeskSliverGrid({
    required this.count,
    required this.least,
    required this.heightFor,
    required this.itemBuilder,
    this.most,
    this.width,
    this.lineGap = deskLineGap,
    super.key,
  });

  /// How many cards.
  final int count;

  /// The narrowest a card may be.
  final double least;

  /// The most columns, or null for as many as fit.
  final int? most;

  /// Every card this wide, as many as fit (a grid beside a column that keeps the width of the page's other cards),
  /// or null for columns that share the whole width.
  final double? width;

  /// How tall a card [width] points wide is.
  final double Function(double width) heightFor;

  /// Builds card [index], [width] points wide.
  final Widget Function(BuildContext context, int index, double width) itemBuilder;
  final double lineGap;

  @override
  Widget build(BuildContext context) {
    return SliverLayoutBuilder(
      builder: (BuildContext context, SliverConstraints room) {
        final double room0 = room.crossAxisExtent;
        final double? fixed = width;
        int columns = deskColumns(room0, least: fixed ?? least);
        if (most != null && columns > most!) columns = most!;
        final double card = fixed ?? deskColumnWidth(room0, columns);
        final double height = heightFor(card);
        final int lines = (count + columns - 1) ~/ columns;
        return SliverList.builder(
          itemCount: lines,
          itemBuilder: (BuildContext context, int line) => Padding(
            padding: EdgeInsets.only(bottom: line == lines - 1 ? 0 : lineGap),
            child: SizedBox(
              height: height,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  for (int i = line * columns; i < (line + 1) * columns; i++) ...<Widget>[
                    if (i > line * columns) const SizedBox(width: deskCardGap),
                    SizedBox(
                      width: card,
                      child: i < count ? itemBuilder(context, i, card) : null,
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// A group of rows on a desk page: a small label in capitals, then a white box with rounded corners holding the
/// rows, and an optional quiet sentence under it. It is the phone's grouped panel (grouped_panel.dart) drawn for a
/// mouse: the box CLIPS its rows, so a row that tints under the mouse follows the box's corners, and each row brings
/// its own side margin, so the tint reaches the box's edges. The box's outer margin and its label sit exactly where
/// the phone panel's do, so the two can stand in one column.
class DeskGroup extends StatelessWidget {
  const DeskGroup({
    required this.children,
    this.label,
    this.trailing,
    this.note,
    this.dividers = true,
    this.dividerInset = AppSpace.s16,
    super.key,
  });

  /// The small capitals above the box. It is turned into capitals here.
  final String? label;

  /// Something at the right end of the label's line: the one thing the group is for ("Mark all as read").
  final Widget? trailing;

  /// The rows, top to bottom.
  final List<Widget> children;

  /// A quiet sentence under the box.
  final String? note;

  /// True (the default) draws a one-point line between rows, starting [dividerInset] from the box's left edge (past
  /// an icon, so the line starts under the words).
  final bool dividers;
  final double dividerInset;

  @override
  Widget build(BuildContext context) {
    final String? label = this.label;
    final Widget? trailing = this.trailing;
    final String? note = this.note;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.chromeInset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (label != null || trailing != null)
            Padding(
              padding: const EdgeInsets.only(left: AppSpace.s4, bottom: AppSpace.s8),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: label == null
                        ? const SizedBox.shrink()
                        : Semantics(header: true, child: Text(label.toUpperCase(), style: AppType.kicker)),
                  ),
                  if (trailing != null) ...<Widget>[const SizedBox(width: AppSpace.s12), trailing],
                ],
              ),
            ),
          ClipRSuperellipse(
            borderRadius: const BorderRadius.all(Radius.circular(AppRadius.panel)),
            child: ColoredBox(
              color: AppColors.surface,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  for (int i = 0; i < children.length; i++) ...<Widget>[
                    if (i > 0 && dividers)
                      Padding(
                        padding: EdgeInsets.only(left: dividerInset),
                        child: const SizedBox(height: 1, child: ColoredBox(color: AppColors.separator)),
                      ),
                    children[i],
                  ],
                ],
              ),
            ),
          ),
          if (note != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.s4, AppSpace.s8, AppSpace.s4, 0),
              child: Text(note, style: AppType.footnote),
            ),
        ],
      ),
    );
  }
}

/// One row of a [DeskGroup]. With [onTap] the whole row is one target: it takes the pointing hand, tints under the
/// mouse, can be reached with Tab and pressed with Enter or Space, and shows the keyboard's outline just INSIDE its
/// edges (the box clips anything drawn outside them). Without [onTap] it is the same row, only read.
///
/// [builder] is for a row that draws something more while the mouse is on it (a chat's Pin and Delete): it is told
/// the row's state. Otherwise hand in [child].
class DeskGroupRow extends StatelessWidget {
  const DeskGroupRow({
    this.onTap,
    this.child,
    this.builder,
    this.semantics,
    this.selected,
    this.ground,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s12),
    this.minHeight = AppCards.formRow,
    super.key,
  }) : assert((child == null) != (builder == null), 'a row has a child or a builder, not both');

  final VoidCallback? onTap;
  final Widget? child;
  final Widget Function(BuildContext context, DeskStates states)? builder;

  /// What a screen reader says. When given, the words drawn inside are not read a second time.
  final String? semantics;

  /// For a choice among several (the open chat, the spot in force): whether this row is the chosen one.
  final bool? selected;

  /// The row's own colour while the mouse is elsewhere (the open chat's pale blue). Null = the box's white.
  final Color? ground;
  final EdgeInsetsGeometry padding;
  final double minHeight;

  Widget _row(BuildContext context, DeskStates s) => Container(
        constraints: BoxConstraints(minHeight: minHeight),
        padding: padding,
        color: s.pressed ? AppColors.surfaceSunken : (s.hovered ? AppColors.rowHover : ground),
        // The keyboard's place: an outline inside the row's edges.
        foregroundDecoration: s.focused
            ? BoxDecoration(border: Border.all(color: AppColors.brandBlueBright, width: AppDesk.focusRing))
            : null,
        child: builder?.call(context, s) ?? child,
      );

  @override
  Widget build(BuildContext context) {
    if (onTap == null) {
      const DeskStates still = DeskStates(enabled: false, hovered: false, focused: false, pressed: false);
      final Widget row = _row(context, still);
      return semantics == null ? row : Semantics(label: semantics, excludeSemantics: true, child: row);
    }
    return DeskPressable(
      onTap: onTap,
      semantics: semantics,
      selected: selected,
      // The pressable's own outline is drawn outside its edges, where the box would cut it: the row draws its own.
      ringColour: AppColors.transparent,
      builder: _row,
    );
  }
}
