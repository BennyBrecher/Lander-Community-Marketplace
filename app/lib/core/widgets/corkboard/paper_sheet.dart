// A sheet of paper on a corkboard: its colour, its shadow, its tilt, and the little press it gives when tapped.
// Every piece of paper on both boards (the Service Hub and the Bounty Board) is one of these (design spec 3.4:
// "anything on the board is paper": cut corners, a paper shadow, no outline, never glass).
//
// Moved here from features/businesses/presentation/business_card.dart in SRS slice 5, unchanged, so the Bounty Board
// can use it without importing the businesses world (AGENTS.md rule 7).
import 'package:flutter/widgets.dart';

import '../../theme/app_tokens.dart';
import '../dashboard/dashboard_desktop_parts.dart';
import 'cork_pieces.dart';

/// The colour of a piece of paper.
Color paperColour(PaperKind kind) => switch (kind) {
      PaperKind.white => AppBoard.paperWhite,
      PaperKind.blue => AppBoard.paperBlue,
      PaperKind.yellow => AppBoard.paperYellow,
    };

/// A sheet of paper with a shadow, turned by [tilt] about its middle, that shrinks a little while pressed.
class PaperSheet extends StatefulWidget {
  const PaperSheet({
    required this.colour,
    required this.tilt,
    required this.child,
    this.onTap,
    this.radius = AppRadius.paper,
    this.ringColour = AppColors.brandFlame,
    super.key,
  });

  final Color colour;
  final double tilt;
  final Widget child;
  final VoidCallback? onTap;
  final double radius;

  /// The focus ring's colour while the keyboard is on a sheet that opens something: the flame, which shows on the
  /// cork. A sheet on the plain page (a service in Bookmarks) passes the bright blue.
  final Color ringColour;

  @override
  State<PaperSheet> createState() => _PaperSheetState();
}

class _PaperSheetState extends State<PaperSheet> {
  bool _down = false;

  void _set(bool down) {
    if (_down != down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    final bool still = MediaQuery.disableAnimationsOf(context);
    final Widget paper = DecoratedBox(
      decoration: BoxDecoration(
        color: widget.colour,
        borderRadius: BorderRadius.all(Radius.circular(widget.radius)),
        boxShadow: AppShadows.paper,
      ),
      child: widget.child,
    );
    final Widget turned = Transform.rotate(
      angle: widget.tilt,
      child: AnimatedScale(
        scale: _down && !still ? 0.97 : 1,
        duration: AppMotion.press,
        curve: AppMotion.pressCurve,
        // A sheet that opens something is a stop for the Tab key, opened by Enter and Space, with the ring round it
        // (turned with it) while the keyboard is on it (2026-12-17: the boards' papers answered taps only).
        child: widget.onTap == null
            ? paper
            : KeyboardReach(
                onPressed: widget.onTap,
                ringRadius: widget.radius,
                ringColour: widget.ringColour,
                child: paper,
              ),
      ),
    );
    if (widget.onTap == null) return turned;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      child: turned,
    );
  }
}
