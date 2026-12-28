// What a page shows when it has nothing to show: a picture, one title, one sentence, and at most one button.
// Spec 4.10 ("Nothing saved yet") and 4.13.
import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';
import 'main_button.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.title,
    required this.message,
    this.icon,
    this.picture,
    this.actionLabel,
    this.onAction,
    this.actionKey,
    this.onBoard = false,
    super.key,
  });

  final String title;

  /// One sentence saying what to do next.
  final String message;

  /// Drawn large on a pale blue tile when no [picture] is given.
  final IconData? icon;

  /// A drawn tile to show in place of the icon (the listings lane supplies its cut-paper tile here).
  final Widget? picture;

  final String? actionLabel;
  final VoidCallback? onAction;

  /// The button's own key, for a page that must find the button and not the whole message.
  final Key? actionKey;

  /// True when it sits on the dark board and its words must be white.
  final bool onBoard;

  @override
  Widget build(BuildContext context) {
    final Color titleColor = onBoard ? AppColors.white : AppColors.ink;
    final Color messageColor = onBoard ? AppColors.white : AppColors.inkSecondary;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s32, vertical: AppSpace.s24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          ExcludeSemantics(
            child: picture ??
                Container(
                  width: 200,
                  height: 165,
                  decoration: const ShapeDecoration(
                    color: AppColors.emblemFill,
                    shape: RoundedSuperellipseBorder(
                      borderRadius: BorderRadius.all(Radius.circular(AppRadius.feature)),
                    ),
                  ),
                  child: Icon(icon, size: 72, color: AppColors.brandBlue),
                ),
          ),
          const SizedBox(height: AppSpace.s24),
          Semantics(
            header: true,
            child: Text(title, textAlign: TextAlign.center, style: AppType.title2.copyWith(color: titleColor)),
          ),
          const SizedBox(height: AppSpace.s8),
          Text(message, textAlign: TextAlign.center, style: AppType.subhead.copyWith(color: messageColor)),
          if (actionLabel != null) ...<Widget>[
            const SizedBox(height: AppSpace.s24),
            MainButton(key: actionKey, label: actionLabel!, onPressed: onAction, height: 52, expand: false),
          ],
        ],
      ),
    );
  }
}
