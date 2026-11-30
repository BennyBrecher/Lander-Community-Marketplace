// A small round count that sits on an icon: unread messages on the Chats tab, new notifications on the bell
// (SRS 3.5 and 3.3, slice 4). Spec 4.14.
//
// Solid Lander blue with white digits (the filters count badge's colours, spec 2.4), ringed in white so it still
// reads on the blue pill of a selected tab. It carries a NUMBER, never only a dot: colour is never the only signal
// (spec 7). Nothing is drawn for zero.
import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';

/// [count] as the badge shows it: the number, or "9+" once it is more than nine, so the badge stays small.
String countBadgeText(int count) => count > 9 ? '9+' : '$count';

class CountBadge extends StatelessWidget {
  const CountBadge({required this.count, super.key});

  final int count;

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const SizedBox.shrink();
    return ExcludeSemantics(
      // The icon's own label says the number in words ("Chats, 2 unread"); the badge is for the eye.
      child: Container(
        constraints: const BoxConstraints(minWidth: AppCards.countBadge, minHeight: AppCards.countBadge),
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
        decoration: const ShapeDecoration(
          color: AppColors.brandBlue,
          shape: StadiumBorder(side: BorderSide(color: AppColors.white, width: AppCards.countBadgeRing)),
        ),
        alignment: Alignment.center,
        child: Text(
          countBadgeText(count),
          maxLines: 1,
          textAlign: TextAlign.center,
          // 11 points: the smallest text LCM draws (spec 2.5); the badge sits inside chrome, which stops text
          // growing at 130 %.
          style: AppType.tabLabel.copyWith(color: AppColors.white, fontWeight: FontWeight.w700, height: 1),
        ),
      ),
    );
  }
}

/// [icon] with a [CountBadge] on its top right corner. The badge hangs over the corner without taking room, so
/// the icon stays exactly where it was.
class BadgedIcon extends StatelessWidget {
  const BadgedIcon({required this.icon, required this.count, super.key});

  final Widget icon;
  final int count;

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return icon;
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        icon,
        Positioned(top: -AppSpace.s4, right: -AppSpace.s8, child: CountBadge(count: count)),
      ],
    );
  }
}
