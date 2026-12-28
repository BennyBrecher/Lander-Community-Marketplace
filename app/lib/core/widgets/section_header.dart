// The header above a row of cards: a flame tick, a small line of capitals (the "kicker"), a title, and an
// optional "See all" link. Spec 4.4. Home's numbered rows and Saved's two sections both use it.
//
// The title wraps between its words and never inside one. At the iPhone's largest text sizes a long word
// ("Recommended") is wider than the page; the title is then drawn a little smaller than the setting asks, as large
// as its longest word allows ([WholeWordText.scalerForWholeWords]).
import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';
import 'dashboard/dashboard_desktop_parts.dart';
import 'whole_word_text.dart';

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    required this.title,
    this.kicker,
    this.onSeeAll,
    this.trailing,
    this.onBoard = false,
    super.key,
  });

  /// The row's title, for example "Bids ending soon".
  final String title;

  /// The small capitals above the title, for example "03 · 6 LIVE AUCTIONS". Written whole: never cut with "…"
  /// (spec 4.4). It is turned into capitals here.
  final String? kicker;

  /// When given, "See all" shows on the kicker's line and this runs when it is tapped.
  final VoidCallback? onSeeAll;

  /// Something small after the title, such as the "Live" chip.
  final Widget? trailing;

  /// True when the header sits on the dark board and must be white.
  final bool onBoard;

  /// The longest kicker the design allows: "01 · New and popular, until you browse" (export F; it was 34). It keeps to
  /// one line beside "See all" on a 375-wide phone; on a narrower one, or at a larger text size, it wraps, still whole.
  static const int kickerMaxLength = 38;

  @override
  Widget build(BuildContext context) {
    assert(
      kicker == null || kicker!.length <= kickerMaxLength,
      'A kicker is $kickerMaxLength characters at most so it never has to be cut: "$kicker"',
    );
    final Color titleColor = onBoard ? AppColors.white : AppColors.ink;
    final Color kickerColor = onBoard ? AppColors.white : AppColors.inkSecondary;

    // The words, top to bottom: tick (4), 8, kicker (14), 4, title (28). That is the spec's 56-point header.
    final Widget words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        // The flame tick: decoration only, so a screen reader skips it.
        const ExcludeSemantics(
          child: SizedBox(
            width: AppSpace.s24,
            height: tickHeight,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.brandFlame,
                borderRadius: BorderRadius.all(Radius.circular(AppSpace.s2)),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpace.s8),
        // Room is kept on the right of the kicker's line for "See all", so the two can never overlap.
        Padding(
          padding: EdgeInsets.only(right: onSeeAll == null ? 0 : seeAllWidth),
          child: kicker == null
              ? SizedBox(height: AppType.kicker.fontSize! * AppType.kicker.height!)
              : Text(kicker!.toUpperCase(), style: AppType.kicker.copyWith(color: kickerColor)),
        ),
        const SizedBox(height: AppSpace.s4),
        Row(
          children: <Widget>[
            Flexible(
              child: Semantics(
                header: true, // VoiceOver can jump from heading to heading
                child: LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints room) {
                    final TextStyle style = AppType.title2.copyWith(color: titleColor);
                    return Text(
                      title,
                      style: style,
                      textScaler: WholeWordText.scalerForWholeWords(
                        title,
                        style: DefaultTextStyle.of(context).style.merge(style),
                        maxWidth: room.maxWidth,
                        textScaler: MediaQuery.textScalerOf(context),
                      ),
                    );
                  },
                ),
              ),
            ),
            if (trailing != null) ...<Widget>[const SizedBox(width: AppSpace.s8), trailing!],
          ],
        ),
      ],
    );

    return Padding(
      padding: const EdgeInsets.only(left: AppSpace.gutter, right: AppSpace.s12, bottom: AppSpace.s12),
      child: Stack(
        children: <Widget>[
          words,
          // "See all" sits on the kicker's line. Its tap area is 44 tall and starts at the top of the header,
          // so it is easy to hit without making the header any taller.
          if (onSeeAll != null)
            Positioned(top: 0, right: 0, child: _SeeAll(onTap: onSeeAll!, onBoard: onBoard)),
        ],
      ),
    );
  }

  /// The flame tick above the kicker.
  static const double tickHeight = AppSpace.s4;

  /// How much of the kicker's line "See all" takes.
  static const double seeAllWidth = 72;
}

class _SeeAll extends StatelessWidget {
  const _SeeAll({required this.onTap, required this.onBoard});

  final VoidCallback onTap;
  final bool onBoard;

  @override
  Widget build(BuildContext context) {
    final Color color = onBoard ? AppColors.brandFlame : AppColors.brandBlueBright;
    return Semantics(
      button: true,
      label: 'See all',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        // A stop for the Tab key, pressed by Enter and Space, with the ring round its tap area while the keyboard is
        // on it. Nothing shows without a keyboard.
        child: KeyboardReach(
          onPressed: onTap,
          ringRadius: AppRadius.thumb,
          ringColour: onBoard ? AppColors.brandFlame : AppColors.brandBlueBright,
          child: ConstrainedBox(
            // The words are small; the tap area is 44 tall and 72 wide.
            constraints: const BoxConstraints(
              minHeight: AppMetrics.minTapTarget,
              minWidth: SectionHeader.seeAllWidth,
            ),
            child: Padding(
              // Level with the kicker: under the tick (4) and its gap (8), less the 2 by which this line of
              // text is taller than the kicker's.
              padding: const EdgeInsets.only(top: SectionHeader.tickHeight + AppSpace.s8 - AppSpace.s2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('See all', style: AppType.footnoteStrong.copyWith(color: color)),
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpace.s2),
                    child: Icon(AppIcons.chevron, size: 14, color: color),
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
