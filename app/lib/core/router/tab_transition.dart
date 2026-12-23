// How one tab gives way to another: the old page fades out while the new one fades in and rises 8 points.
// Spec 6, "Changing tab". Every tab's page stays alive underneath, so each keeps its scroll position.
//
// A tab that is not showing is out of sight, out of reach of a finger or the mouse, AND out of reach of the keyboard:
// without the last, Tab walked on through the buttons of the four hidden tabs, showing no focus ring anywhere, and
// Enter pressed one of them (a reviewer opened a conversation from Home that way, 2026-12-15).
import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';

/// Holds every tab's page and shows the one at [currentIndex].
///
/// go_router hands over [children]: one widget per tab, each a Navigator (a stack of pages) of its own.
class TabSwitcher extends StatefulWidget {
  const TabSwitcher({required this.currentIndex, required this.children, super.key});

  final int currentIndex;
  final List<Widget> children;

  @override
  State<TabSwitcher> createState() => _TabSwitcherState();
}

class _TabSwitcherState extends State<TabSwitcher> with SingleTickerProviderStateMixin {
  // An AnimationController counts from 0 to 1 over its duration. 0 = the change has just begun; 1 = it is done.
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.fade,
    value: 1,
  );

  /// The tab being left, while a change is running. Null when nothing is changing.
  int? _leaving;

  @override
  void initState() {
    super.initState();
    _controller.addStatusListener((AnimationStatus status) {
      if (status == AnimationStatus.completed && _leaving != null) setState(() => _leaving = null);
    });
  }

  @override
  void didUpdateWidget(TabSwitcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex) {
      _leaving = oldWidget.currentIndex;
      // With the iPhone's Reduce Motion on, every movement becomes a plain 200 ms cross-fade (spec 6).
      _controller
        ..duration = MediaQuery.disableAnimationsOf(context) ? AppMotion.reduced : AppMotion.fade
        ..forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool still = MediaQuery.disableAnimationsOf(context);
    final Animation<double> eased = CurvedAnimation(parent: _controller, curve: AppMotion.fadeCurve);
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        for (int i = 0; i < widget.children.length; i++)
          _TabLayer(
            // The same key every time, so Flutter keeps each tab's page (and its scroll position) alive.
            key: ValueKey<int>(i),
            role: i == widget.currentIndex
                ? _Role.arriving
                : i == _leaving
                    ? _Role.leaving
                    : _Role.hidden,
            progress: eased,
            rise: still ? 0 : AppMotion.tabRise,
            child: widget.children[i],
          ),
      ],
    );
  }
}

enum _Role { arriving, leaving, hidden }

class _TabLayer extends StatelessWidget {
  const _TabLayer({
    required this.role,
    required this.progress,
    required this.rise,
    required this.child,
    super.key,
  });

  final _Role role;
  final Animation<double> progress;
  final double rise;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bool current = role == _Role.arriving;
    // Offstage: keep the page alive but do not draw it. TickerMode(false): pause its animations while hidden.
    // IgnorePointer: a page that is fading out must not catch taps. ExcludeFocus: nor may the keyboard land on it;
    // whatever in it had the keyboard gives it up when another tab is chosen.
    return Offstage(
      offstage: role == _Role.hidden,
      child: TickerMode(
        enabled: role != _Role.hidden,
        child: IgnorePointer(
          ignoring: !current,
          child: ExcludeFocus(
            excluding: !current,
            child: AnimatedBuilder(
              animation: progress,
              builder: (BuildContext context, Widget? page) {
                final double t = progress.value;
                final double opacity = switch (role) {
                  _Role.arriving => t,
                  _Role.leaving => 1 - t,
                  _Role.hidden => 0,
                };
                return Opacity(
                  opacity: opacity.clamp(0, 1),
                  child: Transform.translate(
                    offset: Offset(0, current ? rise * (1 - t) : 0),
                    child: page,
                  ),
                );
              },
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
