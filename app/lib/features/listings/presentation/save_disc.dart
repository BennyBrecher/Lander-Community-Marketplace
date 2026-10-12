// The save button: a small round bookmark on every listing card. Tap it and the listing is kept on the Saved tab.
//
// It is ALWAYS a bookmark, never a heart: the Saved tab's icon is a bookmark, and the two must match (spec 2.7).
// Off = a pale disc with an outline bookmark. On = a solid flame-yellow disc with a filled dark-blue bookmark, so
// the change is a shape AND a colour (colour is never the only signal, spec 7).
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/haptics.dart';
import '../data/listings_providers.dart';

class SaveDisc extends ConsumerStatefulWidget {
  const SaveDisc({
    required this.listingId,
    required this.title,
    this.onPicture = true,
    this.size = AppCards.saveDisc,
    super.key,
  });

  final String listingId;

  /// The listing's title, for VoiceOver (the iPhone's screen reader): "Save Desk lamp".
  final String title;

  /// True when the disc sits on a picture: its "off" look is then pretend glass (white at 84 %). False when it
  /// sits on the plain page, where a white disc would not show: its "off" look is then a quiet grey.
  final bool onPicture;

  /// How wide the disc is drawn. The tap area around it is never under 44.
  final double size;

  @override
  ConsumerState<SaveDisc> createState() => _SaveDiscState();
}

class _SaveDiscState extends ConsumerState<SaveDisc> with SingleTickerProviderStateMixin {
  // Counts 0 to 1 while the disc "pops" after a save.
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

  void _toggle(bool wasSaved) {
    playHaptic(ref, Haptic.light);
    ref.read(savedListingIdsProvider.notifier).toggle(widget.listingId);
    // Pop only when saving, and not at all while the iPhone's Reduce Motion is on.
    if (!wasSaved && !MediaQuery.disableAnimationsOf(context)) _pop.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    // `select` means: rebuild this disc only when ITS listing's saved state changes, not on every save.
    final bool saved = ref.watch(
      savedListingIdsProvider.select((Set<String> ids) => ids.contains(widget.listingId)),
    );
    final Color fill = saved
        ? AppColors.brandFlame
        : widget.onPicture
            ? AppColors.fauxGlass
            : AppColors.quietFill;
    final double tap = widget.size < AppMetrics.minTapTarget ? AppMetrics.minTapTarget : widget.size;

    return Semantics(
      button: true,
      // `toggled` tells a screen reader this is an on/off control and which way it is now.
      toggled: saved,
      label: saved ? 'Remove ${widget.title} from Saved' : 'Save ${widget.title}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _toggle(saved),
        child: SizedBox.square(
          dimension: tap,
          child: Center(
            child: ScaleTransition(
              scale: _popScale.animate(_pop),
              child: AnimatedContainer(
                duration: AppMotion.press,
                width: widget.size,
                height: widget.size,
                decoration: ShapeDecoration(color: fill, shape: const CircleBorder()),
                child: Icon(
                  saved ? AppIcons.savedOn : AppIcons.savedOff,
                  size: AppMetrics.discIcon,
                  color: saved ? AppColors.brandBlueDeep : AppColors.ink,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
