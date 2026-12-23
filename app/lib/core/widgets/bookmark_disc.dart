// The bookmark button's look: a small round disc with a bookmark in it, the same on an item and on a service (SRS
// 3.3: "the bookmark icon in the top right corner of every listing/service"). Tap it to bookmark; tap the same
// button again to remove the bookmark (SRS 3.6, Unbookmarking).
//
// It is ALWAYS a bookmark, never a heart: the Bookmarks tab's icon is a bookmark, and the two must match (spec 2.7).
// Off = a pale disc with an outline bookmark. On = a solid flame-yellow disc with a filled dark-blue bookmark, so
// the change is a shape AND a colour (colour is never the only signal, spec 7).
//
// It knows nothing about listings or services: it is handed whether it is on and what to do when tapped. The
// listings' SaveDisc and the services' bookmark on the flyer and in Bookmarks both draw it, so the two worlds keep
// their own bookmark lists and still look the same (AGENTS.md rule 7).
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/app_tokens.dart';
import 'dashboard/dashboard_desktop_parts.dart';
import 'haptics.dart';

class BookmarkDisc extends ConsumerStatefulWidget {
  const BookmarkDisc({
    required this.bookmarked,
    required this.title,
    required this.onToggle,
    this.onPicture = true,
    this.size = AppCards.saveDisc,
    super.key,
  });

  /// True while the thing is bookmarked.
  final bool bookmarked;

  /// The thing's name, for VoiceOver (the iPhone's screen reader): "Bookmark Desk lamp".
  final String title;

  /// Called on a tap; the caller adds or removes the bookmark.
  final VoidCallback onToggle;

  /// True when the disc sits on a picture: its "off" look is then pretend glass (white at 84 %). False when it
  /// sits on the plain page or on paper, where a white disc would not show: its "off" look is then a quiet grey.
  final bool onPicture;

  /// How wide the disc is drawn. The tap area around it is never under 44.
  final double size;

  @override
  ConsumerState<BookmarkDisc> createState() => _BookmarkDiscState();
}

class _BookmarkDiscState extends ConsumerState<BookmarkDisc> with SingleTickerProviderStateMixin {
  // Counts 0 to 1 while the disc "pops" after a bookmark.
  late final AnimationController _pop = AnimationController(vsync: this, duration: AppMotion.move);

  // The pop: from its size, up to a quarter bigger, and back (spec 6, "Saving").
  static final Animatable<double> _popScale = TweenSequence<double>(<TweenSequenceItem<double>>[
    TweenSequenceItem<double>(
      tween: Tween<double>(begin: 1, end: 1.25).chain(CurveTween(curve: Curves.easeOut)),
      weight: 40,
    ),
    TweenSequenceItem<double>(
      tween: Tween<double>(begin: 1.25, end: 1).chain(CurveTween(curve: Curves.easeOutBack)),
      weight: 60,
    ),
  ]);

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  void _tap() {
    playHaptic(ref, Haptic.light);
    final bool wasBookmarked = widget.bookmarked;
    widget.onToggle();
    // Pop only when bookmarking, and not at all while the iPhone's Reduce Motion is on.
    if (!wasBookmarked && !MediaQuery.disableAnimationsOf(context)) _pop.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final bool on = widget.bookmarked;
    final Color fill = on
        ? AppColors.brandFlame
        : widget.onPicture
            ? AppColors.fauxGlass
            : AppColors.quietFill;
    final double tap = widget.size < AppMetrics.minTapTarget ? AppMetrics.minTapTarget : widget.size;

    return Semantics(
      button: true,
      // `toggled` tells a screen reader this is an on/off control and which way it is now.
      toggled: on,
      label: on ? 'Remove ${widget.title} from Bookmarks' : 'Bookmark ${widget.title}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _tap,
        child: SizedBox.square(
          dimension: tap,
          child: Center(
            child: ScaleTransition(
              scale: _popScale.animate(_pop),
              // A stop for the Tab key, pressed by Enter and Space, with the ring round the disc while the keyboard
              // is on it (2026-12-17: it answered taps only). Nothing shows without a keyboard.
              child: KeyboardReach(
                onPressed: _tap,
                child: AnimatedContainer(
                  duration: AppMotion.press,
                  width: widget.size,
                  height: widget.size,
                  decoration: ShapeDecoration(color: fill, shape: const CircleBorder()),
                  child: Icon(
                    on ? AppIcons.savedOn : AppIcons.savedOff,
                    size: AppMetrics.discIcon,
                    color: on ? AppColors.brandBlueDeep : AppColors.ink,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
