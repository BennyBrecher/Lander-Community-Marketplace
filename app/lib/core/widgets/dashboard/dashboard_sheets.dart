// The frame every dashboard sheet is built in: how it opens, its scrolling body, and its foot of buttons.
//
// ON A PHONE it is a glass sheet from the bottom edge ([showLcmGlassSheet]), kept to a readable width. A glass sheet
// stays where it is when the keyboard comes up, so the keyboard covers its lower part: every dashboard sheet
// therefore scrolls ([DashSheetBody]) with that much extra room at its end.
//
// A sheet with a box to type in hands its buttons over apart, as the body's [DashSheetBody.foot]: while the keyboard is
// up they stay in view at the sheet's bottom, and when there is no room for all of it (a small phone) everything over
// them scrolls. When it all fits, the buttons stand right under the rest, as if they were part of it.
//
// ON THE DESKTOP LAYOUT the same content opens as a DIALOG in the middle of the window instead ([showDashSheet]
// chooses): the same words, the same keys, the same rules, with the two buttons side by side at the dialog's foot
// ([DashSheetButtons]).
//
// Nothing on it is glass: it sits ON glass (spec 3.4). What a sheet ASKS (the staff and developer dashboards'
// confirmations) is with the feature that asks it: features/admin/presentation/dashboard_sheets.dart.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart' show KeyDownEvent, KeyEvent, LogicalKeyboardKey;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../glass/lcm_glass.dart';
import '../../theme/app_tokens.dart';
import '../fade_mask.dart';
import '../keep_in_view.dart';
import '../main_button.dart';
import '../sheet_measure.dart';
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
/// the desktop layout, the same content is a dialog in the middle of the window instead ([showDeskDialog]). A sheet
/// that rests at its content's [height] and holds a box to type in passes [riseWithKeyboard] (see
/// [showLcmGlassSheet]); one that ends right under its last button passes [panelHeight] in place of [height] (see
/// there too).
Future<T?> showDashSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  double height = dashSheetTall,
  double? panelHeight,
  bool riseWithKeyboard = false,
}) => DashDesktop.at(context)
    ? showDeskDialog<T>(context, builder: builder)
    : showLcmGlassSheet<T>(
        context: context,
        halfHeight: height,
        panelHeight: panelHeight,
        maxWidth: dashSheetMaxOuterWidth,
        riseWithKeyboard: riseWithKeyboard,
        builder: builder,
      );

/// The inside of every dashboard sheet: its rows in one scrolling column, kept to a readable width, with room at
/// the end for the keyboard when it covers the bottom of the sheet.
class DashSheetBody extends ConsumerWidget {
  const DashSheetBody({
    required this.children,
    this.foot = const <Widget>[],
    this.footGap = AppSpace.s16,
    this.footExtra = 0,
    this.footAlwaysStays = false,
    super.key,
  });

  final List<Widget> children;

  /// The sheet's main button and "Cancel", for a phone sheet they must stay in view on while the rest scrolls: while
  /// the keyboard is up, or, with [footAlwaysStays], at any time. Empty: they are the last of [children] and scroll
  /// with them.
  final List<Widget> foot;

  /// The room over [foot].
  final double footGap;

  /// How tall whatever [foot] holds besides the two buttons is (the sentence between "Sign in again" and "Cancel").
  final double footExtra;

  /// True for a sheet with no box to type in whose rows may be more than fit.
  final bool footAlwaysStays;

  @override
  Widget build(BuildContext context, WidgetRef ref) => DashDesktop.of(context) ? _dialog() : _sheet(context, ref);

  /// In a desktop dialog: no drag handle to stay clear of and no on-screen keyboard, only the dialog's own margin.
  /// It scrolls (with a scrollbar that shows) when the window is too short for it.
  Widget _dialog() => DeskScroll(
    padding: const EdgeInsets.all(AppDesk.dialogPadding),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        ...children,
        if (foot.isNotEmpty) ...<Widget>[SizedBox(height: footGap), ...foot],
      ],
    ),
  );

  Widget _sheet(BuildContext context, WidgetRef ref) => Padding(
    // The top 20 points of a sheet hold its drag handle. The scrolling part starts under them, so words scrolled up
    // (while the keyboard is open) are cut off below the handle and never run into it or the sheet's round corners;
    // they fade out over the scrolling part's top 16 points, so half a line never shows at its edge. (At rest the
    // words start 16 points down, just below the fade.)
    padding: const EdgeInsets.only(top: AppSpace.s20),
    child: foot.isEmpty
        ? FadeMask(key: const Key('dash-sheet-fade'), end: false, child: _scroll(context, ref))
        : _ScrollOverFoot(foot: foot, gap: footGap, extra: footExtra, always: footAlwaysStays, children: children),
  );

  Widget _scroll(BuildContext context, WidgetRef ref) => SingleChildScrollView(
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
  );
}

/// A phone sheet's rows, scrolling, over its buttons, which do not: see [DashSheetBody.foot].
class _ScrollOverFoot extends ConsumerStatefulWidget {
  const _ScrollOverFoot({
    required this.children,
    required this.foot,
    required this.gap,
    required this.extra,
    required this.always,
  });

  final List<Widget> children;
  final List<Widget> foot;
  final double gap;
  final double extra;
  final bool always;

  @override
  ConsumerState<_ScrollOverFoot> createState() => _ScrollOverFootState();
}

class _ScrollOverFootState extends ConsumerState<_ScrollOverFoot> {
  /// Less room than this over the keyboard, and the buttons stand closer to what is over and under them, and the rows
  /// fade out over half as much at the top: on an iPhone SE in Safari (250 points) a box of two lines and the two lines
  /// under it then show whole over the buttons.
  static const double _shortRoom = 300;

  /// The least that must be left over the buttons: a line being typed and some room around it. With less (a phone on
  /// its side with the keyboard up) the buttons scroll with the rest, or they would be all that shows.
  static const double _leastOver = AppSpace.s56;

  final ScrollController _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _column(List<Widget> rows, {Key? key}) => Center(
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: dashSheetMaxWidth),
      child: Column(
        key: key,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: rows,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final double covered = dashSheetKeyboard(context, ref);
    final MediaQueryData screen = MediaQuery.of(context);
    final bool keyboardUp = screen.viewInsets.bottom > 0;
    final double buttons =
        SheetMeasure(context, maxOuterWidth: dashSheetMaxOuterWidth, maxWordsWidth: dashSheetMaxWidth).buttons;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints space) {
        final double room = space.maxHeight - covered;
        final bool short = keyboardUp && room < _shortRoom;
        final double gap = short ? math.min(widget.gap, AppSpace.s8) : widget.gap;
        final double end = short ? AppSpace.s8 : AppSpace.s24;
        final bool stays =
            (keyboardUp || widget.always) && room - (gap + buttons + widget.extra + end) >= _leastOver;
        // Always the same widgets around the rows, whether the buttons stay or scroll with them, so a box being typed
        // in keeps the keyboard.
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Flexible(
              child: FadeMask(
                key: const Key('dash-sheet-fade'),
                end: false,
                length: short ? AppSpace.s8 : AppMetrics.chromeFade,
                child: FadeWhenMore(
                  controller: _controller,
                  length: stays ? AppSpace.s16 : 0,
                  child: SingleChildScrollView(
                    controller: _controller,
                    padding: EdgeInsets.fromLTRB(
                      AppSpace.s24,
                      AppSpace.s16,
                      AppSpace.s24,
                      stays ? 0 : AppSpace.s24 + covered,
                    ),
                    // The rows are told how much of THEIR part the keyboard covers (none over buttons that stay clear
                    // of it), and not the keyboard's whole height: a box keeps that much clear under its caret.
                    child: MediaQuery(
                      data: screen.copyWith(
                        viewInsets: screen.viewInsets.copyWith(bottom: stays ? 0 : covered),
                      ),
                      child: _column(<Widget>[
                        ...widget.children,
                        if (!stays) ...<Widget>[SizedBox(height: widget.gap), ...widget.foot],
                      ]),
                    ),
                  ),
                ),
              ),
            ),
            if (stays)
              Padding(
                padding: EdgeInsets.fromLTRB(AppSpace.s24, gap, AppSpace.s24, end + covered),
                child: _column(widget.foot, key: const Key('dash-sheet-foot')),
              ),
          ],
        );
      },
    );
  }
}

/// Something added to an open phone sheet that must be seen (a refusal, what a choice will do): as it appears, the
/// sheet scrolls just far enough to show it whole. One already in view moves nothing. Give it a new key to show it
/// again. In a desktop dialog it does nothing.
class DashShowWhenAdded extends StatefulWidget {
  const DashShowWhenAdded({required this.child, super.key});

  final Widget child;

  @override
  State<DashShowWhenAdded> createState() => _DashShowWhenAddedState();
}

class _DashShowWhenAddedState extends State<DashShowWhenAdded> {
  @override
  void initState() {
    super.initState();
    // After whatever else scrolls once this frame is laid out (core/widgets/keep_in_view.dart).
    WidgetsBinding.instance.addPostFrameCallback((_) => scheduleMicrotask(_show));
  }

  void _show() {
    if (!mounted || DashDesktop.at(context)) return;
    unawaited(
      Scrollable.ensureVisible(
        context,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : AppMotion.press,
        curve: AppMotion.moveCurve,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// What must stay in view together while the keyboard is up in a phone sheet: a box to type in and everything under
/// it down to the sheet's buttons (the count, the main button, "Cancel"), or, on a sheet whose buttons stay in view
/// anyway ([DashSheetBody.foot]), the box and the line under it ([boxAndLine]). When the keyboard comes up while the
/// box inside has it, the sheet scrolls just far enough that the bottom of this part clears the keyboard, by the same
/// amount every time ([KeepInView]). A glass sheet stays where it is and the keyboard covers its lower part; a solid
/// one rides above the keyboard.
class DashKeepInView extends ConsumerWidget {
  const DashKeepInView({required this.child, this.boxAndLine = false, super.key});

  final Widget child;

  /// True for a part that is a box and the line under it: see [KeepInView.grownShowsEnd].
  final bool boxAndLine;

  @override
  Widget build(BuildContext context, WidgetRef ref) => KeepInView(
    // Down to the end of the sheet's own bottom margin where there is room, so "Cancel" is not pressed against the
    // sheet's edge.
    margin: AppSpace.s24,
    keyboardCoversIt: ref.watch(glassModeProvider) != GlassMode.solid,
    grownShowsEnd: boxAndLine,
    child: child,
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
    this.cancelFirst = false,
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

  /// True makes "Cancel" the safe way in the desktop dialog ("Keep editing"): the dialog opens with the keyboard just
  /// before it, so the first Tab lands on it, and Enter pressed before any Tab takes it too. (Until 2026-12-17 the
  /// keyboard started ON it, so the first Tab went past it to the red button.)
  final bool cancelFirst;

  @override
  Widget build(BuildContext context) {
    if (DashDesktop.of(context)) {
      final VoidCallback? onCancel = this.onCancel;
      final Widget buttons = Padding(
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
      if (!cancelFirst || onCancel == null) return buttons;
      // The keyboard's starting place: just before the two buttons, and no stop of its own.
      return Focus(
        autofocus: true,
        skipTraversal: true,
        onKeyEvent: (FocusNode node, KeyEvent event) {
          final bool enter =
              event.logicalKey == LogicalKeyboardKey.enter || event.logicalKey == LogicalKeyboardKey.numpadEnter;
          if (event is! KeyDownEvent || !enter || !node.hasPrimaryFocus) return KeyEventResult.ignored;
          onCancel();
          return KeyEventResult.handled;
        },
        child: buttons,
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
