// The two bars of the shell, as glass: the header row across the top and the floating tab bar at the bottom.
//
// Neither is a solid strip. The header is three separate pieces of glass (a round button, a title pill, a round
// button) with the page showing between them; the tab bar is one floating pill. Content scrolls under both.
// Each has a solid fallback of the same size for when glass must not be see-through.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/app_tokens.dart';
import '../widgets/count_badge.dart';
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
  Widget build(BuildContext context) {
    final Color ink = Color.lerp(lcmOnGlass(GlassScheme.light), lcmOnGlass(GlassScheme.board), boardAmount)!;
    final bool still = MediaQuery.disableAnimationsOf(context);
    final Widget pill = LcmGlassSurface(
      key: const Key('title-pill'),
      tier: GlassTier.chrome,
      boardAmount: boardAmount,
      radius: lcmPillRadius,
      height: AppMetrics.titlePillHeight,
      padding: const EdgeInsets.symmetric(horizontal: AppMetrics.titlePillSidePadding),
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
              child: Text(
                title,
                key: ValueKey<String>(title),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppType.headline.copyWith(color: ink),
              ),
            ),
          ),
        ),
      ),
    );
    // A longer title needs a wider pill. AnimatedSize glides the width there; with the iPhone's Reduce Motion
    // on, the pill simply is its new width.
    if (still) return pill;
    return AnimatedSize(duration: AppMotion.move, curve: AppMotion.moveCurve, child: pill);
  }
}

/// One entry in the tab bar.
@immutable
class LcmTab {
  const LcmTab({required this.label, required this.icon, required this.activeIcon, this.badge = 0});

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
/// While it fits, labels keep the normal 11. When it would not (a long word such as "Bookmarks" at a large text
/// size, in a bar narrowed for the Post button), all labels get the same smaller size, so no single label shrinks
/// alone and no two run into each other; but never so small that a label ends up under 11 points on the screen
/// ([textScale] is how much the phone's setting enlarges text; 1.3 means 130 %). A plain function, so a test can
/// check it with the iPhone font's real widths.
double tabLabelFontSize({required double widestScaled, required double room, required double textScale}) {
  final double base = AppType.tabLabel.fontSize!;
  if (widestScaled <= room) return base;
  final double fitted = base * room / widestScaled;
  final double floor = base / textScale;
  return fitted < floor ? floor : fitted;
}

/// The floating glass tab bar: one pill, 64 tall, 20 in from each side and 20 above the bottom of the screen.
class LcmGlassTabBar extends ConsumerWidget implements PreferredSizeWidget {
  const LcmGlassTabBar({
    required this.tabs,
    required this.selectedIndex,
    required this.onTabSelected,
    this.boardAmount = 0,
    this.labelRoom,
    super.key,
  });

  final List<LcmTab> tabs;
  final int selectedIndex;
  final ValueChanged<int> onTabSelected;
  final double boardAmount;

  /// The narrowest width one label ever gets, in points (the shell works it out for the bar at its narrowest, on
  /// Home beside the Post button). Null = no limit: labels keep their normal size.
  final double? labelRoom;

  /// The style the labels share right now: [AppType.tabLabel], at the size [tabLabelFontSize] picks.
  TextStyle _labelStyle(BuildContext context) {
    final double? room = labelRoom;
    if (room == null) return AppType.tabLabel;
    // The same text-size cap the bar itself uses (below), so the measurement matches what is drawn.
    final TextScaler scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: AppType.chromeMaxTextScale);
    // Measured in the font the screen really uses (the default style carries the iPhone's system font).
    final TextStyle measured = DefaultTextStyle.of(context).style.merge(AppType.tabLabel);
    double widest = 0;
    for (final LcmTab tab in tabs) {
      final TextPainter painter = TextPainter(
        text: TextSpan(text: tab.label, style: measured),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      if (painter.width > widest) widest = painter.width;
      painter.dispose();
    }
    final double size = tabLabelFontSize(widestScaled: widest, room: room, textScale: scaler.scale(1));
    return AppType.tabLabel.copyWith(fontSize: size);
  }

  /// The pill plus the gap above and below it.
  @override
  Size get preferredSize => const Size.fromHeight(AppMetrics.tabBarHeight + 2 * AppMetrics.tabBarBottomGap);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final GlassMode mode = ref.watch(glassModeProvider);

    // The school colours swap places as you change room (spec 4.0):
    //   light pages: a BLUE pill, the selected icon white, the others ink.
    //   the board:   a WHITE pill, the selected icon blue, the others white.
    final Color pill = Color.lerp(AppColors.brandBlue, AppColors.white, boardAmount)!;
    final Color selected = Color.lerp(AppColors.white, AppColors.brandBlue, boardAmount)!;
    final Color unselected = Color.lerp(AppColors.ink, AppColors.white, boardAmount)!;
    final TextStyle label = _labelStyle(context);

    final Widget bar;
    if (mode == GlassMode.solid) {
      bar = _SolidTabBar(
        tabs: tabs,
        selectedIndex: selectedIndex,
        onTabSelected: onTabSelected,
        boardAmount: boardAmount,
        pill: pill,
        selected: selected,
        unselected: unselected,
        labelStyle: label,
      );
    } else {
      bar = GlassTabBar.bottom(
        tabs: <GlassTab>[
          for (final LcmTab tab in tabs)
            GlassTab(
              label: tab.label,
              icon: BadgedIcon(icon: Icon(tab.icon), count: tab.badge),
              activeIcon: BadgedIcon(icon: Icon(tab.activeIcon), count: tab.badge),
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
        labelFontSize: label.fontSize!,
        textStyle: label,
        indicatorColor: pill,
        indicatorBorderRadius: AppMetrics.tabIndicatorRadius,
        selectedIconColor: selected,
        unselectedIconColor: unselected,
        selectedLabelColor: selected,
        unselectedLabelColor: unselected,
        settings: lcmGlassBetween(GlassTier.chrome, mode, boardAmount),
        quality: lcmGlassQuality(mode),
      );
    }

    return MediaQuery.withClampedTextScaling(maxScaleFactor: AppType.chromeMaxTextScale, child: bar);
  }
}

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
  });

  final List<LcmTab> tabs;
  final int selectedIndex;
  final ValueChanged<int> onTabSelected;
  final double boardAmount;
  final Color pill;
  final Color selected;
  final Color unselected;
  final TextStyle labelStyle;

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
              AnimatedAlign(
                alignment: Alignment(pillX, 0),
                duration: still ? Duration.zero : AppMotion.move,
                curve: AppMotion.moveCurve,
                child: FractionallySizedBox(
                  widthFactor: 1 / tabs.length,
                  heightFactor: 1,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpace.s4),
                    child: DecoratedBox(
                      decoration: ShapeDecoration(
                        color: pill,
                        shape: const RoundedSuperellipseBorder(
                          borderRadius: BorderRadius.all(Radius.circular(AppMetrics.tabIndicatorRadius)),
                        ),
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
                          key: Key('tab-${tabs[i].label.toLowerCase()}'),
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onTabSelected(i),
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
                              // The labels share a size that fits (tabLabelFontSize); on a phone too narrow even
                              // for that, a label is shrunk to fit, never cut, as the package's glass bar does.
                              FittedBox(
                                key: Key('tab-label-${tabs[i].label.toLowerCase()}'),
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
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
