// The frame a TAB screen (Services, Bounties, Home, Chats, Bookmarks) puts its content in. It answers the three questions every tab
// screen would otherwise have to work out alone: where does my content start, where does it end, and where does
// my second row of controls go?
//
// The shell (core/router/app_shell.dart) draws the header row and the tab bar. This frame leaves room for them,
// so nothing a screen draws starts hidden under the glass and the last item can always scroll clear of the tab
// bar. It also lays the soft backing (chrome_backing.dart) between the page and the glass: over the content,
// under the second row, so the content fades into the page before it reaches the header, the second row or the
// tab bar, while the second row's own glass stays crisp on top of it.
//
// Inside the students' laptop frame (a laptop-width window, beside the rail: core/router/student_frame.dart) there is
// no header and no tab bar to leave room for. The same page is drawn as a desk page (student_desk.dart): the tab's
// name on a bar at the top of the room, the second row under it, and the same slivers below, no wider than
// [AppDesk.maxContent]. A screen laid out for the laptop hands in its own bar ([TabPage.deskMiddle],
// [TabPage.deskActions], [TabPage.deskUnder]); one that is not yet keeps its second row, at a width it reads well at.
import 'package:flutter/widgets.dart';

import '../glass/glass.dart';
import '../glass/lcm_glass.dart';
import '../theme/app_tokens.dart';
import 'browser_edges.dart';
import 'chrome_backing.dart';
import 'student_desk.dart';

/// What lies under the top and bottom edges of a page whose ground changes as it scrolls (Services: the wall
/// above the board, then the cork), and how wide the solid side columns are. Null = the page colour.
typedef BackingGrounds = ({Color? top, Color? bottom, double edges});

/// Tells the tabs' pages how far the tab bar floats above the bottom of the screen, so the room they leave for it
/// moves with it. The shell puts it round them when it draws the bar; with none, the gap is the usual one.
class TabBarGap extends InheritedWidget {
  const TabBarGap({required this.gap, required super.child, super.key});

  final double gap;

  /// How far up from the bottom of the screen the tab bar reaches ([AppMetrics.tabBarReach], at the usual gap).
  static double reachOf(BuildContext context) =>
      AppMetrics.tabBarHeight +
      (context.dependOnInheritedWidgetOfExactType<TabBarGap>()?.gap ?? AppMetrics.tabBarBottomGap);

  @override
  bool updateShouldNotify(TabBarGap oldWidget) => oldWidget.gap != gap;
}

class TabPage extends StatelessWidget {
  const TabPage({
    required this.slivers,
    this.secondRow,
    this.scheme = GlassScheme.light,
    this.controller,
    this.groundsAt,
    this.deskMiddle,
    this.deskActions = const <Widget>[],
    this.deskUnder,
    this.deskInset = true,
    super.key,
  });

  /// In the students' laptop frame only: the page's own controls on the bar, after the tab's name (Home's search
  /// box), and what the page is for at the bar's right end ("Post a listing").
  final Widget? deskMiddle;
  final List<Widget> deskActions;

  /// In the students' laptop frame only: the line under the bar, in place of [secondRow].
  final Widget? deskUnder;

  /// In the students' laptop frame only: false when the slivers are laid out for the laptop and bring no phone
  /// margin of their own (see [StudentDeskPage.inset]).
  final bool deskInset;

  /// The page's content, as "slivers": pieces of a scrolling area (a list, a grid, a single box). Wrap an
  /// ordinary widget in `SliverToBoxAdapter` to use it here.
  final List<Widget> slivers;

  /// The row of controls under the header: Home's search row (controls 48 tall) or Services' filter strip (44 tall,
  /// chips 36). The row is 64 tall: 6 above, 48 of room for the controls, 10 below. Leave it out (Saved) and the
  /// content starts higher.
  final Widget? secondRow;

  /// Which room this page is in. Its glass follows it.
  final GlassScheme scheme;

  final ScrollController? controller;

  /// For a page whose ground changes as it scrolls: what is under the backing's two edges when the page is
  /// scrolled [offset] points down with [remaining] points still to go. Needs [controller]. Null = the page
  /// colour everywhere.
  final BackingGrounds Function(double offset, double remaining)? groundsAt;

  /// Where the lowest header control ends, measured from the top of the screen: the bottom of the header row
  /// (114 on the reference phone), or of the second row's controls (168) when there is one.
  static double chromeBottom(BuildContext context, {required bool hasSecondRow}) =>
      MediaQuery.paddingOf(context).top +
      AppMetrics.headerHeight +
      (hasSecondRow ? AppMetrics.secondRowTopGap + AppMetrics.controlSize : 0);

  /// Where content starts, measured from the top of the screen: just past the soft edge under the lowest
  /// control. On the reference phone that is 192, or 138 with no second row, so at rest nothing is dimmed.
  static double contentTop(BuildContext context, {required bool hasSecondRow}) =>
      chromeBottom(context, hasSecondRow: hasSecondRow) + AppMetrics.chromeFade;

  /// How much empty room to leave after the last item, so it can scroll fully clear of the tab bar AND of the
  /// soft edge above it: 142 on the reference phone.
  static double contentBottom(BuildContext context) =>
      MediaQuery.paddingOf(context).bottom + TabBarGap.reachOf(context) + AppMetrics.chromeFade;

  @override
  Widget build(BuildContext context) {
    if (StudentDesk.of(context)) {
      final Widget? row = secondRow;
      return StudentDeskPage(
        title: DeskTabTitle.of(context),
        middle: deskMiddle,
        actions: deskActions,
        // A second row not yet laid out for the laptop is a strip of glass made for a phone's width: it keeps to a
        // width it reads well at, at the start of the line.
        under: deskUnder ??
            (row == null
                ? null
                : Align(
                    alignment: Alignment.centerLeft,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: AppDesk.readingWidth),
                      child: SizedBox(
                        height: AppMetrics.controlSize,
                        child: GlassSchemeScope(scheme: scheme, child: row),
                      ),
                    ),
                  )),
        slivers: slivers,
        inset: deskInset,
        scheme: scheme,
        controller: controller,
      );
    }
    final double safeTop = MediaQuery.paddingOf(context).top;
    return GlassSchemeScope(
      scheme: scheme,
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: CustomScrollView(
              controller: controller,
              slivers: <Widget>[
                SliverPadding(padding: EdgeInsets.only(top: contentTop(context, hasSecondRow: secondRow != null))),
                ...slivers,
                SliverPadding(padding: EdgeInsets.only(bottom: contentBottom(context))),
              ],
            ),
          ),
          // Above the content, below the second row: the content fades into the page before it reaches any control.
          Positioned.fill(
            child: _Backing(
              controller: controller,
              groundsAt: groundsAt,
              topCover: chromeBottom(context, hasSecondRow: secondRow != null),
              boardAmount: scheme == GlassScheme.board ? 1 : 0,
            ),
          ),
          if (secondRow != null)
            Positioned(
              top: safeTop + AppMetrics.headerHeight,
              left: 0,
              right: 0,
              height: AppMetrics.secondRowHeight,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.chromeInset,
                  AppMetrics.secondRowTopGap,
                  AppSpace.chromeInset,
                  AppMetrics.secondRowBottomGap,
                ),
                // "Isolated" tells each piece of glass in the row to bend the page by itself, in front of the
                // scrolling content, and not to merge into the page's own glass layer behind it.
                child: GlassIsolationScope(isolated: true, child: secondRow!),
              ),
            ),
        ],
      ),
    );
  }
}

/// A page's single message when it has nothing to show (an empty state), placed halfway between the header's soft
/// edge and the tab bar's. Use it as the only sliver of a [TabPage].
///
/// The box fills exactly the screen's height left between TabPage's room at the top and its room at the bottom,
/// so an empty page has nothing to scroll. TabPage's bottom room is the tab bar and its soft edge PLUS the phone's
/// bottom safe area (34 on this phone), although the bar floats over that area; so the box ends that much above
/// the tab bar's soft edge. Padding the box's top by the same amount puts the middle of what is left exactly
/// halfway between header and tab bar. If large text makes [child] taller than the box, the page grows and
/// scrolls instead of cutting it off. (Worked out for Saved in review round 3, where the group sat 50 points low.)
class TabPageCentre extends StatelessWidget {
  const TabPageCentre({required this.child, this.hasSecondRow = false, super.key});

  final Widget child;

  /// True when the page has a second row of controls (Bookmarks' Items | Services switch), so its content starts
  /// lower and the middle moves down with it.
  final bool hasSecondRow;

  @override
  Widget build(BuildContext context) {
    // In the students' laptop frame the message sits in the middle of the room the bar leaves.
    // With the rail hidden that room ends above the glass tab bar (2026-12-21: at 1024 by 640 the button of an empty
    // Bookmarks page faded out behind the bar's edge).
    if (StudentDesk.of(context)) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Padding(
          padding: EdgeInsets.only(bottom: DeskFloatingBar.of(context)?.bottomRoom ?? 0),
          child: Center(child: child),
        ),
      );
    }
    final double top = TabPage.contentTop(context, hasSecondRow: hasSecondRow);
    final double bottomRoom = TabPage.contentBottom(context);
    final double box = MediaQuery.sizeOf(context).height - top - bottomRoom;
    return SliverToBoxAdapter(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: box),
        child: Padding(
          padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).bottom),
          child: Center(child: child),
        ),
      ),
    );
  }
}

/// The page's soft backing. When the page's ground changes as it scrolls, it follows the scroll position, and
/// redraws only when what is under an edge actually changes (not on every frame of a scroll).
class _Backing extends StatefulWidget {
  const _Backing({
    required this.controller,
    required this.groundsAt,
    required this.topCover,
    required this.boardAmount,
  });

  final ScrollController? controller;
  final BackingGrounds Function(double offset, double remaining)? groundsAt;
  final double topCover;
  final double boardAmount;

  @override
  State<_Backing> createState() => _BackingState();
}

class _BackingState extends State<_Backing> {
  BackingGrounds? _grounds;

  @override
  void initState() {
    super.initState();
    widget.controller?.addListener(_update);
    // The scroll position exists only after the first layout, so the first reading waits for it.
    WidgetsBinding.instance.addPostFrameCallback((_) => _update());
  }

  @override
  void didUpdateWidget(_Backing old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller?.removeListener(_update);
      widget.controller?.addListener(_update);
    }
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_update);
    super.dispose();
  }

  void _update() {
    final BackingGrounds Function(double offset, double remaining)? at = widget.groundsAt;
    final ScrollController? controller = widget.controller;
    if (!mounted || at == null || controller == null || !controller.hasClients) return;
    final ScrollPosition position = controller.position;
    if (!position.hasContentDimensions) return;
    final BackingGrounds next = at(position.pixels, position.maxScrollExtent - position.pixels);
    // A record compares field by field, so this is true only when a colour or the columns really changed.
    if (next != _grounds) setState(() => _grounds = next);
  }

  @override
  Widget build(BuildContext context) {
    final BackingGrounds? grounds = _grounds ?? widget.groundsAt?.call(0, double.infinity);
    // The backing is solid at both edges of the screen, so its colours are the page's first and last rows.
    return BrowserEdges(
      top: grounds?.top ?? ChromeBacking.topPageColour(widget.boardAmount),
      bottom: grounds?.bottom ?? ChromeBacking.bottomPageColour(widget.boardAmount),
      child: ChromeBacking(
        topCover: widget.topCover,
        bottomCover: TabBarGap.reachOf(context),
        boardAmount: widget.boardAmount,
        topGround: grounds?.top,
        bottomGround: grounds?.bottom,
        edges: grounds?.edges ?? 0,
      ),
    );
  }
}
