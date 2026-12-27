// The two bars of the shell, as glass: the header row across the top and the floating tab bar at the bottom.
//
// Neither is a solid strip. The header is three separate pieces of glass (a round button, a title pill, a round
// button) with the page showing between them; the tab bar is one floating pill. Content scrolls under both.
// Each has a solid fallback of the same size for when glass must not be see-through.
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/scheduler.dart' show Ticker;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/app_tokens.dart';
import '../widgets/count_badge.dart';
import '../widgets/whole_word_text.dart';
import 'glass.dart';
import 'lcm_glass.dart';

/// The header row: [leading] on the left, the page's [title] in a glass pill in the middle, [trailing] on the
/// right. 52 points tall, starting just under the phone's clock (spec 4.0).
///
/// `PreferredSizeWidget` means "a widget that can say how tall it wants to be before it is built"; the page frame
/// needs that to know how much room the header takes.
class LcmGlassHeader extends StatelessWidget implements PreferredSizeWidget {
  const LcmGlassHeader({
    required this.title,
    this.leading,
    this.trailing,
    this.boardAmount = 0,
    this.onTitleLongPress,
    super.key,
  });

  final String title;
  final Widget? leading;
  final Widget? trailing;

  /// 0 = light glass, 1 = board glass (see [LcmGlassSurface.boardAmount]).
  final double boardAmount;

  /// Debug builds only: holding the title opens the glass lab.
  final VoidCallback? onTitleLongPress;

  @override
  Size get preferredSize => const Size.fromHeight(AppMetrics.headerHeight);

  @override
  Widget build(BuildContext context) {
    final Widget pill = LcmTitlePill(title: title, boardAmount: boardAmount);
    return GlassAppBar(
      toolbarHeight: AppMetrics.headerHeight,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.chromeInset),
      leading: leading,
      title: onTitleLongPress == null ? pill : GestureDetector(onLongPress: onTitleLongPress, child: pill),
      actions: trailing == null ? null : <Widget>[trailing!],
    );
  }
}

/// The page title in its own glass pill. The whiteboard wrote "(HOME)" in brackets; the pill is those brackets.
///
/// It exists because a bare title floating over scrolling pictures was unreadable in the glass proof (spec R1).
class LcmTitlePill extends StatelessWidget {
  const LcmTitlePill({required this.title, this.boardAmount = 0, super.key});

  final String title;
  final double boardAmount;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: _build);

  /// True when the phone's text is set larger than usual.
  static bool _enlarged(BuildContext context) => MediaQuery.textScalerOf(context).scale(1) > 1;

  /// The room each side of the title inside the pill, and the widest the pill may be: the usual 20 points while the
  /// title has room for them in what the bar leaves it. Where it has not (a 375-wide phone leaves "Bounty Board" too
  /// little), or the text is set larger (where "New listing" came within 2 points of "Cancel"), the pill keeps
  /// [AppMetrics.titlePillButtonGap] from the buttons beside it and the sides are what is left, never under
  /// [AppMetrics.titlePillTightSidePadding]. A title that still does not fit is drawn a little smaller at the usual
  /// text size, so it stays whole; at a larger one it ends after a whole word instead ([_words]).
  ({double side, double widest}) _room(BuildContext context, BoxConstraints room) {
    if (!room.hasBoundedWidth) return (side: AppMetrics.titlePillSidePadding, widest: double.infinity);
    final TextPainter painter = TextPainter(
      text: TextSpan(text: title, style: DefaultTextStyle.of(context).style.merge(AppType.headline)),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: AppType.chromeMaxTextScale),
      maxLines: 1,
    )..layout();
    final double words = painter.width.ceilToDouble();
    painter.dispose();
    // The usual sides only where the gap to the buttons is left over too: on a 393-wide iPhone "Chat Archives" had room
    // for the one and not the other, and touched the bell (2026-12-22).
    if (!_enlarged(context) &&
        (room.maxWidth - words) / 2 >= AppMetrics.titlePillSidePadding + AppMetrics.titlePillButtonGap) {
      return (side: AppMetrics.titlePillSidePadding, widest: room.maxWidth);
    }
    final double widest = room.maxWidth - 2 * AppMetrics.titlePillButtonGap;
    final double spare = (widest - words) / 2;
    return (
      side: math.max(AppMetrics.titlePillTightSidePadding, math.min(AppMetrics.titlePillSidePadding, spare)),
      widest: widest,
    );
  }

  /// The title's words in [ink]: whole and, in the rare room too narrow for them, a little smaller; at a larger text
  /// size ended after a whole word ("New…") rather than drawn smaller than the student asked for.
  Widget _words(BuildContext context, Color ink) {
    final TextStyle style = AppType.headline.copyWith(color: ink);
    if (_enlarged(context)) return WholeWordText(title, key: ValueKey<String>(title), style: style, maxLines: 1);
    return FittedBox(
      key: ValueKey<String>(title),
      fit: BoxFit.scaleDown,
      child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
    );
  }

  Widget _build(BuildContext context, BoxConstraints room) {
    final Color ink = Color.lerp(lcmOnGlass(GlassScheme.light), lcmOnGlass(GlassScheme.board), boardAmount)!;
    final bool still = MediaQuery.disableAnimationsOf(context);
    final ({double side, double widest}) fit = _room(context, room);
    final Widget glass = LcmGlassSurface(
      key: const Key('title-pill'),
      tier: GlassTier.chrome,
      boardAmount: boardAmount,
      radius: lcmPillRadius,
      height: AppMetrics.titlePillHeight,
      padding: EdgeInsets.symmetric(horizontal: fit.side),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: AppMetrics.titlePillMinWidth - 2 * AppMetrics.titlePillSidePadding,
        ),
        child: Center(
          widthFactor: 1,
          // Text inside chrome stops growing at 130 % so a long title cannot push the buttons off the screen.
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: AppType.chromeMaxTextScale,
            child: AnimatedSwitcher(
              duration: still ? AppMotion.reduced : AppMotion.fade,
              switchInCurve: AppMotion.fadeCurve,
              switchOutCurve: AppMotion.fadeCurve,
              child: _words(context, ink),
            ),
          ),
        ),
      ),
    );
    final Widget pill = ConstrainedBox(constraints: BoxConstraints(maxWidth: fit.widest), child: glass);
    // A longer title needs a wider pill. AnimatedSize glides the width there; with the iPhone's Reduce Motion
    // on, the pill simply is its new width.
    if (still) return pill;
    return AnimatedSize(duration: AppMotion.move, curve: AppMotion.moveCurve, child: pill);
  }
}

/// One entry in the tab bar.
@immutable
class LcmTab {
  const LcmTab({
    required this.name,
    required this.label,
    required this.icon,
    required this.activeIcon,
    this.badge = 0,
  });

  /// What the tab is called in its keys ("tab-bounties"), which stays when its word changes.
  final String name;
  final String label;

  /// The outline icon, shown while the tab is not selected.
  final IconData icon;

  /// The filled icon, shown while it is. Selected = a pill AND a filled icon, so colour is never the only signal.
  final IconData activeIcon;

  /// A count drawn on the icon's corner (unread messages on Chats, SRS slice 4); 0 draws none.
  final int badge;

  /// What VoiceOver says for the tab: its name, and the count in words when there is one ("Chats, 2 unread").
  String get spokenLabel => badge > 0 ? '$label, $badge unread' : label;
}

/// The font size (before the phone's text-size setting multiplies it) the tab labels share, so that the WIDEST label,
/// [widestScaled] points wide at the current text size, fits in [room] points.
///
/// While it fits, labels keep the size they were measured at ([from]; the normal 11 unless said). When it would not
/// ("Looking For" on every phone, or at a large text size), all labels get the
/// same smaller size, so no single label shrinks alone and no two run into each other; but never so small that a
/// label ends up under [AppType.tabLabelSmallest] points on the screen ([textScale] is how much the phone's setting
/// enlarges text; 1.3 means 130 %). A plain function, so a test can check it with the iPhone font's real widths.
///
/// (Until 2026-12-16 the floor was the normal 11 itself, so on a phone narrower than the reference one the labels
/// stayed at 11 and "Bookmarks" did not fit: the glass package squeezed that one tab, icon and all, until the word
/// ran from edge to edge of its fifth, into the bar's round end on Home and into its pill's edge when selected.)
double tabLabelFontSize({
  required double widestScaled,
  required double room,
  required double textScale,
  double? from,
}) {
  final double base = AppType.tabLabel.fontSize!;
  final double measuredAt = from ?? base;
  if (widestScaled <= room) return measuredAt;
  final double fitted = measuredAt * room / widestScaled;
  final double smallest = AppType.tabLabelSmallest / textScale;
  final double floor = smallest < base ? smallest : base;
  return fitted < floor ? floor : fitted;
}

/// How close to its room the widest tab label is fitted: a hundredth of a point, a thirtieth of the phone's pixel.
const double tabLabelFitWithin = 0.01;

/// The size the tab labels share (as [AppType.tabLabel]'s size is given: before the phone's text-size setting
/// multiplies it), and how wide the widest of them is then drawn. [widestAt] is the widest label's width at a size
/// ON THE SCREEN; [textScale] is how much the phone's setting enlarges the bar's text (1.3 at most).
///
/// WHERE THE SETTING'S WHOLE STEP FITS (11 points times [textScale] is no wider than [room]: a wide window), the
/// labels simply follow the setting.
///
/// WHERE IT DOES NOT (every phone), they are drawn as at the normal setting, at the largest size up to the normal 11
/// that fits. So a larger text setting changes nothing on a phone's bar. (Enlarging them by whatever part of a step
/// fits was tried: on the 440-wide phone that is 2 %, and the simulator then drew the labels a whole point LOWER,
/// most likely because the height of the letters is rounded to whole points, which pushed the foot of the "B" of the
/// selected "Bookmarks" out of the shape it is lit in. 2026-12-16.)
///
/// [tabLabelFontSize] works a smaller size out by one proportion; here the answer is MEASURED and corrected, because
/// the iPhone's font is not drawn in proportion. For its size it is a little wider the smaller it is: on the Mac
/// "Bookmarks" measures 61.2 at 11 points and 51.1 at 9, where the proportion says 50.1. Each round brings the width
/// about ten times closer; it stops once the label is within a hundredth of a point of its room, which takes three
/// or four. The size is then taken DOWN to a whole tenth of a point (9.19 becomes 9.1): nothing a reader can see,
/// and a hair of room one way or the other cannot change it.
({double size, double widest}) fitTabLabels({
  required double room,
  required double textScale,
  required double Function(double onScreen) widestAt,
}) {
  final double base = AppType.tabLabel.fontSize!;
  final double full = base * textScale;
  final double atFull = widestAt(full);
  if (atFull <= room) return (size: base, widest: atFull);

  // From the normal size (or the setting's own, when the setting makes text smaller), down to what fits.
  final double start = full < base ? full : base;
  double onScreen = start;
  double widest = start == full ? atFull : widestAt(start);
  for (int round = 0; round < 8 && widest > room + tabLabelFitWithin; round++) {
    final double next = tabLabelFontSize(widestScaled: widest, room: room, textScale: 1, from: onScreen);
    // At the floor the labels stop shrinking, and the room around them shrinks instead.
    if (next >= onScreen) break;
    onScreen = next;
    widest = widestAt(onScreen);
  }
  if (onScreen < start) {
    // (The millionth is for a size a hair under a whole tenth, as sums with tenths often are.)
    final double tenth = (onScreen * 10 + 1e-6).floorToDouble() / 10;
    if (tenth < onScreen && tenth >= AppType.tabLabelSmallest) {
      onScreen = tenth;
      widest = widestAt(onScreen);
    }
  }
  return (size: onScreen / textScale, widest: widest);
}

/// How far each label of a NARROWED bar is drawn from the middle of its own fifth, so that none touches the selected
/// tab's pill and the outer two stay clear of the bar's round ends. [widths] are the labels' drawn widths, left to
/// right, in a bar [barWidth] wide; [selected] is the selected tab's place (the middle one, Home, when not given; since
/// 2026-12-23 the Post button also narrows the bar on Services and Looking For), and its label stays in the middle of its
/// pill. That pill is [pillExtra] wider on each side than the package's ([narrowPillExtra]).
///
/// WHY (2026-12-21): the glass package cuts its bar into equal tabs and fills a whole one with the pill, so it cannot
/// give "Looking For" more room than "Home". With every label in the middle of an equal slot, "Looking For" ended
/// exactly where Home's pill began, on both iPhones ("Looking For|Home"). But there is room: "Services" and "Chats"
/// are short. So on each side of the pill the labels are set one after the other with the air shared out between
/// them: the end of the bar, the labels, the pill. The end keeps at least [endAir].
///
/// Tapping is not moved: each tab still answers on its own fifth, and every label stays over its own.
List<double> tabLabelShifts({
  required double barWidth,
  required List<double> widths,
  required double endAir,
  int? selected,
  double pillExtra = 0,
}) {
  final int count = widths.length;
  final List<double> shifts = List<double>.filled(count, 0);
  if (count < 3 || count.isEven) return shifts;
  final int lit = selected ?? count ~/ 2;
  final double fifth = barWidth / count;
  // The package's pill. (The solid bar's is narrower on Home, and the same on the others.)
  final double pill = narrowPillWidth(barWidth, count);
  shifts[lit] = glassPillShift(index: lit, count: count);

  /// The labels [of] one side, from the bar's end inward to the pill.
  void share(List<int> of, {required bool fromLeft}) {
    if (of.isEmpty) return;
    final double side = AppMetrics.tabPillInset + pill * of.length - pillExtra;
    final double air = side - of.fold<double>(0, (double sum, int i) => sum + widths[i]);
    final double end = math.max(endAir, air / (of.length + 1));
    final double between = (air - end) / of.length;
    double at = end;
    for (final int i in of) {
      final double centre = at + widths[i] / 2;
      shifts[i] = (fromLeft ? centre : barWidth - centre) - fifth * (i + 0.5);
      at += widths[i] + between;
    }
  }

  share(<int>[for (int i = 0; i < lit; i++) i], fromLeft: true);
  share(<int>[for (int i = count - 1; i > lit; i--) i], fromLeft: false);
  return shifts;
}

/// How wide the glass package's pill is in a bar [barWidth] wide with [count] tabs: one of that many equal pieces of the bar
/// less 4 at each end.
double narrowPillWidth(double barWidth, int count) => (barWidth - 2 * AppMetrics.tabPillInset) / count;

/// How much wider, on each side, the selected tab's pill has to be there than the package's, for a label [label] wide to
/// keep [AppMetrics.tabLabelPillAir] inside it: nothing for a short word, some 4 points for "Looking For" (2026-12-23).
double narrowPillExtra(double barWidth, int count, double label) =>
    math.max(0, (label + 2 * AppMetrics.tabLabelPillAir - narrowPillWidth(barWidth, count)) / 2);

/// How far the middle of the glass package's pill is from the middle of tab [index]'s fifth of the bar. The package
/// lays its pill out in the bar less 4 at each end and its tabs in the whole bar, so the first tab's pill is 3.2
/// points right of its fifth's middle and the last one's as far left: "Services" and "Bookmarks" stood off-centre in
/// their own pills (2026-12-22). The labels are drawn over the pills' places, whichever tab is selected, so none moves
/// when a tab is.
double glassPillShift({required int index, required int count}) =>
    AppMetrics.tabPillInset * (1 - (2 * index + 1) / count);

/// The floating glass tab bar: one pill, 64 tall, 20 in from each side and 20 above the bottom of the screen.
class LcmGlassTabBar extends ConsumerWidget implements PreferredSizeWidget {
  const LcmGlassTabBar({
    required this.tabs,
    required this.selectedIndex,
    required this.onTabSelected,
    this.boardAmount = 0,
    this.labelRoom,
    this.bottomGap = AppMetrics.tabBarBottomGap,
    super.key,
  });

  final List<LcmTab> tabs;
  final int selectedIndex;
  final ValueChanged<int> onTabSelected;
  final double boardAmount;

  /// The widest a label may be drawn, in points (the shell works it out from the two places a label is tight:
  /// inside the selected tab's pill, and on Home beside the Post button). Null = no limit: labels keep their normal
  /// size.
  final double? labelRoom;

  /// How far the pill floats above the bottom of the screen. The room above the pill is always
  /// [AppMetrics.tabBarBottomGap].
  final double bottomGap;

  /// The style the labels share right now ([AppType.tabLabel], at the size [fitTabLabels] picks), and how wide each of
  /// them is drawn in it.
  ({TextStyle style, List<double> widths}) _labels(BuildContext context) {
    final double base = AppType.tabLabel.fontSize!;
    // The same text-size cap the bar itself uses (below), so the measurement matches what is drawn. `textScale` is
    // how much that enlarges a label: 1 at the normal setting, 1.3 at most.
    final TextScaler scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: AppType.chromeMaxTextScale);
    final double textScale = scaler.scale(base) / base;
    // Measured in the font the screen really uses (the default style carries the iPhone's system font), at the
    // size the label has ON THE SCREEN, which is what the phone's font is drawn from.
    final TextStyle measured = DefaultTextStyle.of(context).style.merge(AppType.tabLabel);
    double widthOf(String label, double onScreen) {
      final TextPainter painter = TextPainter(
        text: TextSpan(text: label, style: measured.copyWith(fontSize: onScreen)),
        textDirection: TextDirection.ltr,
        textScaler: TextScaler.noScaling,
        maxLines: 1,
      )..layout();
      final double width = painter.width;
      painter.dispose();
      return width;
    }

    // The longest label is the one measured again at each size tried.
    String longest = '';
    double widest = 0;
    for (final LcmTab tab in tabs) {
      final double width = widthOf(tab.label, base * textScale);
      if (width > widest) {
        widest = width;
        longest = tab.label;
      }
    }
    final double? room = labelRoom;
    List<double> widths(double onScreen) => <double>[for (final LcmTab tab in tabs) widthOf(tab.label, onScreen)];
    if (room == null) return (style: AppType.tabLabel, widths: widths(base * textScale));
    final ({double size, double widest}) fit = fitTabLabels(
      room: room,
      textScale: textScale,
      widestAt: (double onScreen) => widthOf(longest, onScreen),
    );
    return (style: AppType.tabLabel.copyWith(fontSize: fit.size), widths: widths(fit.size * textScale));
  }

  /// The pill plus the gap above and below it.
  @override
  Size get preferredSize => Size.fromHeight(AppMetrics.tabBarBottomGap + AppMetrics.tabBarHeight + bottomGap);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final GlassMode mode = ref.watch(glassModeProvider);

    // The school colours swap places as you change room (spec 4.0):
    //   light pages: a BLUE pill, the selected icon white, the others ink.
    //   the board:   a WHITE pill, the selected icon blue, the others white.
    final Color pill = Color.lerp(AppColors.brandBlue, AppColors.white, boardAmount)!;
    final Color selected = Color.lerp(AppColors.white, AppColors.brandBlue, boardAmount)!;
    final Color unselected = Color.lerp(AppColors.ink, AppColors.white, boardAmount)!;
    final ({TextStyle style, List<double> widths}) labels = _labels(context);
    final double screen = MediaQuery.sizeOf(context).width;

    // LayoutBuilder hands its builder the room the bar has at this moment, which shrinks and grows as the Post
    // button beside it comes and goes.
    Widget barAt(double place) => LayoutBuilder(
      builder: (BuildContext context, BoxConstraints room) {
        // At its full width every label sits in the middle of the pill that lights behind it. Narrowed, the labels
        // beside the selected tab are set clear of its pill and of the bar's round ends ([tabLabelShifts]). They glide
        // there with the bar, by as much of the way as the button beside it has come in.
        final double narrowed = ((screen - room.maxWidth) / (AppCards.postButton + AppCards.postButtonGap)).clamp(0, 1);
        final double barWidth = room.maxWidth - 2 * AppMetrics.tabBarSideInset;
        List<double> besideAt(int lit) => tabLabelShifts(
          barWidth: barWidth,
          widths: labels.widths,
          endAir: AppMetrics.tabBarEndAir,
          selected: lit,
          pillExtra: narrowPillExtra(barWidth, tabs.length, labels.widths[lit]),
        );
        // Between two tabs that both have the Post button the labels glide to their new places with the pill.
        final List<double> from = besideAt(place.floor());
        final List<double> to = besideAt(place.ceil());
        final double along = place - place.floorToDouble();
        // On a narrowed bar a tab other than Home needs more than its fifth less 4 on each side: its pill in the solid
        // bar is as wide as the package's there, and in every bar as wide as its label needs.
        final double squeeze = selectedIndex == tabs.length ~/ 2 ? 0 : narrowed;
        final double extra = narrowed * narrowPillExtra(barWidth, tabs.length, labels.widths[selectedIndex]);
        final double pillWidth =
            lerpDouble(barWidth / tabs.length - 2 * AppMetrics.tabPillInset, narrowPillWidth(barWidth, tabs.length),
                    mode == GlassMode.solid ? squeeze : 1)! +
                2 * extra;
        // The solid bar's pill is in the middle of the tab's fifth; the package's is not ([glassPillShift]).
        final List<double> shifts = <double>[
          for (int i = 0; i < tabs.length; i++)
            lerpDouble(
              mode == GlassMode.solid ? 0 : glassPillShift(index: i, count: tabs.length),
              lerpDouble(from[i], to[i], along),
              narrowed,
            )!,
        ];
        if (mode == GlassMode.solid) {
          return _SolidTabBar(
            tabs: tabs,
            selectedIndex: selectedIndex,
            onTabSelected: onTabSelected,
            boardAmount: boardAmount,
            pill: pill,
            selected: selected,
            unselected: unselected,
            labelStyle: labels.style,
            shifts: shifts,
            squeeze: squeeze,
            pillWidth: pillWidth,
          );
        }
        Widget glass({bool resting = false, bool clear = false}) => GlassTabBar.bottom(
          tabs: <GlassTab>[
            // The icon and the word are handed over together as the tab's picture: the package puts a tab's own label
            // in the middle of its equal slot, and a label has to be able to move out of it ([tabLabelShifts]).
            for (final (int i, LcmTab tab) in tabs.indexed)
              GlassTab(
                icon: _TabFace(
                  tab: tab,
                  active: resting && i == selectedIndex,
                  colour: resting && i == selectedIndex ? selected : null,
                  style: labels.style,
                  shift: shifts[i],
                  // The package's pill is one width for every tab: at rest the rest of a wider one is laid under it.
                  pill: resting && i == selectedIndex && extra > 0 ? (width: pillWidth, colour: pill) : null,
                ),
                activeIcon: _TabFace(
                  tab: tab,
                  active: true,
                  style: labels.style,
                  shift: shifts[i],
                  pill: resting && i == selectedIndex && extra > 0 ? (width: pillWidth, colour: pill) : null,
                ),
                semanticLabel: tab.spokenLabel,
              ),
          ],
          selectedIndex: selectedIndex,
          onTabSelected: onTabSelected,
          barHeight: AppMetrics.tabBarHeight,
          horizontalPadding: AppMetrics.tabBarSideInset,
          tabPadding: const EdgeInsets.symmetric(horizontal: AppMetrics.tabBarRowPadding),
          verticalPadding: AppMetrics.tabBarBottomGap,
          iconSize: AppMetrics.tabIcon,
          indicatorColor: pill,
          indicatorBorderRadius: AppMetrics.tabIndicatorRadius,
          // Under the clear glass of a moving pill (Frosted only) the tab has the pill's own colour ([_PillAtRest]).
          selectedIconColor: clear ? pill : selected,
          unselectedIconColor: unselected,
          settings: lcmGlassBetween(GlassTier.chrome, mode, boardAmount),
          quality: lcmGlassQuality(mode),
        );
        return _PillAtRest(
          selectedIndex: selectedIndex,
          builder: ({required bool resting, required bool clear}) =>
              glass(resting: resting, clear: clear && mode == GlassMode.frosted),
        );
      },
    );

    final Widget bar = TweenAnimationBuilder<double>(
      tween: Tween<double>(end: selectedIndex.toDouble()),
      duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : AppMotion.move,
      curve: AppMotion.moveCurve,
      builder: (BuildContext context, double place, Widget? _) => barAt(place),
    );
    final Widget scaled = MediaQuery.withClampedTextScaling(maxScaleFactor: AppType.chromeMaxTextScale, child: bar);
    if (bottomGap == AppMetrics.tabBarBottomGap) return scaled;
    // The glass package takes one number for the room above the pill and the room under it. So the bar is laid out as
    // it always is, and what is too much of the (empty) room under the pill hangs off the bottom of the screen.
    const double full = AppMetrics.tabBarHeight + 2 * AppMetrics.tabBarBottomGap;
    return SizedBox(
      height: preferredSize.height,
      child: OverflowBox(alignment: Alignment.topCenter, minHeight: full, maxHeight: full, child: scaled),
    );
  }
}

/// The selected tab's pill, in [colour].
ShapeDecoration _pillShape(Color colour) => ShapeDecoration(
      color: colour,
      shape: const RoundedSuperellipseBorder(
        borderRadius: BorderRadius.all(Radius.circular(AppMetrics.tabIndicatorRadius)),
      ),
    );

/// The opaque stand-in for the glass tab bar: same size, same colours, nothing showing through.
class _SolidTabBar extends StatelessWidget {
  const _SolidTabBar({
    required this.tabs,
    required this.selectedIndex,
    required this.onTabSelected,
    required this.boardAmount,
    required this.pill,
    required this.selected,
    required this.unselected,
    required this.labelStyle,
    required this.shifts,
    required this.squeeze,
    required this.pillWidth,
  });

  final List<LcmTab> tabs;
  final int selectedIndex;
  final ValueChanged<int> onTabSelected;
  final double boardAmount;
  final Color pill;
  final Color selected;
  final Color unselected;
  final TextStyle labelStyle;

  /// How far each tab's icon and label are drawn from the middle of its fifth ([tabLabelShifts]).
  final List<double> shifts;

  /// How far the pill is on its way to the glass package's place for it (0 to 1).
  final double squeeze;
  final double pillWidth;

  @override
  Widget build(BuildContext context) {
    final bool still = MediaQuery.disableAnimationsOf(context);
    // Alignment runs from -1 (far left) to +1 (far right); this puts the pill over the selected tab's slot.
    final double pillX = tabs.length == 1 ? 0 : -1 + 2 * selectedIndex / (tabs.length - 1);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppMetrics.tabBarSideInset,
        vertical: AppMetrics.tabBarBottomGap,
      ),
      child: SizedBox(
        height: AppMetrics.tabBarHeight,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: Color.lerp(lcmSolidColor(GlassScheme.light), lcmSolidColor(GlassScheme.board), boardAmount),
            shadows: AppShadows.solidChrome,
            shape: StadiumBorder(
              side: BorderSide(
                color: Color.lerp(
                  lcmSolidOutline(GlassScheme.light),
                  lcmSolidOutline(GlassScheme.board),
                  boardAmount,
                )!,
              ),
            ),
          ),
          child: Stack(
            children: <Widget>[
              // The pill's place is its fifth; squeezed, a fifth of the bar less 4 at its ends. Its width is its own.
              Padding(
                padding: EdgeInsets.symmetric(horizontal: AppMetrics.tabPillInset * squeeze),
                child: AnimatedAlign(
                  alignment: Alignment(pillX, 0),
                  duration: still ? Duration.zero : AppMotion.move,
                  curve: AppMotion.moveCurve,
                  child: FractionallySizedBox(
                    widthFactor: 1 / tabs.length,
                    heightFactor: 1,
                    child: OverflowBox(
                      minWidth: 0,
                      maxWidth: double.infinity,
                      minHeight: 0,
                      child: AnimatedContainer(
                        key: const Key('tab-pill'),
                        duration: still ? Duration.zero : AppMotion.move,
                        curve: AppMotion.moveCurve,
                        width: pillWidth,
                        height: AppMetrics.tabBarHeight - 2 * AppMetrics.tabPillInset,
                        decoration: _pillShape(pill),
                      ),
                    ),
                  ),
                ),
              ),
              Row(
                children: <Widget>[
                  for (int i = 0; i < tabs.length; i++)
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: i == selectedIndex,
                        label: tabs[i].spokenLabel,
                        excludeSemantics: true,
                        child: GestureDetector(
                          key: Key('tab-${tabs[i].name}'),
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onTabSelected(i),
                          // Each tab keeps its fifth of the bar to tap; what is drawn in it may stand to one side.
                          child: Transform.translate(
                            offset: Offset(shifts[i], 0),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: <Widget>[
                                BadgedIcon(
                                  count: tabs[i].badge,
                                  icon: Icon(
                                    i == selectedIndex ? tabs[i].activeIcon : tabs[i].icon,
                                    size: AppMetrics.tabIcon,
                                    color: i == selectedIndex ? selected : unselected,
                                  ),
                                ),
                                const SizedBox(height: AppSpace.s4),
                                // The labels share a size that fits (fitTabLabels); on a phone too narrow even
                                // for that, a label is shrunk to fit, never cut, as the package's glass bar does.
                                FittedBox(
                                  key: Key('tab-label-${tabs[i].name}'),
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    tabs[i].label,
                                    maxLines: 1,
                                    style: labelStyle.copyWith(color: i == selectedIndex ? selected : unselected),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Says what the glass bar's pill is doing, for the two things the package gets wrong about the tab under it.
///
/// AT REST ([resting]; 2026-12-22): the package draws every label twice, in the selected colour inside a shape round
/// the pill and in the other colour outside it. That shape's corners are twice as round as the pill's, so they cut
/// across the ends of the two widest labels: the foot of the "r" of "Looking For" was gone, the foot of the "B" of
/// "Bookmarks" dark. While the pill lies still, both copies of the selected tab are therefore drawn alike. (In Liquid
/// too since 2026-12-23: on the narrowed bar "Looking For" is as wide as that shape.)
///
/// MOVING ([clear], Frosted only; 2026-12-23): as soon as the pill moves the package fades its colour out and draws plain glass, and
/// the white name of the tab under it could not be read on the white bar (nor a blue one on the blue bar) until it
/// arrived. (Tinting that glass does not help: it lies over the names, not under them.) Then the tab under it has the
/// pill's own colour. How clear the pill is differs from one move to the next, so it is not timed but read, once a
/// frame while it moves, off the package's own shape round the pill ([JellyClipper.thickness]: 0 at rest, 1 plain
/// glass).
class _PillAtRest extends StatefulWidget {
  const _PillAtRest({required this.selectedIndex, required this.builder});

  final int selectedIndex;
  final Widget Function({required bool resting, required bool clear}) builder;

  /// The package's pill has lost its colour at 0.15; half of it is gone here.
  static const double halfClear = 0.075;

  /// How long after a touch or a change of tab the pill may still not have started.
  static const Duration starts = Duration(milliseconds: 100);

  @override
  State<_PillAtRest> createState() => _PillAtRestState();
}

class _PillAtRestState extends State<_PillAtRest> with SingleTickerProviderStateMixin {
  bool _resting = true;
  bool _clear = false;
  int _fingers = 0;
  late final Ticker _watch = createTicker(_look);
  Duration _now = Duration.zero;
  Duration _since = Duration.zero;

  /// The pill is about to move: watch it until it lies still again.
  void _move() {
    _resting = false;
    if (_watch.isActive) {
      _since = _now;
    } else {
      _now = _since = Duration.zero;
      unawaited(_watch.start());
    }
  }

  void _look(Duration now) {
    _now = now;
    final double thickness = _thickness();
    final bool clear = thickness > _PillAtRest.halfClear;
    final bool resting = _fingers == 0 && thickness < 0.01 && now - _since > _PillAtRest.starts;
    if (resting) _watch.stop();
    if (clear != _clear || resting != _resting) {
      setState(() {
        _clear = clear;
        _resting = resting;
      });
    }
  }

  /// How clear the pill is as last drawn; 0 when the package draws no such shape.
  double _thickness() {
    double? found;
    void visit(Element element) {
      if (found != null) return;
      if (element.widget case ClipPath(clipper: JellyClipper(:final double thickness))) {
        found = thickness;
      } else {
        element.visitChildElements(visit);
      }
    }

    context.visitChildElements(visit);
    return found ?? 0;
  }

  void _lifted() {
    _fingers = math.max(0, _fingers - 1);
    _since = _now;
  }

  @override
  void didUpdateWidget(_PillAtRest old) {
    super.didUpdateWidget(old);
    if (old.selectedIndex != widget.selectedIndex) _move();
  }

  @override
  void dispose() {
    _watch.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
        onPointerDown: (_) {
          _fingers++;
          setState(_move);
        },
        onPointerUp: (_) => _lifted(),
        onPointerCancel: (_) => _lifted(),
        child: widget.builder(resting: _resting, clear: _clear),
      );
}

/// One tab of the glass bar: its icon over its word, in the colour the package gives the tab's icon (the selected
/// tab's or the others') or in [colour], drawn [shift] points from where the package puts it, on [pill] when it has one.
class _TabFace extends StatelessWidget {
  const _TabFace({
    required this.tab,
    required this.active,
    required this.style,
    required this.shift,
    this.colour,
    this.pill,
  });

  final LcmTab tab;
  final bool active;
  final TextStyle style;
  final double shift;
  final Color? colour;
  final ({double width, Color colour})? pill;

  @override
  Widget build(BuildContext context) => Transform.translate(
        offset: Offset(shift, 0),
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: <Widget>[
            if (pill case (:final double width, :final Color colour))
              Positioned.fill(
                child: OverflowBox(
                  minWidth: width,
                  maxWidth: width,
                  minHeight: AppMetrics.tabBarHeight - 2 * AppMetrics.tabPillInset,
                  maxHeight: AppMetrics.tabBarHeight - 2 * AppMetrics.tabPillInset,
                  child: DecoratedBox(key: const Key('tab-pill-wide'), decoration: _pillShape(colour)),
                ),
              ),
            _face(context),
          ],
        ),
      );

  Widget _face(BuildContext context) => Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            BadgedIcon(icon: Icon(active ? tab.activeIcon : tab.icon, color: colour), count: tab.badge),
            // The package's own gap between a tab's icon and its label, and the solid bar's.
            const SizedBox(height: AppSpace.s4),
            Text(
              tab.label,
              maxLines: 1,
              softWrap: false,
              style: style.copyWith(color: colour ?? IconTheme.of(context).color),
            ),
          ],
        );
}
