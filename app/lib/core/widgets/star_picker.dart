// Five stars to tap, for giving a rating: settling a Looking For post (features/bounties) and rating a service
// (features/businesses) use the same one, so the two choices look and read alike.
//
// Each star is a 44-point button that says its number and its word to VoiceOver ("4 out of 5, Very good"). Stars up
// to the chosen one are filled gold; the caller shows the choice in words under them too, so it is never stars
// alone. It takes the words as plain values, so core stays free of any feature.
//
// The row is moved left by the room around the first star inside its tap area, so the first star's drawn edge lines
// up with the label above it and the words under it (it sat about 9 points to their right); each star keeps its
// whole tap area.
//
// It can be worked from the keyboard too: Tab reaches each star in turn, with the focus ring the buttons show; Left
// and Right move between 1 and 5; Space or Enter picks the star the keyboard is on.
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';
import 'dashboard/dashboard_desktop_parts.dart';

class StarPicker extends StatefulWidget {
  const StarPicker({
    required this.stars,
    required this.words,
    required this.onPick,
    required this.keyPrefix,
    this.size = AppSpace.s40,
    super.key,
  });

  /// The stars chosen, or null for none yet.
  final int? stars;

  /// The word for each number of stars, 1 to 5.
  final Map<int, String> words;
  final ValueChanged<int> onPick;

  /// Each star's key is `<keyPrefix>-<n>`.
  final String keyPrefix;
  final double size;

  /// Each star's square tap area, and so the row's height.
  static const double cell = AppMetrics.minTapTarget + AppSpace.s4;
  static const double height = cell;

  /// Where the star's left tip is drawn inside its icon's square, as a share of the icon's size: the rounded star
  /// ([AppIcons.rating], [AppIcons.ratingOff]) spans 3.45 to 20.55 of its 24-unit square (read from the icon font).
  static const double glyphInset = 3.45 / 24;

  /// How far the row moves left so the first star's drawn edge sits where the words around it start.
  static double pullFor(double size) => (cell - size) / 2 + size * glyphInset;

  @override
  State<StarPicker> createState() => _StarPickerState();
}

class _StarPickerState extends State<StarPicker> {
  /// The keyboard's place on each star, 1 to 5 (index 0 is star 1).
  final List<FocusNode> _stars = List<FocusNode>.generate(5, (int i) => FocusNode(debugLabel: 'star ${i + 1}'));

  @override
  void dispose() {
    for (final FocusNode star in _stars) {
      star.dispose();
    }
    super.dispose();
  }

  /// Left and Right move the keyboard to the star before or after the one it is on, stopping at 1 and at 5.
  KeyEventResult _arrows(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
    final int step = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowLeft => -1,
      LogicalKeyboardKey.arrowRight => 1,
      _ => 0,
    };
    if (step == 0) return KeyEventResult.ignored;
    final int at = _stars.indexWhere((FocusNode star) => star.hasPrimaryFocus);
    if (at < 0) return KeyEventResult.ignored;
    _stars[(at + step).clamp(0, 4)].requestFocus();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final int chosen = widget.stars ?? 0;
    final Widget row = Focus(
      // Only listens for the arrows on its way up from a star: the row itself is never a stop for Tab.
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: _arrows,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (int n = 1; n <= 5; n++)
            DeskPressable(
              key: Key('${widget.keyPrefix}-$n'),
              focusNode: _stars[n - 1],
              semantics: '$n out of 5, ${widget.words[n]}',
              selected: n == widget.stars,
              ringRadius: StarPicker.cell / 2,
              // A tap on a phone leaves the keyboard where it was (in the box of words, say); a click in a laptop's
              // window puts it on the star, so the arrows go on from there.
              focusOnPress: MediaQuery.sizeOf(context).width >= AppDesk.from,
              onTap: () => widget.onPick(n),
              builder: (BuildContext context, DeskStates _) => SizedBox.square(
                dimension: StarPicker.cell,
                child: Icon(
                  n <= chosen ? AppIcons.rating : AppIcons.ratingOff,
                  size: widget.size,
                  color: n <= chosen ? AppColors.ratingStar : AppColors.inkTertiary,
                ),
              ),
            ),
        ],
      ),
    );
    return Transform.translate(offset: Offset(-StarPicker.pullFor(widget.size), 0), child: row);
  }
}

/// A rating's stars as a small row of gold stars, for a list of ratings. Says nothing to VoiceOver: the words beside
/// it ("4 stars, Very good") say it.
class StarRow extends StatelessWidget {
  const StarRow({required this.stars, this.size = AppSpace.s16, super.key});

  final int stars;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (int n = 1; n <= 5; n++)
              Icon(
                n <= stars ? AppIcons.rating : AppIcons.ratingOff,
                size: size,
                color: n <= stars ? AppColors.ratingStar : AppColors.inkTertiary,
              ),
          ],
        ),
      );
}
