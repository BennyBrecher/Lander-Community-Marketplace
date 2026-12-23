// A toast: a short message that floats up from the bottom, stays a few seconds, and leaves ("Removed from Bookmarks").
// It is glass (tier `sheet`, so the page under it does not read through it), and solid when glass must not be
// see-through.
//
// Two rules from the spec: a toast is never the ONLY result of pressing a main button (4.13), and nothing
// vanishes faster than 4 seconds (7).
//
// Why LCM draws its own and does not use the glass package's toast: that one sits where the tab bar is, puts a
// stock icon in front of the words, and greys its button. This one floats above the tab bar, carries words only,
// and colours its one button the way every text button on glass is coloured.
//
// IN A LAPTOP-WIDTH WINDOW a toast has ONE resting place and one look, on every page:
//   - low ([toastDeskGap] above the window's bottom edge), whether or not the page has a tab bar on a phone: there is
//     no tab bar here to float above. Only a page that asks for MORE room keeps it (a chat, above its message box);
//   - in the middle of the page's ROOM, the part of the window beside the rail ([deskRoomLeft]), not of the window;
//     and clear of a sheet that reaches down to its line ([ToastKeepsClear]: the side sheet beside a service's page
//     or a Looking For post), so it moves along its line into the widest free part of the room instead of lying
//     across the sheet's edge;
//   - as wide as its words, never wider than [toastDeskWidth];
//   - a solid dark pill with white words. A toast lands on white paper (a service's page, a panel, a table) as often
//     as on the page colour, and white glass on white paper could not be seen. On the board's deep blue (the Service
//     Hub, the Bounty Board) the dark pill would melt in, so there it is a white pill with ink words.
// The phone's toast is as it was.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../glass/lcm_glass.dart';
import '../theme/app_tokens.dart';
import 'student_desk.dart';

/// The shortest time a toast may stay.
const Duration toastMinimum = Duration(seconds: 4);

/// The [showLcmToast] `bottomGap` for a page with no tab bar under it (a pushed page, a service's page, a
/// dashboard): the toast sits low, just above the home bar's strip, and not up where a tab bar would be, over what
/// was just done.
const double toastGapWithoutTabBar = AppSpace.s16;

/// The widest a toast grows in a laptop-width window (from [AppDesk.from] points wide): a short pill in the middle
/// of the foot of the page's room, as wide as its words, never a bar as wide as the window.
const double toastDeskWidth = 520;

/// How far above the window's bottom edge a toast floats in a laptop-width window, on every page.
const double toastDeskGap = AppSpace.s32;

/// How far up from the window's bottom edge the toast now showing reaches (its top edge), or 0 while none shows.
/// The new-message card listens to it and stands above a toast, never on one (notification_banner.dart).
final ValueNotifier<double> toastReach = ValueNotifier<double>(0);

/// How far above the window's bottom edge a toast must stay while a page's pinned buttons are on screen (a meal's
/// pass: "Open chat", "Cancel trade"), or 0. Set by [KeepToastsAbove]; a toast never covers those buttons (round 4,
/// 2026-12-21: on the pass it lay over "Open chat" at 390 and over "Cancel trade" at 1280).
final ValueNotifier<double> toastFloor = ValueNotifier<double>(0);

/// Keeps every toast above [child] while it is on screen: it tells [toastFloor] how far up from the window's bottom
/// edge [child]'s top is, plus a little room.
class KeepToastsAbove extends StatefulWidget {
  const KeepToastsAbove({required this.child, super.key});

  final Widget child;

  @override
  State<KeepToastsAbove> createState() => _KeepToastsAboveState();
}

class _KeepToastsAboveState extends State<KeepToastsAbove> {
  ScrollPosition? _position;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ScrollPosition? position = Scrollable.maybeOf(context)?.position;
    if (position != _position) {
      _position?.removeListener(_measure);
      _position = position?..addListener(_measure);
    }
  }

  @override
  void dispose() {
    _position?.removeListener(_measure);
    // Just after this frame's work: a toast listening may not be rebuilt while this is being taken down.
    scheduleMicrotask(() => toastFloor.value = 0);
    super.dispose();
  }

  void _measure() {
    if (!mounted) return;
    final RenderObject? box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize || !box.attached) return;
    final double top = box.localToGlobal(Offset.zero).dy;
    final double floor = math.max(0, MediaQuery.sizeOf(context).height - top + AppSpace.s8);
    if (toastFloor.value != floor) toastFloor.value = floor;
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    return widget.child;
  }
}

/// About how much of the bottom of a page a low toast takes (a one-line toast and a little room above it): a page
/// keeps what was just done that far above its bottom edge, so the toast saying so does not sit on it.
const double toastRoom = AppMetrics.minTapTarget + AppSpace.s16;

/// Shows [message]. [actionLabel] and [onAction] add one text button, such as "Undo". Returns a function that
/// takes the toast away early.
///
/// On a phone the toast is as wide as the screen less a margin, and floats above the tab bar. A page with no tab bar
/// passes [bottomGap], how far above the bottom edge (and the home bar's strip) it floats instead:
/// [toastGapWithoutTabBar] on a phone. [maxWidth] keeps the toast that narrow in the middle of the window.
///
/// In a laptop-width window every toast rests in one place (the top of this file): at most [toastDeskWidth] wide, in
/// the middle of the page's room, and low: [toastDeskGap] up, or the [bottomGap] asked for when that is more (a chat
/// keeps it above its message box). A page that passes no [bottomGap] gets the same low place: the gap it leaves on a
/// phone is for the tab bar, which a laptop's window does not have. The phone is as it was.
VoidCallback showLcmToast(
  BuildContext context, {
  required String message,
  String? actionLabel,
  VoidCallback? onAction,
  Duration duration = toastMinimum,
  GlassScheme? scheme,
  double? maxWidth,
  double? bottomGap,
}) {
  assert(duration >= toastMinimum, 'A toast stays at least ${toastMinimum.inSeconds} seconds.');
  // A place that has left the screen has no layer to show a toast on: nothing is shown.
  if (!context.mounted) return () {};
  final GlassScheme room = scheme ?? GlassSchemeScope.of(context);
  // An "overlay" is the layer above every page; an OverlayEntry is one thing placed on it.
  // A page that has just been left hands in its navigator's own place, which has no overlay above it: the
  // navigator's is the same layer.
  final OverlayState overlay =
      Overlay.maybeOf(context, rootOverlay: true) ?? Navigator.of(context, rootNavigator: true).overlay!;
  final GlobalKey<_ToastState> key = GlobalKey<_ToastState>();
  late final OverlayEntry entry;
  bool gone = false;

  void remove() {
    if (gone) return;
    gone = true;
    entry.remove();
  }

  entry = OverlayEntry(
    builder: (_) => _Toast(
      key: key,
      message: message,
      actionLabel: actionLabel,
      onAction: onAction,
      duration: duration,
      scheme: room,
      maxWidth: maxWidth,
      bottomGap: bottomGap,
      onGone: remove,
    ),
  );
  overlay.insert(entry);
  // Leaving early still fades out first, when the toast is on screen to do it.
  return () {
    final _ToastState? toast = key.currentState;
    if (toast == null) {
      remove();
    } else {
      toast.leave();
    }
  };
}

class _Toast extends StatefulWidget {
  const _Toast({
    required this.message,
    required this.duration,
    required this.scheme,
    required this.onGone,
    this.actionLabel,
    this.onAction,
    this.maxWidth,
    this.bottomGap,
    super.key,
  });

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Duration duration;
  final GlassScheme scheme;
  final double? maxWidth;
  final double? bottomGap;
  final VoidCallback onGone;

  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> with SingleTickerProviderStateMixin {
  // Counts 0 to 1 as the toast arrives, and back to 0 as it leaves.
  late final AnimationController _controller = AnimationController(vsync: this, duration: AppMotion.move);
  Timer? _timer;

  /// The toast's own box, measured after each frame to say how far up it reaches ([toastReach]).
  final GlobalKey _box = GlobalKey();

  /// How far up each toast now on screen reaches (there is one, but for the moment one replaces another).
  static final Map<_ToastState, double> _reaches = <_ToastState, double>{};

  static void _tellReach() {
    final double reach = _reaches.values.fold<double>(0, math.max);
    if (toastReach.value != reach) toastReach.value = reach;
  }

  @override
  void initState() {
    super.initState();
    _controller.forward();
    _timer = Timer(widget.duration, leave);
    toastFloor.addListener(_floorMoved);
  }

  void _floorMoved() {
    if (mounted) setState(() {});
  }

  /// Fades the toast out, then takes it off the overlay.
  void leave() {
    _timer?.cancel();
    if (!mounted) return widget.onGone();
    _controller.reverse().whenComplete(widget.onGone);
  }

  @override
  void dispose() {
    _timer?.cancel();
    toastFloor.removeListener(_floorMoved);
    _controller.dispose();
    _reaches.remove(this);
    // Just after this frame's work: what listens may not be rebuilt while the toast is being taken down.
    scheduleMicrotask(_tellReach);
    super.dispose();
  }

  /// Notes where the toast's top edge is, [bottom] points above the window's bottom edge plus its own height.
  void _measure(double bottom) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final RenderObject? box = _box.currentContext?.findRenderObject();
      if (!mounted || box is! RenderBox || !box.hasSize) return;
      _reaches[this] = bottom + box.size.height;
      _tellReach();
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool still = MediaQuery.disableAnimationsOf(context);
    final Animation<double> eased = CurvedAnimation(parent: _controller, curve: AppMotion.moveCurve);
    final bool hasAction = widget.actionLabel != null && widget.onAction != null;

    // A laptop-width window: the one low resting place, in the middle of the page's room.
    final bool desk = MediaQuery.sizeOf(context).width >= AppDesk.from;
    final double? gap = widget.bottomGap;
    // On a phone: above the tab bar, never over it, unless the page said how far up. In a laptop's window: low, but
    // never lower than its page asked (a chat keeps it above the message box).
    // Never on a page's pinned buttons ([toastFloor]).
    final double bottom = math.max(
      toastFloor.value,
      MediaQuery.paddingOf(context).bottom +
          (desk ? math.max(gap ?? 0, toastDeskGap) : (gap ?? AppMetrics.contentBottomAllowance)),
    );
    _measure(bottom);

    // It rises 12 points as it arrives; with Reduce Motion on it only fades.
    Widget arriving(Widget toast) => AnimatedBuilder(
          animation: eased,
          builder: (BuildContext context, Widget? toast) => Opacity(
            opacity: eased.value,
            child: Transform.translate(offset: Offset(0, still ? 0 : 12 * (1 - eased.value)), child: toast),
          ),
          // A toast with no button has nothing to press, so presses go through it to what is under it: a toast shown
          // low on a page with no tab bar may still be up when the next page, with its tab bar, slides in under it.
          child: IgnorePointer(
            ignoring: !hasAction,
            child: Semantics(
              liveRegion: true, // VoiceOver reads it out when it appears
              child: toast,
            ),
          ),
        );

    if (desk) {
      final Size window = MediaQuery.sizeOf(context);
      return ListenableBuilder(
        listenable: Listenable.merge(<Listenable>[deskRoomLeft, deskRoomOnBoard]),
        builder: (BuildContext context, Widget? _) {
          final double roomLeft = deskRoomLeft.value;
          final (double left, double right) =
              ToastKeepsClear.freeSpan(roomLeft + AppSpace.chromeInset, window, bottom: bottom);
          return Positioned(
            left: left,
            right: window.width - right,
            bottom: bottom,
            // As wide as its words, in the middle of the room.
            child: Align(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: widget.maxWidth ?? toastDeskWidth),
                // Light on the board's deep blue, dark everywhere else.
                child: arriving(_deskPill(hasAction, onBoard: deskRoomOnBoard.value)),
              ),
            ),
          );
        },
      );
    }

    // A width limit turns into a wider margin each side, which keeps the toast in the middle of the window.
    final double? widest = widget.maxWidth;
    final double spare = widest == null ? 0 : (MediaQuery.sizeOf(context).width - widest) / 2;
    final double side = spare > AppSpace.chromeInset ? spare : AppSpace.chromeInset;
    return Positioned(
      left: side,
      right: side,
      bottom: bottom,
      child: arriving(
        GlassSchemeScope(
          scheme: widget.scheme,
          child: KeyedSubtree(
            key: _box,
            child: LcmGlassSurface(
              key: const Key('toast'),
              // A sheet's tint, not a field's: at a field's 80 % the words of the page under the toast (a listing's
              // title and price) read through it as ghosts behind its own words (simulator review, 2026-12-17).
              tier: GlassTier.sheet,
              radius: lcmPillRadius,
              padding: EdgeInsets.only(
                left: AppSpace.s20,
                right: hasAction ? AppSpace.s8 : AppSpace.s20,
                top: AppSpace.s4,
                bottom: AppSpace.s4,
              ),
              child: Row(
                children: <Widget>[
                  Expanded(child: _words(lcmOnGlass(widget.scheme))),
                  if (hasAction) _action(lcmToastAction(widget.scheme)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The laptop's toast: a solid dark pill, as wide as its words. Ink with white words reads at 18.7 to 1 and shows
  /// on white paper and on the page colour; its one button is flame (11.7 to 1 on ink). On the board ([onBoard]) a
  /// dark pill would melt into the deep blue, so there it is the opposite: a white pill with ink words and a Lander
  /// blue button, which stands out on the blue as the dark one does on white.
  Widget _deskPill(bool hasAction, {required bool onBoard}) => KeyedSubtree(
        key: _box,
        child: Container(
          key: const Key('toast'),
          padding: EdgeInsets.only(
            left: AppSpace.s20,
            right: hasAction ? AppSpace.s8 : AppSpace.s20,
            top: AppSpace.s4,
            bottom: AppSpace.s4,
          ),
          decoration: ShapeDecoration(
            color: onBoard ? AppColors.white : AppColors.ink,
            shadows: AppShadows.lift,
            // On the board it may also lie on a white paper: a hairline keeps its edge there.
            // A pill while its words fit one line; a rounded box when they take two.
            shape: RoundedSuperellipseBorder(
              borderRadius: const BorderRadius.all(Radius.circular(AppRadius.detail)),
              side: onBoard ? const BorderSide(color: AppColors.separator) : BorderSide.none,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Flexible(child: _words(onBoard ? AppColors.ink : AppColors.white)),
              if (hasAction) _action(onBoard ? AppColors.brandBlue : AppColors.brandFlame),
            ],
          ),
        ),
      );

  Widget _words(Color colour) => Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
        child: Text(widget.message, style: AppType.subheadStrong.copyWith(color: colour)),
      );

  Widget _action(Color colour) => Semantics(
        button: true,
        child: GestureDetector(
          key: const Key('toast-action'),
          behavior: HitTestBehavior.opaque,
          onTap: () {
            widget.onAction!();
            leave();
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppMetrics.minTapTarget,
              minWidth: AppMetrics.minTapTarget + AppSpace.s16,
            ),
            child: Center(
              widthFactor: 1,
              child: Text(widget.actionLabel!, style: AppType.subheadStrong.copyWith(color: colour)),
            ),
          ),
        ),
      );
}

/// The colour of a toast's button. A toast is `sheet` glass (more tint than `field`, where the brighter blue is
/// already allowed on light glass, 5.15 at worst, spec 3.5) and flame on board glass.
Color lcmToastAction(GlassScheme scheme) =>
    scheme == GlassScheme.light ? AppColors.brandBlueBright : AppColors.brandFlame;

/// Something a laptop's toast keeps clear of: the white sheet beside a service's page or a Looking For post, which
/// can reach down to the toast's line. While its page is the one in front, a toast that would lie across it moves
/// along its line into the widest part of the room the sheet leaves free (the top of this file).
class ToastKeepsClear extends StatefulWidget {
  const ToastKeepsClear({required this.child, super.key});

  final Widget child;

  /// The gap kept between a toast and what it keeps clear of.
  static const double gap = AppSpace.s12;

  /// The part of the toast's line, from [start] to the room's right margin in [window], where a toast [bottom]
  /// points above the window's foot lies clear of everything that asked: (left, right), in window points.
  static (double, double) freeSpan(double start, Size window, {required double bottom}) {
    final double end = window.width - AppSpace.chromeInset;
    // The toast's line: from its foot up as far as a toast of one or two lines reaches.
    final double lineBottom = window.height - bottom;
    final double lineTop = lineBottom - toastRoom - AppSpace.s20;
    List<(double, double)> free = <(double, double)>[(start, end)];
    for (final _ToastKeepsClearState clear in _ToastKeepsClearState._all) {
      final Rect? r = clear._rect;
      if (r == null || r.bottom <= lineTop || r.top >= lineBottom) continue;
      free = <(double, double)>[
        for (final (double a, double b) in free) ...<(double, double)>[
          if (r.left - gap > a) (a, math.min(b, r.left - gap)),
          if (r.right + gap < b) (math.max(a, r.right + gap), b),
        ],
      ].where(((double, double) span) => span.$2 > span.$1).toList();
    }
    if (free.isEmpty) return (start, end);
    return free.reduce(((double, double) a, (double, double) b) => (b.$2 - b.$1) > (a.$2 - a.$1) ? b : a);
  }

  @override
  State<ToastKeepsClear> createState() => _ToastKeepsClearState();
}

class _ToastKeepsClearState extends State<ToastKeepsClear> {
  static final Set<_ToastKeepsClearState> _all = <_ToastKeepsClearState>{};

  /// True while its page is the one in front.
  bool _inFront = true;

  /// Where it is in the window now, or null when it is not on the page in front.
  Rect? get _rect {
    if (!mounted || !_inFront) return null;
    final RenderObject? box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize || !box.attached) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  @override
  void initState() {
    super.initState();
    _all.add(this);
  }

  @override
  void dispose() {
    _all.remove(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _inFront = ModalRoute.of(context)?.isCurrent ?? true;
    return widget.child;
  }
}
