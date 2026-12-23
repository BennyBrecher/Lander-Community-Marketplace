// The small action under a row of one of the Bounty Board's sheets: "Message seller" on a row of "Is it already on
// LCM?", "Message Zev Kramer" and "Open chat" on a row of "students are looking for this". One look for all of them,
// so the two sheets read as one family.
//
// On a phone it is a quiet pill with link-blue words inside a tap area 44 points tall. In the laptop's dialog it is
// the dashboards' small button, as wide as its words, which shows when the mouse is over it and takes Tab.
import 'package:flutter/widgets.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';

class SheetRowAction extends StatelessWidget {
  const SheetRowAction({required this.label, required this.onTap, this.icon, this.semantics, super.key});

  final String label;
  final VoidCallback onTap;
  final IconData? icon;

  /// What a screen reader says, when the words on the button need the row's subject to make sense ("Message the
  /// seller of Desk lamp").
  final String? semantics;

  /// The pill's own height on a phone, inside its 44-point tap area.
  static const double pillHeight = 34;

  @override
  Widget build(BuildContext context) {
    if (DashDesktop.of(context)) {
      return DeskButton(label: label, icon: icon, semantics: semantics, height: AppDesk.rowControl, onTap: onTap);
    }
    return Semantics(
      button: true,
      label: semantics ?? label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
          child: Align(
            alignment: Alignment.centerLeft,
            widthFactor: 1,
            heightFactor: 1,
            child: Container(
              constraints: const BoxConstraints(minHeight: pillHeight),
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12 + AppSpace.s2),
              decoration: const ShapeDecoration(color: AppColors.quietFill, shape: StadiumBorder()),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (icon != null) ...<Widget>[
                    Icon(icon, size: AppSpace.s16, color: AppColors.brandBlueBright),
                    const SizedBox(width: AppSpace.s4 + AppSpace.s2),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.footnoteStrong.copyWith(color: AppColors.brandBlueBright),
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
