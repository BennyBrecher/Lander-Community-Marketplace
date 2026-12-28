// The pieces the DESKTOP layout of the dashboards is built from: things a mouse and a keyboard need and a phone does
// not. A button that shows when the mouse is over it and when the keyboard is on it, a tooltip, a menu, a panel, a
// table with a header that stays put, a scroll area whose scrollbar always shows, a stat tile, a larger bar chart,
// and the dialog that takes the place of the phone's bottom sheet.
//
// Nothing here knows what a student or a database is: the pages (dashboard_desktop_*.dart) fill these in. And
// nothing here is glass: data sits on solid white panels on the page colour (spec 3.4, 4.7).
//
// Words used here: "hover" is the mouse resting over something; "focus" is where the keyboard is (the Tab key moves
// it, Enter or Space presses what it is on); a "focus ring" is the outline drawn around the focused thing.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart' show CupertinoTextField;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart' show HardwareKeyboard, KeyDownEvent, KeyEvent, LogicalKeyboardKey;

import '../../theme/app_tokens.dart';
import '../../util/words.dart';
import '../grouped_panel.dart';
import 'dashboard_layout.dart';
import 'dashboard_parts.dart' show NamedTextField;

/// The margin each side of a desktop page's content in a window this wide.
double deskGutter(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= AppDesk.gutterRoomyFrom ? AppDesk.gutterRoomy : AppDesk.gutter;

/// True when the rail shows its words (a window from [AppDesk.railWideFrom] wide); false when it is icons only.
bool deskRailIsWide(BuildContext context) => MediaQuery.sizeOf(context).width >= AppDesk.railWideFrom;

// ─── Pressing, hovering, focusing ─────────────────────────────────────────────────────────────────────────────────

/// True while the person is working with the KEYBOARD: the last thing pressed was a key, not a mouse button. The
/// focus ring is drawn only then. It is for finding your place when you Tab about; someone who has just clicked a
/// button knows where they are, and a ring left behind by a click (or put back on a button when its dialog closes)
/// only looks like a mistake. Browsers follow the same rule.
final ValueNotifier<bool> deskKeyboardInUse = ValueNotifier<bool>(false);

/// How many pressable things are on the screen. The keyboard and the mouse are listened to while there is at least
/// one, and no longer.
int _pressablesShowing = 0;

bool _keyWasPressed(KeyEvent event) {
  if (event is KeyDownEvent) deskKeyboardInUse.value = true;
  // Never "handled": the key goes on to whatever it was meant for.
  return false;
}

void _pointerWasUsed(PointerEvent event) {
  if (event is PointerDownEvent) deskKeyboardInUse.value = false;
}

/// Starts keeping [deskKeyboardInUse] up to date for one more pressable thing.
void _watchInput() {
  _pressablesShowing += 1;
  if (_pressablesShowing > 1) return;
  HardwareKeyboard.instance.addHandler(_keyWasPressed);
  GestureBinding.instance.pointerRouter.addGlobalRoute(_pointerWasUsed);
}

/// The other half of [_watchInput], when a pressable thing leaves the screen.
void _stopWatchingInput() {
  _pressablesShowing -= 1;
  if (_pressablesShowing > 0) return;
  HardwareKeyboard.instance.removeHandler(_keyWasPressed);
  GestureBinding.instance.pointerRouter.removeGlobalRoute(_pointerWasUsed);
}

/// What a pressable thing is being shown as right now.
@immutable
class DeskStates {
  const DeskStates({required this.enabled, required this.hovered, required this.focused, required this.pressed});

  final bool enabled;
  final bool hovered;
  final bool focused;
  final bool pressed;
}

/// Anything on the desktop layout that can be pressed: it takes the pointing-hand cursor, tells [builder] when the
/// mouse is over it, can be reached with Tab and pressed with Enter or Space, and draws a focus ring while the
/// keyboard is on it. [onTap] null switches all of that off.
class DeskPressable extends StatefulWidget {
  const DeskPressable({
    required this.onTap,
    required this.builder,
    this.semantics,
    this.selected,
    this.oneOf = false,
    this.tooltip,
    this.ringRadius = _pill,
    this.ringColour = AppColors.brandBlueBright,
    this.ringInside = false,
    this.ownRing = false,
    this.autofocus = false,
    this.focusNode,
    this.focusOnPress = true,
    super.key,
  });

  final VoidCallback? onTap;
  final Widget Function(BuildContext context, DeskStates states) builder;

  /// True (the default): a click puts the keyboard here too. False leaves it where it was, for a pressable that sits
  /// beside a box being typed in on a phone, where taking the keyboard away would close the on-screen one.
  final bool focusOnPress;

  /// The keyboard's place on this, when whoever builds it needs to hold it too (a menu's button: the menu follows
  /// its button's place to know when to close). Left out, the pressable keeps one of its own.
  final FocusNode? focusNode;

  /// What a screen reader says. When given, the words drawn inside are not read a second time.
  final String? semantics;

  /// For a choice among several (a rail item, a segment): whether this one is chosen.
  final bool? selected;

  /// True for one choice of a set of which one is chosen (Lunch or Dinner): a screen reader hears it as a radio
  /// button, chosen or not. (A browser reads [selected] alone on a button as "current", not as chosen.)
  final bool oneOf;

  /// Shown in a small label when the mouse rests here: the full words of an icon-only button.
  final String? tooltip;

  /// The corner of the focus ring. The default follows a pill.
  final double ringRadius;

  /// The colour of the focus ring: the bright blue, which shows on white and on the page colour. Something drawn on a
  /// dark ground (the students' rail on the board pages) passes a colour that shows there.
  final Color ringColour;

  /// True draws the ring just inside the edge instead of outside it: for a row that fills a box which clips at its
  /// edges (a list of suggestions in a dialog), where a ring outside is cut away.
  final bool ringInside;

  /// True: [builder] draws the ring itself, where [DeskStates.focused] says (round a link's words rather than round
  /// its whole tap area, which would touch the button just above it). Nothing is drawn here then.
  final bool ownRing;
  final bool autofocus;

  static const double _pill = 999;

  @override
  State<DeskPressable> createState() => _DeskPressableState();
}

class _DeskPressableState extends State<DeskPressable> {
  FocusNode? _ownFocus;
  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());
  bool _hovered = false;
  bool _focused = false;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _watchInput();
    deskKeyboardInUse.addListener(_inputChanged);
  }

  @override
  void dispose() {
    deskKeyboardInUse.removeListener(_inputChanged);
    _stopWatchingInput();
    _ownFocus?.dispose();
    super.dispose();
  }

  /// The person moved between mouse and keyboard: the ring comes or goes on the thing the keyboard is on.
  void _inputChanged() {
    if (_focused && mounted) setState(() {});
  }

  /// The mouse came over this or left it. Read from the mouse itself, as a tooltip does, and not from Flutter's "show a
  /// hover highlight": that is off for as long as the last press was a finger's, and with a screen reader on the browser
  /// sends every click as one, so a control showed its tooltip and did not light up (2026-12-22).
  void _mouse(bool over) {
    if (_hovered != over && mounted) setState(() => _hovered = over);
  }

  void _press(bool down) {
    // A click takes the keyboard too, so Tab carries on from here and Escape closes a menu this opened.
    if (down && widget.focusOnPress) _focus.requestFocus();
    if (_pressed != down && mounted) setState(() => _pressed = down);
  }

  @override
  Widget build(BuildContext context) {
    final VoidCallback? onTap = widget.onTap;
    final bool enabled = onTap != null;
    final DeskStates states = DeskStates(
      enabled: enabled,
      hovered: enabled && _hovered,
      focused: enabled && _focused && deskKeyboardInUse.value,
      pressed: enabled && _pressed,
    );
    Widget child = FocusableActionDetector(
      enabled: enabled,
      focusNode: _focus,
      autofocus: widget.autofocus,
      mouseCursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onShowFocusHighlight: (bool on) => setState(() => _focused = on),
      // Enter and Space press it. They are listed HERE, on the button itself, so they are answered before anything
      // around it that also listens for Enter (a dialog, whose Enter presses its main button): Enter on "Cancel"
      // cancels.
      shortcuts: const <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.numpadEnter): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
      },
      actions: <Type, Action<Intent>>{ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => onTap?.call())},
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onTapDown: enabled ? (_) => _press(true) : null,
        onTapUp: enabled ? (_) => _press(false) : null,
        onTapCancel: enabled ? () => _press(false) : null,
        child: CustomPaint(
          foregroundPainter: DeskFocusRing(
            show: states.focused && !widget.ownRing,
            radius: widget.ringRadius,
            colour: widget.ringColour,
            inside: widget.ringInside,
          ),
          // The words of a button are not text to select: dragging across one must not start a selection.
          child: SelectionContainer.disabled(child: widget.builder(context, states)),
        ),
      ),
    );
    child = MouseRegion(opaque: false, onEnter: (_) => _mouse(true), onExit: (_) => _mouse(false), child: child);
    final String? tooltip = widget.tooltip;
    if (tooltip != null) child = DeskTip(message: tooltip, child: child);
    return Semantics(
      button: true,
      enabled: enabled,
      selected: widget.selected,
      checked: widget.oneOf ? widget.selected ?? false : null,
      inMutuallyExclusiveGroup: widget.oneOf ? true : null,
      label: widget.semantics,
      excludeSemantics: widget.semantics != null,
      child: child,
    );
  }
}

/// Gives the keyboard a button that already answers taps by itself (a glass button, whose press and glow are the
/// glass package's own): Tab reaches it, Enter and Space press it, and the focus ring shows around it while the
/// keyboard is on it. It adds nothing a finger or a mouse can tell, but the pointing hand. ([DeskPressable] is the
/// whole button, taps included; this is only the keyboard's half, for a button that cannot be rebuilt on it.)
/// [onPressed] null switches it off.
class KeyboardReach extends StatefulWidget {
  const KeyboardReach({
    required this.onPressed,
    required this.child,
    this.ringRadius = 999,
    this.ringColour = AppColors.brandBlueBright,
    super.key,
  });

  final VoidCallback? onPressed;
  final Widget child;

  final double ringRadius;
  final Color ringColour;

  @override
  State<KeyboardReach> createState() => _KeyboardReachState();
}

class _KeyboardReachState extends State<KeyboardReach> {
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _watchInput();
    deskKeyboardInUse.addListener(_inputChanged);
  }

  @override
  void dispose() {
    deskKeyboardInUse.removeListener(_inputChanged);
    _stopWatchingInput();
    super.dispose();
  }

  void _inputChanged() {
    if (_focused && mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final VoidCallback? onPressed = widget.onPressed;
    final bool enabled = onPressed != null;
    return FocusableActionDetector(
      enabled: enabled,
      mouseCursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onShowFocusHighlight: (bool on) => setState(() => _focused = on),
      shortcuts: const <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.numpadEnter): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
      },
      actions: <Type, Action<Intent>>{
        ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => onPressed?.call()),
      },
      child: CustomPaint(
        foregroundPainter: DeskFocusRing(
          show: enabled && _focused && deskKeyboardInUse.value,
          radius: widget.ringRadius,
          colour: widget.ringColour,
        ),
        child: widget.child,
      ),
    );
  }
}

/// The outline around the thing the keyboard is on: two points of the bright blue, a little outside it, so it shows
/// on a white panel, on the page colour, and around a solid blue button alike.
class DeskFocusRing extends CustomPainter {
  const DeskFocusRing({
    required this.show,
    required this.radius,
    this.colour = AppColors.brandBlueBright,
    this.inside = false,
  });

  final bool show;
  final double radius;
  final Color colour;

  /// True draws it as far INSIDE the edge as it is usually drawn outside it.
  final bool inside;

  @override
  void paint(Canvas canvas, Size size) {
    if (!show) return;
    const double out = AppDesk.focusGap + AppDesk.focusRing / 2;
    final Rect rect = (Offset.zero & size).inflate(inside ? -out : out);
    final double corner = math.max(0, math.min(radius + (inside ? -out : out), rect.shortestSide / 2));
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(corner)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = AppDesk.focusRing
        ..color = colour,
    );
  }

  @override
  bool shouldRepaint(DeskFocusRing old) =>
      old.show != show || old.radius != radius || old.colour != colour || old.inside != inside;
}

/// A small dark label that appears when the mouse rests on [child]: the full words of an icon, or the whole of a
/// value a table cut short.
class DeskTip extends StatelessWidget {
  const DeskTip({required this.message, required this.child, super.key});

  final String message;
  final Widget child;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: message,
    waitDuration: const Duration(milliseconds: 350),
    // The thing under it already says what it is to a screen reader.
    excludeFromSemantics: true,
    constraints: const BoxConstraints(maxWidth: 360),
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8, vertical: AppSpace.s4 + AppSpace.s2),
    decoration: const ShapeDecoration(
      color: AppColors.ink,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.tag))),
    ),
    textStyle: AppType.footnote.copyWith(color: AppColors.white),
    child: child,
  );
}

/// How a [DeskButton] is drawn.
enum DeskButtonKind {
  /// A quiet grey pill with coloured words: the usual button (Refresh, Close account, Approve).
  soft,

  /// A solid pill with white words: the one thing a page or a dialog is for (Add a college, Delete for good).
  filled,

  /// The filled button on a corkboard page's blue wall, where a blue pill would not be seen: white, with blue words.
  onBoard,

  /// Words alone, with a grey pill only under the mouse: Cancel, and links in the rail.
  plain,
}

/// A button for the desktop layout. [onTap] null greys it out.
class DeskButton extends StatelessWidget {
  const DeskButton({
    required this.label,
    required this.onTap,
    this.icon,
    this.kind = DeskButtonKind.soft,
    this.colour = AppColors.brandBlueBright,
    this.height = AppDesk.control,
    this.semantics,
    this.tooltip,
    this.autofocus = false,
    this.focusOnPress = true,
    super.key,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final DeskButtonKind kind;

  /// The colour of the words (soft, plain) or of the pill (filled): the bright blue, [AppColors.danger] for an
  /// action that takes something away, [AppColors.success] for Approve.
  final Color colour;
  final double height;
  final String? semantics;
  final String? tooltip;
  final bool autofocus;

  /// See [DeskPressable.focusOnPress].
  final bool focusOnPress;

  /// The height of the two buttons at the foot of a dialog.
  static const double dialogHeight = 44;

  @override
  Widget build(BuildContext context) {
    final bool large = height >= dialogHeight;
    final bool small = height <= AppDesk.rowControl;
    return DeskPressable(
      onTap: onTap,
      semantics: semantics ?? label,
      tooltip: tooltip,
      autofocus: autofocus,
      focusOnPress: focusOnPress,
      builder: (BuildContext context, DeskStates s) {
        final (Color fill, Color words) = switch (kind) {
          DeskButtonKind.filled when !s.enabled => (AppColors.disabledFill, AppColors.inkSecondary),
          DeskButtonKind.filled => (
            // Blue deepens under the mouse; red has its own deeper step.
            s.hovered || s.pressed
                ? (colour == AppColors.danger ? AppColors.dangerDeep : AppColors.brandBlueDeep)
                : (colour == AppColors.danger ? AppColors.danger : AppColors.brandBlue),
            AppColors.white,
          ),
          DeskButtonKind.onBoard => (
            s.hovered || s.pressed ? AppBoard.paperBlue : AppColors.white,
            s.enabled ? AppColors.brandBlue : AppColors.inkTertiary,
          ),
          DeskButtonKind.soft => (
            s.pressed ? AppColors.quietFillPressed : (s.hovered ? AppColors.quietFillHover : AppColors.quietFill),
            s.enabled ? colour : AppColors.inkTertiary,
          ),
          DeskButtonKind.plain => (
            s.pressed ? AppColors.surfaceSunken : (s.hovered ? AppColors.quietFill : AppColors.transparent),
            s.enabled ? colour : AppColors.inkTertiary,
          ),
        };
        final TextStyle style = (large ? AppType.subheadStrong : AppType.footnoteStrong).copyWith(color: words);
        return Container(
          constraints: BoxConstraints(minHeight: height, minWidth: large ? 96 : 0),
          padding: EdgeInsets.symmetric(horizontal: large ? AppSpace.s20 : (small ? AppSpace.s12 - 2 : AppSpace.s12)),
          decoration: ShapeDecoration(color: fill, shape: const StadiumBorder()),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Icon(icon, size: AppSpace.s16, color: words),
                const SizedBox(width: AppSpace.s4 + AppSpace.s2),
              ],
              Flexible(
                child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// A round button that is an icon alone. Its words are in [label]: read out by a screen reader, and shown as a
/// tooltip when the mouse rests on it.
class DeskIconButton extends StatelessWidget {
  const DeskIconButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.tooltip,
    this.colour = AppColors.inkSecondary,
    this.size = AppDesk.rowControl,
    super.key,
  });

  final IconData icon;
  final String label;

  /// The words of the tooltip, when they should differ from what a screen reader says.
  final String? tooltip;
  final VoidCallback? onTap;
  final Color colour;
  final double size;

  @override
  Widget build(BuildContext context) => DeskPressable(
    onTap: onTap,
    semantics: label,
    tooltip: tooltip ?? label,
    builder: (BuildContext context, DeskStates s) => Container(
      width: size,
      height: size,
      decoration: ShapeDecoration(
        // Greyed out: no disc under the icon, so a button that does nothing does not look like one that does.
        color: !s.enabled
            ? AppColors.transparent
            : (s.pressed ? AppColors.quietFillPressed : (s.hovered ? AppColors.quietFillHover : AppColors.quietFill)),
        shape: const CircleBorder(),
      ),
      child: Icon(icon, size: AppSpace.s16 + AppSpace.s2, color: s.enabled ? colour : AppColors.inkTertiary),
    ),
  );
}

/// A box to type in, sized for a mouse: 40 tall, its outline darker under the mouse and bright blue (and thicker)
/// while it is being typed in, red when what was typed was refused. [leading] puts a small icon inside its left end
/// (the search box's magnifying glass).
class DeskTextBox extends StatefulWidget {
  const DeskTextBox({
    required this.controller,
    required this.placeholder,
    this.onChanged,
    this.onSubmitted,
    this.obscure = false,
    this.error = false,
    this.keyboard,
    this.action,
    this.autofocus = false,
    this.leading,
    this.trailing,
    this.focusNode,
    this.lines = 1,
    this.grows = true,
    this.semanticsLabel,
    super.key,
  });

  final TextEditingController controller;
  final String placeholder;

  /// What a screen reader calls the box; given, its grey example is not read (NamedTextField, dashboard_parts.dart).
  final String? semanticsLabel;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool obscure;
  final bool error;
  final TextInputType? keyboard;
  final TextInputAction? action;
  final bool autofocus;
  final IconData? leading;

  /// Something small inside the box's right end (a search box's "clear" button).
  final Widget? trailing;

  /// The keyboard's place in the box, when the page that builds it needs to hold it too (Home's search box: the page
  /// follows whether it is being typed in). Left out, the box keeps one of its own.
  final FocusNode? focusNode;

  /// More than 1 makes it a box for a sentence or two: that many lines tall, Enter starts a new line.
  final int lines;

  /// True (the default): a box of more than 1 line grows by up to 3 more as more is typed. False keeps it [lines]
  /// tall, scrolling inside, so nothing under it or around it moves while it is typed in.
  final bool grows;

  @override
  State<DeskTextBox> createState() => _DeskTextBoxState();
}

class _DeskTextBoxState extends State<DeskTextBox> {
  FocusNode? _ownFocus;
  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());
  bool _hovered = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_redraw);
  }

  @override
  void didUpdateWidget(DeskTextBox old) {
    super.didUpdateWidget(old);
    if (old.focusNode != widget.focusNode) {
      (old.focusNode ?? _ownFocus)?.removeListener(_redraw);
      _focus.addListener(_redraw);
    }
  }

  @override
  void dispose() {
    _focus.removeListener(_redraw);
    _ownFocus?.dispose();
    super.dispose();
  }

  void _redraw() {
    if (mounted) setState(() {});
  }

  /// Enter was pressed. Flutter takes the keyboard out of a box at Enter, as a phone puts its keyboard down. With a
  /// real keyboard that is in the way: after a search you carry on typing to narrow it, and after a refused entry
  /// you type again. So once Enter has done its work the box takes the keyboard back, if it is still on the page.
  ///
  /// Not while a screen reader is driving the page: there the browser's own text box is tied to the reader's
  /// cursor, and taking the keyboard back was seen (in Chrome, 2026-12-02) to leave the box looking ready while
  /// typing went nowhere. A screen reader's user gets Flutter's plain behaviour instead.
  void _submitted(String typed) {
    widget.onSubmitted?.call(typed);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !SemanticsBinding.instance.semanticsEnabled) _focus.requestFocus();
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool typing = _focus.hasFocus;
    final BorderSide outline = widget.error
        ? const BorderSide(color: AppColors.danger, width: AppGate.errorOutline)
        : typing
        ? const BorderSide(color: AppColors.brandBlueBright, width: AppDesk.focusRing)
        : BorderSide(color: _hovered ? AppColors.inkSecondary : AppColors.fieldBorder);
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      // DecoratedBox, not Container: a Container moves its content in by the outline's width, so the typed words
      // would shift a point when the outline thickens.
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: AppColors.surface,
          shape: RoundedSuperellipseBorder(
            borderRadius: const BorderRadius.all(Radius.circular(AppRadius.thumb)),
            side: outline,
          ),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppDesk.field),
          child: Row(
            children: <Widget>[
              if (widget.leading != null)
                Padding(
                  padding: const EdgeInsets.only(left: AppSpace.s12),
                  child: Icon(widget.leading, size: AppSpace.s16 + AppSpace.s2, color: AppColors.inkTertiary),
                ),
              Expanded(
                // The box and [trailing] are each their own entry in what a screen reader reads. Without this, a
                // button appearing at the first letter (the search box's cross) turned the entry around the box into
                // that button. The browser then rebuilt it, the box lost the keyboard for a moment, and came back
                // with its text selected, so the second letter replaced the first.
                child: Semantics(
                  container: true,
                  child: NamedTextField(
                    label: widget.semanticsLabel,
                    placeholder: widget.placeholder,
                    placeholderStyle: AppType.subhead.copyWith(color: AppColors.inkTertiary),
                    padding: EdgeInsets.fromLTRB(
                      widget.leading == null ? AppSpace.s12 : AppSpace.s8,
                      AppSpace.s8 + AppSpace.s2,
                      AppSpace.s12,
                      AppSpace.s8 + AppSpace.s2,
                    ),
                    controller: widget.controller,
                    multiLine: widget.lines > 1,
                    field: (String? shown) => CupertinoTextField(
                      controller: widget.controller,
                      focusNode: _focus,
                      autofocus: widget.autofocus,
                      onChanged: widget.onChanged,
                      onSubmitted: _submitted,
                      placeholder: shown,
                      placeholderStyle: AppType.subhead.copyWith(color: AppColors.inkTertiary),
                      style: AppType.subhead,
                      cursorColor: AppColors.brandBlue,
                      keyboardType: widget.lines > 1 ? TextInputType.multiline : widget.keyboard,
                      textInputAction: widget.lines > 1 ? TextInputAction.newline : widget.action,
                      obscureText: widget.obscure,
                      minLines: widget.lines > 1 ? widget.lines : null,
                      maxLines: widget.lines > 1 ? widget.lines + (widget.grows ? 3 : 0) : 1,
                      // Nothing typed into a one-line dashboard box is prose: no spell-check, no suggestions, no
                      // capitals added.
                      autocorrect: widget.lines > 1,
                      enableSuggestions: widget.lines > 1,
                      textCapitalization: widget.lines > 1 ? TextCapitalization.sentences : TextCapitalization.none,
                      padding: EdgeInsets.fromLTRB(
                        widget.leading == null ? AppSpace.s12 : AppSpace.s8,
                        AppSpace.s8 + AppSpace.s2,
                        AppSpace.s12,
                        AppSpace.s8 + AppSpace.s2,
                      ),
                      // No box of its own: the white box around it is the box.
                      decoration: null,
                    ),
                  ),
                ),
              ),
              if (widget.trailing != null) Semantics(container: true, child: widget.trailing),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── A menu ───────────────────────────────────────────────────────────────────────────────────────────────────────

/// One line of a [DeskMenuButton]'s menu.
@immutable
class DeskMenuItem {
  const DeskMenuItem({required this.label, required this.onTap, this.key, this.selected = false});

  final String label;
  final VoidCallback? onTap;
  final Key? key;

  /// True puts a tick before it: the choice in force.
  final bool selected;
}

/// A button that opens a short menu under itself: the college a table is narrowed to, a student's role. With the
/// keyboard: Enter opens it, the arrow keys move through it, Enter chooses, Escape closes it, and Tab leaves it
/// (closing it). Flutter's own menu does all of that once it is told where its button's place for the keyboard is.
class DeskMenuButton extends StatefulWidget {
  const DeskMenuButton({
    required this.label,
    required this.items,
    this.lead,
    this.semantics,
    this.height = AppDesk.control,
    this.maxWidth = 240,
    this.quiet = false,
    super.key,
  });

  /// True draws the button's grey pill only under the mouse (or while its menu is open): for a menu in every row of
  /// a table, where a column of pills would shout. The small arrow still says it opens.
  final bool quiet;

  /// The words on the button: what is chosen now.
  final String label;

  /// Quiet words before it, saying what the menu chooses ("College").
  final String? lead;
  final List<DeskMenuItem> items;
  final String? semantics;
  final double height;
  final double maxWidth;

  @override
  State<DeskMenuButton> createState() => _DeskMenuButtonState();
}

class _DeskMenuButtonState extends State<DeskMenuButton> {
  final FocusNode _button = FocusNode();

  /// The keyboard's place on the menu's first line, so the down arrow on the button can go straight to it.
  final FocusNode _firstLine = FocusNode();
  final MenuController _menu = MenuController();

  @override
  void initState() {
    super.initState();
    _button.addListener(_keyboardLeftTheButton);
  }

  @override
  void dispose() {
    _button
      ..removeListener(_keyboardLeftTheButton)
      ..dispose();
    _firstLine.dispose();
    super.dispose();
  }

  /// Tab (or a click elsewhere) took the keyboard off the button while its menu was open: unless it went INTO the
  /// menu, the menu closes. A menu left hanging open over the table, with the keyboard somewhere else, is a trap.
  void _keyboardLeftTheButton() {
    if (_button.hasFocus || !_menu.isOpen) return;
    // Asked a moment later, once the keyboard has arrived wherever it was going.
    scheduleMicrotask(() {
      if (!mounted || !_menu.isOpen || _button.hasFocus) return;
      final BuildContext? at = FocusManager.instance.primaryFocus?.context;
      final bool inTheMenu = at != null && at.findAncestorWidgetOfExactType<MenuItemButton>() != null;
      if (!inTheMenu) _menu.close();
    });
  }

  /// The down arrow on the button: opens the menu if it is closed, and puts the keyboard on its first line.
  void _intoTheMenu(MenuController menu) {
    if (menu.isOpen) {
      _firstLine.requestFocus();
      return;
    }
    menu.open();
    // The lines exist once the menu has been drawn, a frame from now.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && menu.isOpen) _firstLine.requestFocus();
    });
  }

  @override
  Widget build(BuildContext context) {
    final String label = widget.label;
    final String? lead = widget.lead;
    final double height = widget.height;
    final bool small = height <= AppDesk.rowControl;
    return MenuAnchor(
      controller: _menu,
      childFocusNode: _button,
      alignmentOffset: const Offset(0, AppSpace.s4),
      style: const MenuStyle(
        backgroundColor: WidgetStatePropertyAll<Color>(AppColors.surface),
        surfaceTintColor: WidgetStatePropertyAll<Color>(AppColors.transparent),
        shadowColor: WidgetStatePropertyAll<Color>(AppColors.shadowBase),
        elevation: WidgetStatePropertyAll<double>(6),
        padding: WidgetStatePropertyAll<EdgeInsetsGeometry>(EdgeInsets.symmetric(vertical: AppSpace.s4 + AppSpace.s2)),
        shape: WidgetStatePropertyAll<OutlinedBorder>(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(AppRadius.thumb)),
            side: BorderSide(color: AppColors.separator),
          ),
        ),
      ),
      menuChildren: <Widget>[
        for (final DeskMenuItem item in widget.items)
          MenuItemButton(
            key: item.key,
            focusNode: identical(item, widget.items.first) ? _firstLine : null,
            onPressed: item.onTap,
            style: ButtonStyle(
              minimumSize: const WidgetStatePropertyAll<Size>(Size(184, AppDesk.control)),
              padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(EdgeInsets.symmetric(horizontal: AppSpace.s12)),
              textStyle: const WidgetStatePropertyAll<TextStyle>(AppType.subhead),
              foregroundColor: WidgetStateProperty.resolveWith<Color>(
                (Set<WidgetState> s) => s.contains(WidgetState.disabled) ? AppColors.inkTertiary : AppColors.ink,
              ),
              iconColor: const WidgetStatePropertyAll<Color>(AppColors.brandBlue),
              overlayColor: WidgetStateProperty.resolveWith<Color>(
                (Set<WidgetState> s) => s.contains(WidgetState.focused) ? AppColors.rowHover : AppColors.quietFill,
              ),
              mouseCursor: WidgetStateProperty.resolveWith<MouseCursor>(
                (Set<WidgetState> s) =>
                    s.contains(WidgetState.disabled) ? SystemMouseCursors.basic : SystemMouseCursors.click,
              ),
            ),
            // The tick's room is kept on every line, so the words line up whichever is chosen.
            leadingIcon: Icon(
              AppIcons.tick,
              size: AppSpace.s16,
              color: item.selected ? AppColors.brandBlue : AppColors.transparent,
            ),
            child: Text(item.label),
          ),
      ],
      builder: (BuildContext context, MenuController menu, Widget? _) => CallbackShortcuts(
        bindings: <ShortcutActivator, VoidCallback>{
          const SingleActivator(LogicalKeyboardKey.arrowDown): () => _intoTheMenu(menu),
        },
        child: DeskPressable(
          focusNode: _button,
          onTap: () => menu.isOpen ? menu.close() : menu.open(),
          semantics: widget.semantics ?? (lead == null ? label : '$lead: $label'),
          builder: (BuildContext context, DeskStates s) => Container(
            constraints: BoxConstraints(minHeight: height, maxWidth: widget.maxWidth),
            padding: EdgeInsets.only(left: small ? AppSpace.s12 - 2 : AppSpace.s12, right: AppSpace.s8),
            decoration: ShapeDecoration(
              color: s.pressed || menu.isOpen
                  ? (widget.quiet ? AppColors.separator : AppColors.quietFillPressed)
                  : s.hovered
                      ? (widget.quiet ? AppColors.surfaceSunken : AppColors.quietFillHover)
                      : (widget.quiet ? AppColors.transparent : AppColors.quietFill),
              shape: const StadiumBorder(),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (lead != null) ...<Widget>[
                  Text(lead, style: AppType.footnote),
                  const SizedBox(width: AppSpace.s4 + AppSpace.s2),
                ],
                Flexible(
                  child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppType.footnoteStrong),
                ),
                const SizedBox(width: AppSpace.s2),
                const Icon(AppIcons.menuDown, size: AppSpace.s16 + AppSpace.s2, color: AppColors.inkSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One choice of a [DeskSegmented].
@immutable
class DeskSegment {
  const DeskSegment({required this.label, required this.selected, required this.onTap, this.key});

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Key? key;
}

/// A chosen thing's tick and its words, as wide whether it is chosen or not: the width of the tick, the gap and the
/// words is always kept, and the words alone sit in the middle of it when there is no tick. So a chip or a segment
/// never changes width when it is chosen, and nothing after it moves.
class SameWidthChosen extends StatelessWidget {
  const SameWidthChosen({required this.chosen, required this.tick, required this.gap, required this.label, super.key});

  final bool chosen;
  final Widget tick;
  final double gap;
  final Widget label;

  @override
  Widget build(BuildContext context) {
    final Widget both = Row(mainAxisSize: MainAxisSize.min, children: <Widget>[tick, SizedBox(width: gap), label]);
    return Stack(
      alignment: Alignment.center,
      children: <Widget>[
        // Sets the width; never seen, never read out.
        if (!chosen) ExcludeSemantics(child: Visibility.maintain(visible: false, child: both)),
        if (chosen) both else label,
      ],
    );
  }
}

/// A few choices side by side in one grey pill, the chosen one solid blue with a tick (a choice never depends on
/// colour alone, spec 7): "Up and unlisted | Up | Unlisted".
class DeskSegmented extends StatelessWidget {
  const DeskSegmented({required this.segments, super.key});

  final List<DeskSegment> segments;

  @override
  Widget build(BuildContext context) => Container(
    height: AppDesk.control,
    padding: const EdgeInsets.all(AppSpace.s2),
    decoration: const ShapeDecoration(color: AppColors.quietFill, shape: StadiumBorder()),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (final DeskSegment segment in segments)
          DeskPressable(
            key: segment.key,
            onTap: segment.onTap,
            semantics: segment.label,
            selected: segment.selected,
            builder: (BuildContext context, DeskStates s) {
              final Color words = segment.selected ? AppColors.white : AppColors.ink;
              return Container(
                height: AppDesk.control - 2 * AppSpace.s2,
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12),
                decoration: ShapeDecoration(
                  color: segment.selected
                      ? AppColors.brandBlue
                      : (s.hovered ? AppColors.surfaceSunken : AppColors.transparent),
                  shape: const StadiumBorder(),
                ),
                // As wide chosen as not (the tick's room is kept), so choosing one never moves the others.
                child: SameWidthChosen(
                  chosen: segment.selected,
                  tick: Icon(AppIcons.tick, size: AppSpace.s12 + AppSpace.s2, color: words),
                  gap: AppSpace.s4,
                  label: Text(segment.label, style: AppType.footnoteStrong.copyWith(color: words)),
                ),
              );
            },
          ),
      ],
    ),
  );
}

// ─── Panels and facts ─────────────────────────────────────────────────────────────────────────────────────────────

/// A white panel with its title INSIDE it, rows with thin lines between them, and an optional quiet sentence at its
/// foot. The desktop's version of a dashboard card (on a phone the title sits above the box and the sentence under
/// it; in a grid of panels both would float loose between neighbours).
class DeskPanel extends StatelessWidget {
  const DeskPanel({
    required this.children,
    this.title,
    this.trailing,
    this.note,
    this.dividers = true,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpace.s16),
    super.key,
  });

  final String? title;

  /// Something at the right end of the title's row: a status chip, a small button.
  final Widget? trailing;
  final List<Widget> children;
  final String? note;
  final bool dividers;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const ShapeDecoration(
      color: AppColors.surface,
      shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.field))),
    ),
    // Tab finishes one panel's buttons before it goes on to the next panel's, wherever the panels sit in the grid.
    child: FocusTraversalGroup(
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (title != null) ...<Widget>[
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppDesk.tableRow),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Semantics(header: true, child: Text(title!, style: AppType.subheadStrong)),
                    ),
                    if (trailing != null) ...<Widget>[const SizedBox(width: AppSpace.s8), trailing!],
                  ],
                ),
              ),
              const PanelDivider(),
            ],
            for (int i = 0; i < children.length; i++) ...<Widget>[
              if (i > 0 && dividers) const PanelDivider(),
              children[i],
            ],
            if (note != null) ...<Widget>[
              const PanelDivider(),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
                child: Text(note!, style: AppType.footnote),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

/// One fact on a desktop panel: a quiet label on the left, its value on the right, in a row short enough for a
/// mouse. (The phone's row, core/widgets/grouped_panel.dart FactRow, is taller and set larger, for a thumb.)
class DeskFact extends StatelessWidget {
  const DeskFact({required this.label, required this.value, super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppDesk.factRow),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints box) => Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // The label keeps its own width, up to three fifths of the row: in a narrow panel that keeps a label of
              // a few words on one line ("Processor credits saved up"), and the value still has room.
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: box.maxWidth * 0.6),
                child: Text(label, style: AppType.footnote),
              ),
              const SizedBox(width: AppSpace.s16),
              Expanded(
                child: Text(value, textAlign: TextAlign.end, style: AppType.footnoteStrong),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Panels in [columns] columns of equal width. They are dealt out in order, each going under whichever column is
/// SHORTEST so far (the leftmost when level), so a short panel beside a tall one is followed by the next panel and
/// not by a hole. The same rule the dashboard's two columns used before it had a desktop layout of its own.
class DeskMasonry extends MultiChildRenderObjectWidget {
  const DeskMasonry({required this.columns, required super.children, this.gap = AppSpace.s16, super.key});

  final int columns;
  final double gap;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderMasonry(columns: columns, gap: gap);

  @override
  void updateRenderObject(BuildContext context, covariant RenderObject renderObject) {
    (renderObject as _RenderMasonry)
      ..columns = columns
      ..gap = gap;
  }
}

class _MasonryParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderMasonry extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _MasonryParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _MasonryParentData> {
  _RenderMasonry({required int columns, required double gap})
    // ignore: prefer_initializing_formals
    : _columns = columns,
      // ignore: prefer_initializing_formals
      _gap = gap;

  int _columns;
  int get columns => _columns;
  set columns(int value) {
    if (value == _columns) return;
    _columns = value;
    markNeedsLayout();
  }

  double _gap;
  double get gap => _gap;
  set gap(double value) {
    if (value == _gap) return;
    _gap = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _MasonryParentData) child.parentData = _MasonryParentData();
  }

  @override
  void performLayout() {
    final int count = math.max(1, _columns);
    final double columnWidth = (constraints.maxWidth - _gap * (count - 1)) / count;
    final BoxConstraints forPanel = BoxConstraints.tightFor(width: columnWidth);
    // Where the next panel would start in each column.
    final List<double> next = List<double>.filled(count, 0);
    RenderBox? panel = firstChild;
    while (panel != null) {
      panel.layout(forPanel, parentUsesSize: true);
      int column = 0;
      for (int i = 1; i < count; i++) {
        if (next[i] < next[column]) column = i;
      }
      final _MasonryParentData place = panel.parentData! as _MasonryParentData;
      place.offset = Offset(column * (columnWidth + _gap), next[column]);
      next[column] += panel.size.height + _gap;
      panel = place.nextSibling;
    }
    final double tallest = next.reduce(math.max);
    size = constraints.constrain(Size(constraints.maxWidth, tallest > 0 ? tallest - _gap : 0));
  }

  @override
  void paint(PaintingContext context, Offset offset) => defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}

/// [children] side by side in [columns] equal columns, [gap] apart, each row as tall as its tallest child; a last
/// row with fewer children keeps the same column width. For things that should line up in rows (stat tiles, charts).
class DeskGrid extends StatelessWidget {
  const DeskGrid({required this.columns, required this.children, this.gap = AppSpace.s16, super.key});

  final int columns;
  final List<Widget> children;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final List<Widget> rows = <Widget>[];
    for (int start = 0; start < children.length; start += columns) {
      if (start > 0) rows.add(SizedBox(height: gap));
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (int i = start; i < start + columns; i++) ...<Widget>[
                if (i > start) SizedBox(width: gap),
                Expanded(child: i < children.length ? children[i] : const SizedBox.shrink()),
              ],
            ],
          ),
        ),
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: rows);
  }
}

// ─── Scrolling ────────────────────────────────────────────────────────────────────────────────────────────────────

/// A scrolling area whose scrollbar ALWAYS shows while there is more than fits (a phone hides its scrollbar; with a
/// mouse it is how you see there is more, and how far along you are).
class DeskScroll extends StatefulWidget {
  const DeskScroll({required this.child, this.padding = EdgeInsets.zero, super.key});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  State<DeskScroll> createState() => _DeskScrollState();
}

class _DeskScrollState extends State<DeskScroll> {
  final ScrollController _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScrollConfiguration(
    // Flutter would add a scrollbar of its own on a desktop: this area draws the one below instead.
    behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
    child: RawScrollbar(
      controller: _controller,
      thumbVisibility: true,
      thumbColor: AppColors.scrollThumb,
      thickness: AppSpace.s8,
      radius: const Radius.circular(AppSpace.s4),
      crossAxisMargin: AppSpace.s2,
      mainAxisMargin: AppSpace.s4,
      child: SingleChildScrollView(controller: _controller, padding: widget.padding, child: widget.child),
    ),
  );
}

// ─── Tables ───────────────────────────────────────────────────────────────────────────────────────────────────────

/// One column of a [DeskTable]: its heading, how wide it is, and how to draw one row's cell.
@immutable
class DeskColumn<R> {
  const DeskColumn({required this.label, required this.cell, this.width, this.flex = 1, this.end = false});

  final String label;

  /// A fixed width in points. Null lets the column share what the fixed ones leave, by [flex].
  final double? width;
  final int flex;

  /// True sets the cell (and its heading) against the column's right edge: numbers, and the actions.
  final bool end;
  final Widget Function(BuildContext context, R row) cell;
}

/// A table: a toolbar ([above]), a header row that stays put, and rows that scroll under it. Rows are short, the
/// one under the mouse is tinted, and the text in them can be selected and copied (the page puts a selection area
/// around its content).
///
/// With [fill] the table is given the height the page has left: it is as tall as its rows up to that, and scrolls
/// inside itself beyond it. Without, it is as tall as its rows and the page around it scrolls.
class DeskTable<R> extends StatelessWidget {
  const DeskTable({
    required this.columns,
    required this.rows,
    required this.rowKey,
    this.above,
    this.instead,
    this.below,
    this.fill = true,
    this.top = false,
    super.key,
  });

  final List<DeskColumn<R>> columns;
  final List<R> rows;
  final Key Function(R row) rowKey;

  /// The toolbar: search, filters, the count.
  final Widget? above;

  /// Shown in place of the header and rows: "loading", the problem, the empty sentence.
  final Widget? instead;

  /// Under the last row, scrolling with the rows: "Show 50 older lines".
  final Widget? below;
  final bool fill;

  /// True sets each row's cells against the row's top edge, for a table whose first cell runs to several lines.
  final bool top;

  @override
  Widget build(BuildContext context) {
    final Widget? above = this.above;
    final Widget? instead = this.instead;
    final Widget? below = this.below;
    final Widget body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (int i = 0; i < rows.length; i++) ...<Widget>[
          if (i > 0) const PanelDivider(),
          _DeskRow(
            key: rowKey(rows[i]),
            top: top,
            cells: <Widget>[for (final DeskColumn<R> c in columns) _placed(c, c.cell(context, rows[i]))],
          ),
        ],
        if (below != null) ...<Widget>[const PanelDivider(), below],
      ],
    );
    return ClipRSuperellipse(
      borderRadius: const BorderRadius.all(Radius.circular(AppRadius.field)),
      child: ColoredBox(
        color: AppColors.surface,
        // Tab: the toolbar first, then the rows, however far the rows have been scrolled.
        child: DeskTabOrder(
          builder: (Widget Function(int order, Widget child) part) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (above != null) ...<Widget>[part(0, above), const PanelDivider()],
              if (instead != null)
                part(
                  1,
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppDesk.tableSide),
                    child: instead,
                  ),
                )
              else ...<Widget>[
                _header(),
                const PanelDivider(),
                if (fill) Flexible(child: part(1, DeskScroll(child: body))) else part(1, body),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// A cell (or a heading) at its column's width and against its column's edge.
  Widget _placed(DeskColumn<R> column, Widget child) {
    final Widget aligned = Align(
      alignment: column.end ? Alignment.centerRight : Alignment.centerLeft,
      widthFactor: column.width == null ? null : 1,
      child: child,
    );
    final double? width = column.width;
    return width == null ? Expanded(flex: column.flex, child: aligned) : SizedBox(width: width, child: aligned);
  }

  Widget _header() => ColoredBox(
    color: AppColors.surface,
    child: SizedBox(
      height: AppDesk.tableHead,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppDesk.tableSide),
        child: Row(
          children: <Widget>[
            for (int i = 0; i < columns.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(width: AppDesk.tableGap),
              _placed(
                columns[i],
                Text(
                  columns[i].label.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.kicker,
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

class _DeskRow extends StatefulWidget {
  const _DeskRow({required this.cells, required this.top, super.key});

  final List<Widget> cells;
  final bool top;

  @override
  State<_DeskRow> createState() => _DeskRowState();
}

class _DeskRowState extends State<_DeskRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) => MouseRegion(
    onEnter: (_) => setState(() => _hovered = true),
    onExit: (_) => setState(() => _hovered = false),
    child: ColoredBox(
      color: _hovered ? AppColors.rowHover : AppColors.transparent,
      child: DeskRowHover(
        hovered: _hovered,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppDesk.tableRow),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppDesk.tableSide, vertical: AppSpace.s8 - 1),
            child: Row(
              crossAxisAlignment: widget.top ? CrossAxisAlignment.start : CrossAxisAlignment.center,
              children: <Widget>[
                for (int i = 0; i < widget.cells.length; i++) ...<Widget>[
                  if (i > 0) const SizedBox(width: AppDesk.tableGap),
                  widget.cells[i],
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Whether the table row around is tinted because the mouse is over it. A grey chip in the row ("Removed",
/// "Unlisted") reads it to darken its own fill, which is otherwise all but the tint's colour.
class DeskRowHover extends InheritedWidget {
  const DeskRowHover({required this.hovered, required super.child, super.key});

  final bool hovered;

  static bool of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<DeskRowHover>()?.hovered ?? false;

  @override
  bool updateShouldNotify(DeskRowHover old) => old.hovered != hovered;
}

/// Words in a table cell, on at most [maxLines] lines. When they do not fit they end in "…", and the whole of them
/// shows in a tooltip when the mouse rests there.
class DeskClip extends StatelessWidget {
  const DeskClip(this.text, {this.style = AppType.footnote, this.maxLines = 1, super.key});

  final String text;
  final TextStyle style;
  final int maxLines;

  /// The style of a cell's main words, and of its quieter second line.
  static final TextStyle strong = AppType.footnoteStrong;
  static final TextStyle plain = AppType.footnote.copyWith(color: AppColors.ink);
  static const TextStyle quiet = AppType.caption;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (BuildContext context, BoxConstraints box) {
      // Measure the words at the width the cell has, to know whether they were cut.
      final TextPainter painter = TextPainter(
        text: TextSpan(text: text, style: DefaultTextStyle.of(context).style.merge(style)),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: maxLines,
      )..layout(maxWidth: box.maxWidth);
      final bool cut = painter.didExceedMaxLines;
      painter.dispose();
      final Widget words = Text(text, maxLines: maxLines, overflow: TextOverflow.ellipsis, style: style);
      return cut ? DeskTip(message: text, child: words) : words;
    },
  );
}

/// A cell of two lines: the row's name, and one quieter line under it (a student's email, a listing's seller).
class DeskTwoLines extends StatelessWidget {
  const DeskTwoLines({
    required this.first,
    required this.second,
    this.after = const <Widget>[],
    this.firstLines = 1,
    this.secondLines = 1,
    super.key,
  });

  final String first;
  final String? second;

  /// How many lines the second may wrap to before it is cut (an invited person's long email, 2026-12-20).
  final int secondLines;

  /// How many lines the first may wrap to before it is cut (a service's name takes two in a narrow column).
  final int firstLines;

  /// Chips after the first line's words ("Closed", "Demo seller").
  final List<Widget> after;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      if (after.isEmpty)
        DeskClip(first, style: DeskClip.strong, maxLines: firstLines)
      else
        // With chips: side by side while there is room; in a narrow column the chips drop to a line of their own
        // and the row grows, so neither the name nor a chip's words are cut.
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints box) => Wrap(
            spacing: AppSpace.s8,
            runSpacing: AppSpace.s2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: box.maxWidth),
                child: DeskClip(first, style: DeskClip.strong, maxLines: firstLines),
              ),
              ...after,
            ],
          ),
        ),
      if (second != null) DeskClip(second!, style: DeskClip.quiet, maxLines: secondLines),
    ],
  );
}

/// A cell of two lines against the column's right edge: a number, and a quieter one under it ("214" over "61"). For a
/// column set with `end: true`.
class DeskEndTwoLines extends StatelessWidget {
  const DeskEndTwoLines({required this.first, required this.second, super.key});

  final String first;
  final String second;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.end,
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      DeskClip(first, style: DeskClip.plain),
      DeskClip(second, style: DeskClip.quiet),
    ],
  );
}

/// The actions at the end of a table row: the soft ones, then a thin upright line, then the one that removes
/// something, in red. The line keeps the red one apart, so it is never pressed for its neighbour.
class DeskRowActions extends StatelessWidget {
  const DeskRowActions({this.soft = const <Widget>[], this.softShares, this.danger, super.key});

  final List<Widget> soft;

  /// How the soft ones share the room, one number for each: for a row where one has many more words than the other
  /// ("Unlist" and "Cancel auction…"). Null shares it equally.
  final List<int>? softShares;
  final Widget? danger;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      // Flexible: with very large text a button gives up some of its words ("Close acc…") rather than push the red
      // one out of the row.
      for (int i = 0; i < soft.length; i++) ...<Widget>[
        if (i > 0) const SizedBox(width: AppSpace.s8),
        Flexible(flex: softShares?[i] ?? 1, child: soft[i]),
      ],
      if (danger != null) ...<Widget>[
        if (soft.isNotEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpace.s8),
            child: SizedBox(
              width: 1,
              height: AppSpace.s20,
              child: ColoredBox(color: AppColors.separator),
            ),
          ),
        danger!,
      ],
    ],
  );
}

/// The strip at the top of a table: its controls at the left (they wrap onto a second line in a narrow window), and
/// the count of what is listed at the right.
class DeskToolbar extends StatelessWidget {
  const DeskToolbar({required this.children, this.count, super.key});

  final List<Widget> children;

  /// "17 students".
  final String? count;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppDesk.tableSide, vertical: AppSpace.s12),
    child: Row(
      children: <Widget>[
        Expanded(
          child: Wrap(
            spacing: AppSpace.s8,
            runSpacing: AppSpace.s8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: children,
          ),
        ),
        if (count != null) ...<Widget>[
          const SizedBox(width: AppSpace.s16),
          Semantics(liveRegion: true, child: Text(count!, style: AppType.footnote)),
        ],
      ],
    ),
  );
}

// ─── The Overview's tiles and charts ──────────────────────────────────────────────────────────────────────────────

/// How many lines the labels of the [DeskTile]s under it may take (one unless a page says more). With more than one,
/// every tile keeps room for that many, so the figures of a row of tiles stay on one line even where only one label
/// needed the second ("WAITING FOR" over "YOUR REPLY" in a narrow tile).
class DeskTileLabelLines extends InheritedWidget {
  const DeskTileLabelLines({required this.lines, required super.child, super.key});

  final int lines;

  static int of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DeskTileLabelLines>()?.lines ?? 1;

  @override
  bool updateShouldNotify(DeskTileLabelLines old) => old.lines != lines;
}

/// One stat tile: a small label, one large value, a line of detail, and the whole tile opens the section it is
/// about. [bad] paints the value red (the words still say what is wrong: colour is never the only signal). A tile
/// with nothing behind it ([onOpen] null) is only read: it has no arrow and cannot be pressed.
class DeskTile extends StatelessWidget {
  const DeskTile({
    required this.label,
    required this.value,
    required this.icon,
    this.onOpen,
    this.opens,
    this.detail,
    this.bad = false,
    this.child,
    super.key,
  }) : assert((onOpen == null) == (opens == null), 'a tile that opens a section names it, and only such a tile does');

  final String label;
  final String value;
  final IconData icon;
  final String? detail;
  final bool bad;

  /// In place of [value] and [detail]: "loading", or a problem with its own button.
  final Widget? child;
  final VoidCallback? onOpen;

  /// The section's name, for the screen reader and the tooltip: "Open Health".
  final String? opens;

  /// The label in capitals on [lines] lines at most, its last two words kept together. With more than one line, the
  /// room for all of them is kept even when the label needs fewer.
  Widget _label(int lines) {
    final Widget words = Text(
      keepLastTwo(label.toUpperCase()),
      maxLines: lines,
      overflow: TextOverflow.ellipsis,
      style: AppType.kicker,
    );
    if (lines <= 1) return words;
    return Stack(
      children: <Widget>[
        ExcludeSemantics(
          child: Visibility.maintain(
            visible: false,
            child: Text(List<String>.filled(lines, ' ').join('\n'), maxLines: lines, style: AppType.kicker),
          ),
        ),
        words,
      ],
    );
  }

  @override
  Widget build(BuildContext context) => DeskPressable(
    onTap: onOpen,
    ringRadius: AppRadius.field,
    semantics: child == null ? '$label: $value. ${detail ?? ''}${opens == null ? '' : ' Open $opens.'}' : null,
    builder: (BuildContext context, DeskStates s) => DecoratedBox(
      decoration: ShapeDecoration(
        color: AppColors.surface,
        shadows: s.hovered ? AppShadows.solidChrome : null,
        shape: const RoundedSuperellipseBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.field))),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppDesk.tile),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Icon(icon, size: AppSpace.s16, color: AppColors.inkSecondary),
                  const SizedBox(width: AppSpace.s4 + AppSpace.s2),
                  Expanded(child: _label(DeskTileLabelLines.of(context))),
                  if (onOpen != null)
                    Icon(
                      AppIcons.chevron,
                      size: AppSpace.s16 + AppSpace.s2,
                      color: s.hovered || s.focused ? AppColors.brandBlueBright : AppColors.inkTertiary,
                    ),
                ],
              ),
              const SizedBox(height: AppSpace.s8),
              if (child != null)
                child!
              else ...<Widget>[
                Text(
                  value,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.title3.copyWith(color: bad ? AppColors.danger : AppColors.ink),
                ),
                if (detail != null) ...<Widget>[
                  const SizedBox(height: AppSpace.s2),
                  Text(detail!, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppType.footnote),
                ],
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

/// A bar chart of one number per day at a size a desktop has room for: the day's number over each bar, the busiest
/// day's number on the scale at the left, the first and last day under the ends, and the bar under the mouse named
/// in the corner ("28 Nov: 3"). Drawn with plain boxes, no package. A screen reader gets [summary], the same
/// sentence the phone's small chart gives.
class DeskBarChart extends StatefulWidget {
  const DeskBarChart({
    required this.title,
    required this.values,
    required this.dayLabels,
    required this.summary,
    this.height = AppDesk.chart,
    super.key,
  });

  final String title;
  final List<int> values;

  /// One short label per bar ("28 Nov"), the same length as [values].
  final List<String> dayLabels;
  final String summary;
  final double height;

  @override
  State<DeskBarChart> createState() => _DeskBarChartState();
}

class _DeskBarChartState extends State<DeskBarChart> {
  /// The bar the mouse is over, or null.
  int? _over;

  @override
  Widget build(BuildContext context) {
    final List<int> values = widget.values;
    final int total = values.fold<int>(0, (int sum, int v) => sum + v);
    final int most = values.fold<int>(0, (int top, int v) => math.max(top, v));
    final int? over = _over != null && _over! < values.length ? _over : null;
    // A chart of many bars (60 days) keeps them closer together and leaves the number over each one out: there is
    // no room to read it. The bar under the mouse still says its number in the corner.
    final bool dense = values.length > 31;
    // Room above the tallest bar for its number.
    const double numberRoom = AppSpace.s16;
    final double barRoom = widget.height - numberRoom;
    return Semantics(
      label: widget.summary,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(child: Text(widget.title, style: AppType.subheadStrong)),
              Text(
                over == null
                    ? '${countWords(total)} in total'
                    : '${widget.dayLabels[over]}: ${countWords(values[over])}',
                style: over == null ? AppType.footnote : AppType.footnoteStrong,
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s12),
          SizedBox(
            height: widget.height,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // The scale: the busiest day's number level with the top of its bar, and 0 at the foot.
                SizedBox(
                  width: AppSpace.s24,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const SizedBox(height: numberRoom - AppSpace.s8),
                      Text('$most', style: AppType.caption),
                      const Spacer(),
                      const Text('0', style: AppType.caption),
                    ],
                  ),
                ),
                Expanded(
                  child: DecoratedBox(
                    // The line the bars stand on.
                    decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: AppColors.separator)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        for (int i = 0; i < values.length; i++) ...<Widget>[
                          if (i > 0) SizedBox(width: dense ? 1 : AppSpace.s4),
                          Expanded(
                            child: MouseRegion(
                              onEnter: (_) => setState(() => _over = i),
                              onExit: (_) => setState(() {
                                if (_over == i) _over = null;
                              }),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: <Widget>[
                                  if (values[i] > 0 && !dense)
                                    SizedBox(
                                      height: numberRoom,
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text('${values[i]}', style: AppType.caption),
                                      ),
                                    ),
                                  // A day with nothing still gets a 2-point stub, so the row of days is always
                                  // visible.
                                  SizedBox(
                                    width: double.infinity,
                                    height: most == 0 || values[i] == 0
                                        ? AppSpace.s2
                                        : AppSpace.s4 + (barRoom - AppSpace.s4) * values[i] / most,
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        color: values[i] == 0
                                            ? AppColors.separator
                                            : (over == i ? AppColors.brandBlueBright : AppColors.brandBlue),
                                        borderRadius: const BorderRadius.vertical(top: Radius.circular(AppSpace.s2)),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.s4),
          Padding(
            padding: const EdgeInsets.only(left: AppSpace.s24),
            child: Row(
              children: <Widget>[
                Expanded(child: Text(widget.dayLabels.isEmpty ? '' : widget.dayLabels.first, style: AppType.caption)),
                Text(widget.dayLabels.isEmpty ? '' : widget.dayLabels.last, style: AppType.caption),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── The page frame ───────────────────────────────────────────────────────────────────────────────────────────────

/// One page of the desktop layout: its title, one plain sentence, the page's own buttons at the right, and its
/// content under them. The header stays put. With [scrolls] the content scrolls under it; without, the content is
/// given the height that is left and scrolls inside itself (a table).
class DeskPage extends StatelessWidget {
  const DeskPage({
    required this.title,
    required this.sentence,
    required this.child,
    this.actions = const <Widget>[],
    this.scrolls = true,
    super.key,
  });

  final String title;
  final String sentence;
  final List<Widget> actions;
  final Widget child;
  final bool scrolls;

  @override
  Widget build(BuildContext context) {
    final double gutter = deskGutter(context);
    Widget middle(Widget inner) => Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppDesk.maxContent),
        child: inner,
      ),
    );
    // Tab: the header's buttons first, then the content.
    return DeskTabOrder(
      builder: (Widget Function(int order, Widget child) part) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: EdgeInsets.fromLTRB(gutter, AppSpace.s20, gutter, AppSpace.s16),
            child: middle(
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Semantics(
                          header: true,
                          child: Text(title, key: const Key('desk-page-title'), style: AppType.title2),
                        ),
                        const SizedBox(height: AppSpace.s2),
                        Text(sentence, style: AppType.subhead.copyWith(color: AppColors.inkSecondary)),
                      ],
                    ),
                  ),
                  if (actions.isNotEmpty) ...<Widget>[
                    const SizedBox(width: AppSpace.s16),
                    part(0, Wrap(spacing: AppSpace.s8, runSpacing: AppSpace.s8, children: actions)),
                  ],
                ],
              ),
            ),
          ),
          Expanded(
            child: part(
              1,
              DeskSelectable(
                child: scrolls
                    ? DeskScroll(padding: EdgeInsets.fromLTRB(gutter, 0, gutter, AppSpace.s32), child: middle(child))
                    : Padding(padding: EdgeInsets.fromLTRB(gutter, 0, gutter, AppSpace.s24), child: middle(child)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Parts of a page in the order Tab visits them, whatever is scrolled where: every button of the first part, then
/// every button of the second. (Left to itself Flutter goes by where things are on the screen at that moment, so a
/// page's own button, which stays put, would turn up in the middle of content that had scrolled past it.)
class DeskTabOrder extends StatelessWidget {
  const DeskTabOrder({required this.builder, super.key});

  /// Builds the parts. Wrap each in `part(n, child)`: the lower numbers are visited first.
  final Widget Function(Widget Function(int order, Widget child) part) builder;

  static Widget _part(int order, Widget child) => FocusTraversalOrder(
    order: NumericFocusOrder(order.toDouble()),
    child: FocusTraversalGroup(child: child),
  );

  @override
  Widget build(BuildContext context) => FocusTraversalGroup(policy: OrderedTraversalPolicy(), child: builder(_part));
}

/// Makes the text inside it something the mouse can select and copy: a username, an address, a sentence.
///
/// Flutter's selection area can hold the keyboard itself (so Ctrl+C reaches it), which would make it one more stop
/// for the Tab key, with nothing to show for it. Here Tab passes it by; a click inside still gives it the keyboard.
class DeskSelectable extends StatefulWidget {
  const DeskSelectable({required this.child, super.key});

  final Widget child;

  @override
  State<DeskSelectable> createState() => _DeskSelectableState();
}

class _DeskSelectableState extends State<DeskSelectable> {
  final FocusNode _focus = FocusNode(skipTraversal: true, debugLabel: 'text selection');

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SelectionArea(focusNode: _focus, child: widget.child);
}

// ─── The dialog ───────────────────────────────────────────────────────────────────────────────────────────────────

/// Opens [builder]'s content as a dialog in the middle of the window, over a dimmed page: the desktop's stand-in
/// for the phone's bottom sheet. Escape, or a click outside it, closes it without doing anything. Completes with
/// whatever the dialog was closed with.
Future<T?> showDeskDialog<T>(BuildContext context, {required WidgetBuilder builder}) => showGeneralDialog<T>(
  context: context,
  // Above every page, like the phone's sheets.
  useRootNavigator: true,
  barrierDismissible: true,
  barrierLabel: 'Close',
  barrierColor: AppColors.scrim,
  transitionDuration: AppMotion.fade,
  pageBuilder: (BuildContext dialogContext, _, _) => _DeskDialog(child: builder(dialogContext)),
  transitionBuilder: (BuildContext context, Animation<double> arriving, _, Widget dialog) {
    final Animation<double> eased = CurvedAnimation(parent: arriving, curve: AppMotion.fadeCurve);
    // With Reduce Motion on it only fades.
    if (MediaQuery.disableAnimationsOf(context)) return FadeTransition(opacity: eased, child: dialog);
    return FadeTransition(
      opacity: eased,
      child: ScaleTransition(scale: Tween<double>(begin: 0.97, end: 1).animate(eased), child: dialog),
    );
  },
);

class _DeskDialog extends StatelessWidget {
  const _DeskDialog({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final Size window = MediaQuery.sizeOf(context);
    return SafeArea(
      minimum: const EdgeInsets.all(AppSpace.s24),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: AppDesk.dialogWidth + 2 * AppDesk.dialogPadding,
            maxHeight: math.max(240, window.height * 0.88),
          ),
          child: Semantics(
            scopesRoute: true,
            explicitChildNodes: true,
            child: DecoratedBox(
              decoration: const ShapeDecoration(
                color: AppColors.surface,
                shadows: AppShadows.lift,
                shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.feature))),
              ),
              child: ClipRSuperellipse(
                borderRadius: const BorderRadius.all(Radius.circular(AppRadius.feature)),
                // Text needs a Material above it for its default style; this one paints nothing. The pieces inside
                // (a box to type in, the buttons) draw themselves for a mouse.
                child: Material(
                  type: MaterialType.transparency,
                  child: DashDesktop(child: child),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The icon-only rail's tooltip: a name in a small dark label that opens to the RIGHT of the rail, level with what it
/// names (a tooltip under it would land on the next icon down). The student rail's lines and logo, and the dashboards'
/// logo, use it (round 4, 2026-12-21: the dashboards' logo name opened under the logo). [railWidth] is the rail's
/// width; what it names is in the middle of the rail.
class RailTip extends StatelessWidget {
  const RailTip({required this.message, required this.railWidth, required this.child, super.key});

  final String message;
  final double railWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: message,
        waitDuration: const Duration(milliseconds: 350),
        // What it names already says what it is to a screen reader.
        excludeFromSemantics: true,
        constraints: const BoxConstraints(maxWidth: 360),
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8, vertical: AppSpace.s4 + AppSpace.s2),
        decoration: const ShapeDecoration(
          color: AppColors.ink,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.tag))),
        ),
        textStyle: AppType.footnote.copyWith(color: AppColors.white),
        // `target` is the middle of what it names. Kept inside the window in a very short one.
        positionDelegate: (TooltipPositionContext place) => Offset(
          place.target.dx + railWidth / 2 + AppSpace.s8,
          (place.target.dy - place.tooltipSize.height / 2)
              .clamp(AppSpace.s4, place.overlaySize.height - place.tooltipSize.height - AppSpace.s4)
              .toDouble(),
        ),
        child: child,
      );
}

/// The first stop for Tab on a rail (the students' or a dashboard's): the first, in the order its lines are numbered,
/// of the things under [rail] that can take the keyboard. Null when there is none.
FocusNode? firstRailStop(FocusNode rail) {
  FocusNode? first;
  FocusOrder? firstOrder;
  for (final FocusNode node in rail.traversalDescendants) {
    final BuildContext? at = node.context;
    if (at == null || !node.canRequestFocus) continue;
    final FocusOrder? order = FocusTraversalOrder.maybeOf(at);
    if (order == null) continue;
    if (firstOrder == null || order.compareTo(firstOrder) < 0) {
      first = node;
      firstOrder = order;
    }
  }
  return first;
}

/// The same small dark label as [RailTip], drawn where it is put instead of opened over the page: for the rail's grip,
/// whose name shows for the keyboard as well as for the mouse. (Opened as a tooltip, it takes the browser's focus off
/// the page while a screen reader is on, and the next Tab would start again at the top.) Not read out: what it names
/// says what it is.
class RailTipLabel extends StatelessWidget {
  const RailTipLabel(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: DecoratedBox(
          decoration: const ShapeDecoration(
            color: AppColors.ink,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.tag))),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8, vertical: AppSpace.s4 + AppSpace.s2),
            child: Text(
              message,
              maxLines: 1,
              softWrap: false,
              style: AppType.footnote.copyWith(color: AppColors.white),
            ),
          ),
        ),
      );
}
