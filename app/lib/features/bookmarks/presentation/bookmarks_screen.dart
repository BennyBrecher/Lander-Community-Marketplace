// The Bookmarks tab (SRS 3.6, Accessing Bookmarked Item Listings & Services): "both his saved items and services
// organized in separate tabs". A glass switch under the header, Items | Services, and under it the chosen tab.
//
// THIS PAGE IS A FRAME (docs/srs-conformance-plan.md, section 2.3; AGENTS.md rule 7). It imports neither listings
// nor businesses: the Items tab is built in the listings world (listings/presentation/bookmarked_items_tab.dart) and
// the Services tab in the businesses world (businesses/presentation/bookmarked_services_tab.dart), and the router,
// the one file allowed to reach both, hands them in. Each world keeps its own bookmark list under its own storage
// key, so items and services never mix.
//
// Each tab is a whole page (it scrolls by itself and has its own empty state); the frame hands each one the switch
// to show as its second row, so the switch sits in the same place whichever tab is showing.
//
// In the students' laptop frame the switch is the dashboards' solid one (a grey pill, the chosen half blue with a
// tick), as wide as its two words, on the line under the page's name: the same place in both tabs.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/glass/lcm_glass.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/student_desk.dart';

/// Builds one tab of Bookmarks around the frame's [switcher].
typedef BookmarksTabBuilder = Widget Function(Widget switcher);

/// The two tabs, in the switch's order.
enum BookmarksTab {
  items('Items', AppIcons.items),
  services('Services', AppIcons.services);

  const BookmarksTab(this.label, this.icon);

  final String label;
  final IconData icon;
}

class BookmarksScreen extends ConsumerStatefulWidget {
  const BookmarksScreen({required this.itemsTab, required this.servicesTab, super.key});

  /// The Items tab, built by the listings world.
  final BookmarksTabBuilder itemsTab;

  /// The Services tab, built by the businesses world.
  final BookmarksTabBuilder servicesTab;

  @override
  ConsumerState<BookmarksScreen> createState() => _BookmarksScreenState();
}

class _BookmarksScreenState extends ConsumerState<BookmarksScreen> {
  /// The tab showing. Items first; remembered while the app is open (the Bookmarks tab keeps its page alive when
  /// another tab is chosen), not saved on the phone.
  BookmarksTab _tab = BookmarksTab.items;

  void _choose(BookmarksTab tab) {
    if (tab == _tab) return;
    playHaptic(ref, Haptic.selection);
    setState(() => _tab = tab);
  }

  @override
  Widget build(BuildContext context) {
    final Widget switcher = BookmarksSwitch(value: _tab, onChanged: _choose);
    // KeyedSubtree: a different key for each tab, so switching builds the other tab's page fresh (its own scroll
    // position starts at the top) instead of trying to turn one page into the other.
    return KeyedSubtree(
      key: ValueKey<BookmarksTab>(_tab),
      child: switch (_tab) {
        BookmarksTab.items => widget.itemsTab(switcher),
        BookmarksTab.services => widget.servicesTab(switcher),
      },
    );
  }
}

/// Items | Services: one piece of glass, 44 tall, holding two flat halves. The chosen half is a solid Lander-blue
/// pill with white words and a tick, so the choice never depends on colour alone (spec 7); the other half is ink on
/// the glass. Like the Service Hub's chip strip, glass holds flat chips (glass inside glass turns to mud, spec 3.4).
class BookmarksSwitch extends StatelessWidget {
  const BookmarksSwitch({required this.value, required this.onChanged, super.key});

  final BookmarksTab value;
  final ValueChanged<BookmarksTab> onChanged;

  static const double height = 44;
  static const double chipHeight = 36;

  @override
  Widget build(BuildContext context) {
    if (StudentDesk.of(context)) {
      // The laptop's switch: solid, as wide as its words, at the start of its line. The same keys.
      return Align(
        alignment: Alignment.centerLeft,
        child: DeskSegmented(
          key: const Key('bookmarks-switch'),
          segments: <DeskSegment>[
            for (final BookmarksTab tab in BookmarksTab.values)
              DeskSegment(
                key: Key('bookmarks-tab-${tab.name}'),
                label: tab.label,
                selected: tab == value,
                onTap: () => onChanged(tab),
              ),
          ],
        ),
      );
    }
    return Center(
      child: LcmGlassSurface(
        key: const Key('bookmarks-switch'),
        tier: GlassTier.field,
        radius: lcmPillRadius,
        height: height,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: AppType.chromeMaxTextScale,
          child: Row(
            children: <Widget>[
              for (final BookmarksTab tab in BookmarksTab.values)
                Expanded(
                  child: _Half(tab: tab, selected: tab == value, onTap: () => onChanged(tab)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Half extends StatelessWidget {
  const _Half({required this.tab, required this.selected, required this.onTap});

  final BookmarksTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color words = selected ? AppColors.white : lcmOnGlass(GlassScheme.light);
    return Semantics(
      button: true,
      selected: selected,
      label: '${tab.label} bookmarks',
      excludeSemantics: true,
      child: GestureDetector(
        key: Key('bookmarks-tab-${tab.name}'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: AnimatedContainer(
            duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : AppMotion.press,
            curve: AppMotion.pressCurve,
            height: BookmarksSwitch.chipHeight,
            decoration: ShapeDecoration(
              color: selected ? AppColors.brandBlue : AppColors.transparent,
              shape: const StadiumBorder(),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(selected ? AppIcons.tick : tab.icon, size: AppSpace.s16, color: words),
                const SizedBox(width: AppSpace.s4 + AppSpace.s2),
                Flexible(
                  child: Text(tab.label, maxLines: 1, style: AppType.subheadStrong.copyWith(color: words)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
