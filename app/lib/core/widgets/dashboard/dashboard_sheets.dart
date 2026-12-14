// The frame every dashboard sheet is built in: how it opens, its scrolling body, and its foot of buttons.
//
// ON A PHONE it is a glass sheet from the bottom edge ([showLcmGlassSheet]), kept to a readable width. A glass sheet
// stays where it is when the keyboard comes up, so the keyboard covers its lower part: every dashboard sheet
// therefore scrolls ([DashSheetBody]) with that much extra room at its end.
//
// ON THE DESKTOP LAYOUT the same content opens as a DIALOG in the middle of the window instead ([showDashSheet]
// chooses): the same words, the same keys, the same rules, with the two buttons side by side at the dialog's foot
// ([DashSheetButtons]).
//
// Nothing on it is glass: it sits ON glass (spec 3.4). What a sheet ASKS (the staff and developer dashboards'
// confirmations) is with the feature that asks it: features/admin/presentation/dashboard_sheets.dart.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../glass/lcm_glass.dart';
import '../../theme/app_tokens.dart';
import '../main_button.dart';
import 'dashboard_desktop_parts.dart';
import 'dashboard_layout.dart';

/// The widest a sheet's words run, so on a laptop they stay a readable column instead of one very long line.
const double dashSheetMaxWidth = 560;

/// The widest a dashboard sheet itself grows: its words and the 24 points each side of them. On a phone the sheet is
/// narrower than this anyway; in a laptop browser it sits in the middle of the window instead of spanning it.
const double dashSheetMaxOuterWidth = dashSheetMaxWidth + 2 * AppSpace.s24;

/// The share of the screen a sheet rests at on a phone when it holds something to type or a preview to wait for (the
/// on-screen keyboard needs the room), and the most any sheet rests at.
const double dashSheetTall = 0.86;

/// How much of a sheet's lower part the keyboard covers right now. A glass sheet stays where it is when the keyboard
/// comes up; a solid one (Reduce Transparency, a browser, tests) is moved up above it by core/glass/glass_sheet.dart,
/// so nothing of that one is covered.
double dashSheetKeyboard(BuildContext context, WidgetRef ref) =>
    ref.watch(glassModeProvider) == GlassMode.solid ? 0 : MediaQuery.viewInsetsOf(context).bottom;

/// Opens a dashboard sheet: [showLcmGlassSheet], kept to [dashSheetMaxOuterWidth] in a wide window. Opened from
/// the desktop layout, the same content is a dialog in the middle of the window instead ([showDeskDialog]).
Future<T?> showDashSheet<T>(BuildContext context, {required WidgetBuilder builder, double height = dashSheetTall}) =>
    DashDesktop.at(context)
    ? showDeskDialog<T>(context, builder: builder)
    : showLcmGlassSheet<T>(context: context, halfHeight: height, maxWidth: dashSheetMaxOuterWidth, builder: builder);

/// The inside of every dashboard sheet: its rows in one scrolling column, kept to a readable width, with room at
/// the end for the keyboard when it covers the bottom of the sheet.
class DashSheetBody extends ConsumerWidget {
  const DashSheetBody({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context, WidgetRef ref) => DashDesktop.of(context) ? _dialog() : _sheet(context, ref);

  /// In a desktop dialog: no drag handle to stay clear of and no on-screen keyboard, only the dialog's own margin.
  /// It scrolls (with a scrollbar that shows) when the window is too short for it.
  Widget _dialog() => DeskScroll(
    padding: const EdgeInsets.all(AppDesk.dialogPadding),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: children),
  );

  Widget _sheet(BuildContext context, WidgetRef ref) => Padding(
    // The top 20 points of a sheet hold its drag handle. The scrolling part starts under them, so words scrolled up
    // (while the keyboard is open) are cut off below the handle and never run into it or the sheet's round corners.
    padding: const EdgeInsets.only(top: AppSpace.s20),
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSpace.s24,
        AppSpace.s16,
        AppSpace.s24,
        AppSpace.s24 + dashSheetKeyboard(context, ref),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: dashSheetMaxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: children,
          ),
        ),
      ),
    ),
  );
}

/// The foot of a sheet: its ONE main button and, when there is one, "Cancel".
///
/// On a phone: the button across the sheet, and "Cancel" as a quiet link under it. In a desktop dialog: the two side
/// by side at the right, "Cancel" first and the main button last, each reachable with Tab. The keys are the same in
/// both.
class DashSheetButtons extends StatelessWidget {
  const DashSheetButtons({
    required this.mainKey,
    required this.label,
    required this.onPressed,
    this.danger = false,
    this.cancelKey,
    this.onCancel,
    this.cancelLabel = 'Cancel',
    super.key,
  });

  final Key mainKey;
  final String label;

  /// Null greys the main button out.
  final VoidCallback? onPressed;

  /// True paints the main button red.
  final bool danger;
  final Key? cancelKey;

  /// Null leaves "Cancel" out (the "Done" at the end of a delete has nothing to cancel).
  final VoidCallback? onCancel;

  /// The words of "Cancel", for a sheet that says it its own way ("Keep it").
  final String cancelLabel;

  @override
  Widget build(BuildContext context) {
    if (DashDesktop.of(context)) {
      return Padding(
        padding: const EdgeInsets.only(top: AppSpace.s8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: <Widget>[
            if (onCancel != null) ...<Widget>[
              DeskButton(
                key: cancelKey,
                label: cancelLabel,
                kind: DeskButtonKind.plain,
                height: DeskButton.dialogHeight,
                onTap: onCancel,
              ),
              // Wide enough that the outline of whichever has the keyboard does not touch the other.
              const SizedBox(width: AppSpace.s12),
            ],
            Flexible(
              child: DeskButton(
                key: mainKey,
                label: label,
                kind: DeskButtonKind.filled,
                colour: danger ? AppColors.danger : AppColors.brandBlue,
                height: DeskButton.dialogHeight,
                onTap: onPressed,
              ),
            ),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        MainButton(key: mainKey, label: label, danger: danger, onPressed: onPressed),
        if (onCancel != null) ...<Widget>[
          const SizedBox(height: AppSpace.s8),
          DashSheetLink(key: cancelKey, label: cancelLabel, onTap: onCancel!),
        ],
      ],
    );
  }
}

/// A quiet text link at the bottom of a sheet ("Cancel"), with a 44-point tap area.
class DashSheetLink extends StatelessWidget {
  const DashSheetLink({required this.label, required this.onTap, super.key});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
        child: Center(
          child: Text(label, style: AppType.subheadStrong.copyWith(color: AppColors.brandBlueBright)),
        ),
      ),
    ),
  );
}
