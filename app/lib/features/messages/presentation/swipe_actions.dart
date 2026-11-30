// A row that slides left under a finger to show buttons behind it, the way iPhone lists do (SRS 3.5: "an intuitive
// signifier for simply swiping ... chats", to pin, unpin or delete). Chat Archives uses it for each conversation.
//
// How it works: the row sits on top of its buttons. Dragging left moves the row by the drag (no further than the
// buttons are wide); letting go past halfway, or with a quick flick, leaves it open, otherwise it slides back. While
// it is open, a tap on the row closes it instead of opening the chat. The buttons are hidden from VoiceOver while
// closed; the row offers the same actions to VoiceOver itself (chats_screen.dart), so nobody has to swipe.
import 'package:flutter/widgets.dart';

import '../../../core/theme/app_tokens.dart';

/// One button behind the row.
@immutable
class SwipeAction {
  const SwipeAction({
    required this.label,
    required this.icon,
    required this.background,
    required this.foreground,
    required this.onTap,
    this.key,
  });

  final String label;
  final IconData icon;
  final Color background;
  final Color foreground;
  final VoidCallback onTap;
  final Key? key;
}

class SwipeActions extends StatefulWidget {
  const SwipeActions({required this.child, required this.actions, super.key});

  /// The row. It must paint its own background: the buttons are behind it.
  final Widget child;

  /// The buttons, left to right, as they appear when the row slides away.
  final List<SwipeAction> actions;

  @override
  State<SwipeActions> createState() => _SwipeActionsState();
}

class _SwipeActionsState extends State<SwipeActions> with SingleTickerProviderStateMixin {
  /// 0 = closed, 1 = fully open. An AnimationController is a number that can glide to a target over time.
  late final AnimationController _open = AnimationController(vsync: this, duration: AppMotion.move);

  /// How fast a flick has to be (points a second) to open or close the row whatever its position.
  static const double _flick = 300;

  double get _width => widget.actions.length * AppCards.swipeAction;

  @override
  void dispose() {
    _open.dispose();
    super.dispose();
  }

  void _drag(DragUpdateDetails details) => _open.value -= (details.primaryDelta ?? 0) / _width;

  void _release(DragEndDetails details) {
    final double speed = details.primaryVelocity ?? 0;
    final bool open = speed < -_flick || (speed <= _flick && _open.value > 0.5);
    if (open) {
      _open.forward();
    } else {
      _open.reverse();
    }
  }

  void _close() => _open.reverse();

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _open,
      builder: (BuildContext context, Widget? row) {
        final bool showing = _open.value > 0;
        return Stack(
          children: <Widget>[
            // The buttons, behind the row, at its right end.
            Positioned.fill(
              child: ExcludeSemantics(
                excluding: !showing,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      for (final SwipeAction action in widget.actions)
                        _ActionButton(
                          action: action,
                          onTap: () {
                            _close();
                            action.onTap();
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ),
            Transform.translate(
              offset: Offset(-_open.value * _width, 0),
              child: Stack(
                children: <Widget>[
                  row!,
                  // While open, a tap anywhere on the row only closes it.
                  if (showing)
                    Positioned.fill(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _close,
                        excludeFromSemantics: true,
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
      child: GestureDetector(
        onHorizontalDragUpdate: _drag,
        onHorizontalDragEnd: _release,
        child: widget.child,
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.action, required this.onTap});

  final SwipeAction action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: action.label,
      excludeSemantics: true,
      child: GestureDetector(
        key: action.key,
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ColoredBox(
          color: action.background,
          child: SizedBox(
            width: AppCards.swipeAction,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(action.icon, size: AppMetrics.chromeIcon, color: action.foreground),
                const SizedBox(height: AppSpace.s4),
                Text(
                  action.label,
                  maxLines: 1,
                  style: AppType.footnoteStrong.copyWith(color: action.foreground),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
