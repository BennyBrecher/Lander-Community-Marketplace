// The frame of a dashboard's DESKTOP layout: the rail down the left and the page beside it.
//
//   ┌────────────┬───────────────────────────────────────────────────────────┐
//   │ LCM        │  one page at a time, with its own header                  │
//   │ the        │                                                           │
//   │ dashboard's│                                                           │
//   │ name       │                                                           │
//   │ who is     │                                                           │
//   │ looking    │                                                           │
//   │ its pages  │                                                           │
//   │ ...        │                                                           │
//   │ Back       │                                                           │
//   └────────────┴───────────────────────────────────────────────────────────┘
//
// - THE RAIL, fixed down the left: the product and the dashboard's name, who is looking, and the pages (in groups,
//   when a dashboard has many). At its foot, the links that leave the dashboard. From [AppDesk.railWideFrom] wide it
//   shows its words; in a narrower window it is icons only (each with its name in a tooltip), so tables keep the room.
// - THE PAGE, beside it: one at a time (a [DeskPage] from dashboard_desktop_parts.dart).
//
// Nothing here knows which dashboard it frames: the staff and developer dashboards (features/admin) and a student's
// business dashboard (features/businesses) each hand in their own name, pages and links.
import 'dart:ui' show ViewFocusDirection, ViewFocusEvent, ViewFocusState;

import 'package:flutter/widgets.dart';

import '../../theme/app_tokens.dart';
import '../brand_logo.dart';
import 'dashboard_desktop_parts.dart';
import 'dashboard_layout.dart';
import 'dashboard_parts.dart';

/// One line of the rail, described by the dashboard it belongs to: a page, or a link at the rail's foot.
@immutable
class DeskRailEntry {
  const DeskRailEntry({
    required this.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.group,
    this.count,
    this.countKey,
  });

  final Key key;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  /// True for the page that is showing.
  final bool selected;

  /// The small heading this page sits under, or null for one that stands alone.
  final String? group;

  /// A number shown beside the words (services waiting for review, chats waiting for a reply). Null or 0 shows
  /// nothing. [countKey] is the key of that number's tag, for tests.
  final int? count;
  final Key? countKey;
}

/// [logo] with its name in a tooltip to the right of the icon-only rail; the wide rail shows words, so none there.
Widget _railTip(bool wide, String name, Widget logo) =>
    wide ? logo : RailTip(message: name, railWidth: AppDesk.railNarrow, child: logo);

/// The rail. [pages] are the dashboard's pages, top to bottom; [links] sit at its foot and leave the dashboard.
/// [who] says who is looking, under the name, while the rail shows its words.
class DeskRail extends StatelessWidget {
  const DeskRail({
    required this.title,
    required this.wide,
    required this.pages,
    required this.links,
    this.who,
    this.onLogo,
    this.logoName = 'Home',
    super.key = const Key('dash-rail'),
  });

  /// What pressing the logo does, or null for a logo that is only a picture.
  final VoidCallback? onLogo;

  /// Where the logo goes, as its tooltip names it: "Home", or for college staff "Review queue".
  final String logoName;

  /// What a screen reader says for the logo: "LCM, go to Home", "LCM, go to the Review queue".
  String get logoSaid => 'LCM, go to ${logoName == 'Home' ? 'Home' : 'the $logoName'}';

  /// The dashboard's name: "Developer dashboard".
  final String title;

  /// True shows the words; false is icons only.
  final bool wide;
  final List<DeskRailEntry> pages;
  final List<DeskRailEntry> links;
  final Widget? who;

  @override
  Widget build(BuildContext context) {
    final Widget? who = this.who;
    final double side = wide ? AppSpace.s12 : (AppDesk.railNarrow - DeskRailItem.narrowWidth) / 2;
    return Container(
      width: wide ? AppDesk.railWide : AppDesk.railNarrow,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(right: BorderSide(color: AppColors.separator)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: EdgeInsets.fromLTRB(wide ? AppSpace.s24 : 0, AppSpace.s16, wide ? AppSpace.s16 : 0, AppSpace.s8),
            child: Column(
              crossAxisAlignment: wide ? CrossAxisAlignment.start : CrossAxisAlignment.center,
              children: <Widget>[
                // The owner's logo: the banner with its words, the arrow cycle alone when the rail is icons only.
                if (onLogo case final VoidCallback go?)
                  // Pressed, the logo goes Home (for staff, the dashboard's first page): the rail's first Tab stop.
                  FocusTraversalOrder(
                    order: const NumericFocusOrder(-1),
                    // The name shows to the right of the icon-only rail, as the student rail's does (round 4 R7); the
                    // wide rail shows the words (a tooltip covered the heading).
                    child: _railTip(wide, logoName, DeskPressable(
                      key: const Key('dash-rail-home'),
                      onTap: go,
                      // Spoken as what it is and where it goes ("LCM, go to Home"); its tooltip names the place.
                      semantics: logoSaid,
                      ringRadius: AppRadius.tag,
                      // A quiet hover, as the rail's lines have.
                      builder: (BuildContext context, DeskStates s) => DecoratedBox(
                        decoration: ShapeDecoration(
                          color: s.hovered || s.pressed ? AppColors.rowHover : AppColors.transparent,
                          shape: const RoundedSuperellipseBorder(
                            borderRadius: BorderRadius.all(Radius.circular(AppRadius.tag)),
                          ),
                        ),
                        child: BrandLogo(wide: wide, key: const Key('dash-rail-mark')),
                      ),
                    )),
                  )
                else
                  BrandLogo(wide: wide, key: const Key('dash-rail-mark')),
                if (wide)
                  Semantics(
                    header: true,
                    child: Text(title, key: const Key('dash-title'), style: AppType.subheadStrong),
                  ),
              ],
            ),
          ),
          if (who != null && wide)
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.s24, 0, AppSpace.s16, AppSpace.s8),
              child: who,
            ),
          Expanded(
            child: DeskScroll(
              // Little room under the last page: with fourteen of them the list has to end close to the foot.
              padding: EdgeInsets.fromLTRB(side, AppSpace.s4, side, AppSpace.s4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  for (int i = 0; i < pages.length; i++) ...<Widget>[
                    // A group's heading before its first page (a short line, when the rail is icons only).
                    if (pages[i].group != null && (i == 0 || pages[i - 1].group != pages[i].group))
                      wide
                          ? Padding(
                              padding: const EdgeInsets.fromLTRB(AppSpace.s12, AppSpace.s8, AppSpace.s12, AppSpace.s4),
                              child: Text(pages[i].group!.toUpperCase(), style: AppType.kicker),
                            )
                          : const Padding(
                              padding: EdgeInsets.symmetric(
                                vertical: AppSpace.s4 + AppSpace.s2,
                                horizontal: AppSpace.s12,
                              ),
                              child: SizedBox(height: 1, child: ColoredBox(color: AppColors.separator)),
                            ),
                    DeskRailItem(entry: pages[i], order: i, wide: wide),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 1, child: ColoredBox(color: AppColors.separator)),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: side, vertical: AppSpace.s8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (int i = 0; i < links.length; i++)
                  DeskRailItem(entry: links[i], order: pages.length + i, wide: wide, link: true),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One line of the rail: an icon and its words (the icon alone, with the words in a tooltip, when the rail is
/// narrow). The page showing is a solid Lander-blue pill, as the selected tab is in the app (spec 1: solid blue marks
/// where you are).
class DeskRailItem extends StatelessWidget {
  DeskRailItem({required this.entry, required this.order, required this.wide, this.link = false})
    : super(key: entry.key);

  final DeskRailEntry entry;

  /// Where this item comes when Tab goes down the rail: 0 first.
  final int order;
  final bool wide;

  /// True for the ones at the rail's foot, which leave the dashboard: drawn as links, in the bright blue.
  final bool link;

  static const double narrowWidth = 48;

  @override
  Widget build(BuildContext context) {
    final bool selected = entry.selected && !link;
    final String label = entry.label;
    final int waiting = entry.count ?? 0;
    final String said = waiting > 0 ? '$label, $waiting waiting' : label;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: FocusTraversalOrder(
        order: NumericFocusOrder(order.toDouble()),
        child: DeskPressable(
          onTap: entry.onTap,
          semantics: said,
          selected: link ? null : selected,
          tooltip: wide ? null : said,
          ringRadius: AppRadius.thumb,
          builder: (BuildContext context, DeskStates s) {
            final Color words = selected ? AppColors.white : (link ? AppColors.brandBlueBright : AppColors.ink);
            final Color drawn = selected
                ? AppColors.white
                : (link ? AppColors.brandBlueBright : AppColors.inkSecondary);
            final Widget picture = Icon(entry.icon, size: AppMetrics.discIcon, color: drawn);
            final Widget? badge = waiting > 0
                ? DashChip('$waiting', key: entry.countKey, tone: DashTone.waiting)
                : null;
            return Container(
              constraints: const BoxConstraints(minHeight: AppDesk.navItem),
              padding: EdgeInsets.symmetric(horizontal: wide ? AppSpace.s12 : 0, vertical: AppSpace.s4),
              decoration: ShapeDecoration(
                color: selected
                    ? AppColors.brandBlue
                    : (s.pressed ? AppColors.surfaceSunken : (s.hovered ? AppColors.quietFill : AppColors.transparent)),
                shape: const RoundedSuperellipseBorder(
                  borderRadius: BorderRadius.all(Radius.circular(AppRadius.thumb)),
                ),
              ),
              child: wide
                  ? Row(
                      children: <Widget>[
                        picture,
                        const SizedBox(width: AppSpace.s12),
                        Expanded(
                          child: Text(
                            label,
                            // The links at the foot are set smaller, so the longer one keeps to one line.
                            style:
                                (link ? AppType.footnoteStrong : (selected ? AppType.subheadStrong : AppType.subhead))
                                    .copyWith(color: words),
                          ),
                        ),
                        ?badge,
                      ],
                    )
                  // Narrow: the icon in the middle, and the count as a small tag at its corner, ringed in the rail's
                  // white (as the tab bar's count is) and set a little further out past the pill's right edge, so on
                  // the selected pill it sits over the corner on a white edge of its own instead of biting into the
                  // blue. It goes no higher than before: the line above is just 2 points away.
                  : Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.center,
                      children: <Widget>[
                        picture,
                        if (badge != null)
                          Positioned(
                            top: -AppSpace.s8,
                            right: -AppSpace.s8,
                            child: DecoratedBox(
                              key: const Key('dash-rail-count-ring'),
                              decoration: const ShapeDecoration(
                                color: AppColors.surface,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.all(
                                    Radius.circular(AppRadius.tag + AppCards.countBadgeRing),
                                  ),
                                ),
                              ),
                              child: Padding(padding: const EdgeInsets.all(AppCards.countBadgeRing), child: badge),
                            ),
                          ),
                      ],
                    ),
            );
          },
        ),
      ),
    );
  }
}

/// The desktop layout's frame: [rail] at the left and [page] beside it, on the page colour, with everything inside
/// drawing itself for a mouse ([DashDesktop]). [top] goes across the top of the page (who is looking, when the rail
/// is down to icons).
class DeskShell extends StatefulWidget {
  const DeskShell({required this.rail, required this.page, this.top, super.key});

  final Widget rail;
  final Widget page;
  final Widget? top;

  /// What stands in for the page while there is none to show ("Checking…", "could not load", "not for you"): in the
  /// middle of the page, at a width its words read well at.
  static Widget instead(Widget? child) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpace.s32),
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 600), child: child),
    ),
  );

  @override
  State<DeskShell> createState() => _DeskShellState();
}

class _DeskShellState extends State<DeskShell> with WidgetsBindingObserver {
  /// Holds the rail's lines, so a Tab that comes into the page can be sent to the first of them.
  final FocusNode _rail = FocusNode(debugLabel: 'dashboard rail', canRequestFocus: false, skipTraversal: true);

  /// True while no page or dialog is over this one.
  bool _inFront = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _rail.dispose();
    super.dispose();
  }

  /// Tab came INTO the page in the browser (from the address bar, or after a tooltip took the browser's focus while a
  /// screen reader is on): Flutter puts the keyboard on the page as a whole, where nothing shows, and the press seemed
  /// to do nothing. It goes to the rail's first stop, as on the students' rail (core/router/student_frame.dart).
  @override
  void didChangeViewFocus(ViewFocusEvent event) {
    if (!mounted || !_inFront) return;
    if (event.state != ViewFocusState.focused || event.direction != ViewFocusDirection.forward) return;
    firstRailStop(_rail)?.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    _inFront = ModalRoute.isCurrentOf(context) ?? true;
    final Widget? top = widget.top;
    return DashDesktop(
      child: ColoredBox(
        color: AppColors.canvas,
        child: SafeArea(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Tab goes through the rail first, then through the page: each is a group of its own. Inside the rail it
              // goes top to bottom in the order the items are listed, whatever is scrolled where.
              FocusTraversalGroup(
                policy: OrderedTraversalPolicy(),
                // Only for finding the rail's lines: a screen reader must not hear the rail as one thing.
                child: Focus(focusNode: _rail, includeSemantics: false, child: widget.rail),
              ),
              Expanded(
                child: FocusTraversalGroup(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      if (top != null)
                        Builder(
                          builder: (BuildContext context) => Padding(
                            padding: EdgeInsets.fromLTRB(deskGutter(context), AppSpace.s12, deskGutter(context), 0),
                            child: top,
                          ),
                        ),
                      Expanded(child: widget.page),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
