// The flyer: a business's own page, opened by tapping its card. The board blurs and dims behind it, and a sheet
// of white paper held by two strips of flame tape hangs over it (design spec 4.9).
//
// What is on it, and only this: the category, the name, what they do, the price, the hours, where on campus,
// who runs it, a Message button, a button to pin it to the student's own board, and a tear-off strip along the
// bottom (decoration that also opens the message sheet). Never a bookmark, a rating, "Book now", or anything that
// leads to an item for sale.
//
// The paper sits in the middle of the screen, below the header row, so the close button top right never
// touches the tape on the paper's corner.
//
// "Message" opens core/widgets/message_sheet.dart, which ends in a confirmation saying nothing was sent: there
// is no backend yet, so a Contact button shows a confirmation and nothing more.
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/glass/lcm_glass.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/account_avatar.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/main_button.dart';
import '../../../core/widgets/message_sheet.dart';
import '../data/business.dart';
import '../data/business_category_icons.dart';
import '../data/businesses_providers.dart';
import 'board_layout.dart';
import 'board_painters.dart';

/// Opens [business]'s flyer over the whole screen (over the tab bar too).
Future<void> showBusinessFlyer(BuildContext context, Business business) {
  return Navigator.of(context, rootNavigator: true).push(_FlyerRoute(business));
}

/// The route that shows a flyer. See-through, so the blurred board shows behind the paper.
///
/// It never lets Flutter re-wrap it when something is pushed on top (`canTransitionTo` is false): the message
/// sheet opens over it, and the glass close button on the flyer must not be rebuilt in one go (the glass
/// package fails when that happens; see StillPage in core/router/app_router.dart).
class _FlyerRoute extends PageRoute<void> {
  _FlyerRoute(this.business);

  final Business business;

  @override
  bool get opaque => false;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  bool canTransitionTo(TransitionRoute<dynamic> nextRoute) => false;

  @override
  Duration get transitionDuration => AppMotion.travel;

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) =>
      BusinessFlyer(business: business);

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final bool still = MediaQuery.disableAnimationsOf(context);
    final CurvedAnimation eased = CurvedAnimation(parent: animation, curve: AppMotion.travelCurve);
    if (still) return FadeTransition(opacity: eased, child: child);
    // The dim and blur fade in; the paper grows the last few percent into place as it fades in.
    return FadeTransition(
      opacity: eased,
      child: ScaleTransition(scale: Tween<double>(begin: 0.94, end: 1).animate(eased), child: child),
    );
  }
}

class BusinessFlyer extends ConsumerWidget {
  const BusinessFlyer({required this.business, super.key});

  final Business business;

  /// The least room between the header row (where the close button sits) and the paper's top edge. The tape
  /// overhangs the paper by about 9 points, so this keeps it clear of the button.
  static const double paperTopGap = AppSpace.s16;

  void _message(BuildContext context, WidgetRef ref) {
    playHaptic(ref, Haptic.medium);
    showMessageSheet(context, to: business.ownerName, about: 'About: ${business.name}');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final EdgeInsets safe = MediaQuery.paddingOf(context);
    final bool pinned = ref.watch(pinnedBusinessIdsProvider).contains(business.id);

    return Stack(
      children: <Widget>[
        // The board, blurred and dimmed. Tapping it closes the flyer.
        Positioned.fill(
          child: Semantics(
            button: true,
            label: 'Close',
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(context).maybePop(),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: const ColoredBox(color: AppBoard.flyerDim),
              ),
            ),
          ),
        ),
        // The paper, in the middle of the room left under the header row. A tall flyer (large text) fills the
        // room and scrolls inside.
        Positioned(
          left: AppSpace.chromeInset,
          right: AppSpace.chromeInset,
          top: safe.top + AppMetrics.headerHeight + paperTopGap,
          bottom: safe.bottom + AppSpace.chromeInset,
          child: Align(
            alignment: Alignment.center,
            child: _FlyerPaper(
              business: business,
              pinned: pinned,
              onPin: () {
                playHaptic(ref, Haptic.light);
                ref.read(pinnedBusinessIdsProvider.notifier).toggle(business.id);
              },
              onMessage: () => _message(context, ref),
            ),
          ),
        ),
        // The close button: clear board glass, top right, in the header's row.
        Positioned(
          top: safe.top + AppSpace.s2,
          right: AppSpace.chromeInset,
          child: LcmGlassIconButton(
            key: const Key('flyer-close'),
            label: 'Close',
            icon: AppIcons.close,
            scheme: GlassScheme.board,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ),
      ],
    );
  }
}

/// The sheet of paper itself: tape over its top corners, a faint stamp of the category, the words, the pin
/// button, and the tear-off strip along the bottom. It scrolls inside if it is taller than the screen.
class _FlyerPaper extends StatelessWidget {
  const _FlyerPaper({
    required this.business,
    required this.pinned,
    required this.onPin,
    required this.onMessage,
  });

  final Business business;
  final bool pinned;
  final VoidCallback onPin;
  final VoidCallback onMessage;

  static const Size tapeSize = Size(72, 22);

  @override
  Widget build(BuildContext context) {
    final Business b = business;
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        DecoratedBox(
          key: const Key('flyer-paper'),
          decoration: const BoxDecoration(
            color: AppBoard.paperWhite,
            borderRadius: BorderRadius.all(Radius.circular(AppSpace.s4)),
            boxShadow: AppShadows.lift,
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.all(Radius.circular(AppSpace.s4)),
            child: Stack(
              children: <Widget>[
                // The stamp: the category's icon, big and faint, turned a little, top right.
                Positioned(
                  top: AppSpace.s24,
                  right: AppSpace.s20,
                  child: ExcludeSemantics(
                    child: Transform.rotate(
                      angle: 8 * math.pi / 180,
                      child: Icon(b.category.icon, size: 64, color: AppBoard.flyerStamp),
                    ),
                  ),
                ),
                SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(AppSpace.s24, AppSpace.s32 + AppSpace.s4, AppSpace.s24, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              b.category.label.toUpperCase(),
                              key: const Key('flyer-category'),
                              style: AppType.kicker.copyWith(color: AppColors.brandBlue),
                            ),
                            const SizedBox(height: AppSpace.s4 + AppSpace.s2),
                            Semantics(
                              header: true,
                              child: Padding(
                                // Room on the right so the name never runs under the stamp.
                                padding: const EdgeInsets.only(right: AppSpace.s56),
                                child: Text(b.name, key: const Key('flyer-name'), style: AppType.title1),
                              ),
                            ),
                            const SizedBox(height: AppSpace.s12),
                            Text(
                              b.description,
                              key: const Key('flyer-description'),
                              style: AppType.bodyReading.copyWith(color: AppColors.inkSecondary),
                            ),
                            const SizedBox(height: AppSpace.s16),
                            const DottedRule(),
                            const SizedBox(height: AppSpace.s16),
                            _Fact(label: 'Price', value: b.priceNote, valueKey: const Key('flyer-price')),
                            const SizedBox(height: AppSpace.s12),
                            _Fact(label: 'Hours', value: b.hours, valueKey: const Key('flyer-hours')),
                            const SizedBox(height: AppSpace.s12),
                            _Fact(label: 'Where', value: b.area, valueKey: const Key('flyer-area')),
                            const SizedBox(height: AppSpace.s12),
                            _RunBy(business: b),
                            const SizedBox(height: AppSpace.s24),
                            // The way to get in touch: one clear, full-width button. (The tear-off tabs below
                            // open the same message sheet, but they are tiny and turned on their side.)
                            MainButton(
                              key: const Key('flyer-message-button'),
                              label: 'Message ${b.name}',
                              height: 52,
                              onPressed: onMessage,
                            ),
                            const SizedBox(height: AppSpace.s12),
                            _PinButton(pinned: pinned, onTap: onPin),
                            const SizedBox(height: AppSpace.s24),
                          ],
                        ),
                      ),
                      _TearOffStrip(business: b, onTap: onMessage),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        // Two strips of flame tape over the top corners, outside the paper's clip so they overhang its edge.
        Positioned(
          left: AppSpace.s12,
          top: -tapeSize.height / 2 + AppSpace.s2,
          child: _tape(-8),
        ),
        Positioned(
          right: AppSpace.s12,
          top: -tapeSize.height / 2 + AppSpace.s2,
          child: _tape(6),
        ),
      ],
    );
  }

  Widget _tape(double degrees) => IgnorePointer(
        child: ExcludeSemantics(
          child: Transform.rotate(
            angle: degrees * math.pi / 180,
            child: CustomPaint(size: tapeSize, painter: const TapePainter(kind: TapeKind.flame)),
          ),
        ),
      );
}

/// A small label in capitals over a value in body type.
class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value, required this.valueKey});

  final String label;
  final String value;
  final Key valueKey;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(label.toUpperCase(), style: AppType.kicker),
        const SizedBox(height: AppSpace.s4),
        Text(value, key: valueKey, style: AppType.body),
      ],
    );
  }
}

/// "RUN BY": the owner's initials in a disc, their name, and their class year.
class _RunBy extends StatelessWidget {
  const _RunBy({required this.business});

  final Business business;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Text('RUN BY', style: AppType.kicker),
        const SizedBox(height: AppSpace.s8),
        Row(
          children: <Widget>[
            ExcludeSemantics(child: AccountAvatar(initials: initialsFromName(business.ownerName), size: 40)),
            const SizedBox(width: AppSpace.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(business.ownerName, key: const Key('flyer-owner'), style: AppType.body),
                  Text('Class of ${business.classYear}', style: AppType.footnote),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// "Pin to my board" / "Pinned on my board": a flat pill, the only way to keep a business, and it stays inside
/// this feature (the Saved tab holds listings only).
class _PinButton extends StatelessWidget {
  const _PinButton({required this.pinned, required this.onTap});

  final bool pinned;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color fill = pinned ? AppColors.brandBlue : AppColors.insetChipFill;
    final Color words = pinned ? AppColors.white : AppColors.ink;
    final String label = pinned ? 'Pinned on my board' : 'Pin to my board';
    return Semantics(
      button: true,
      selected: pinned,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        key: const Key('flyer-pin'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          // At least 44 tall; taller when the words are (large text sizes).
          constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s8),
          alignment: Alignment.center,
          decoration: ShapeDecoration(color: fill, shape: const StadiumBorder()),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(pinned ? AppIcons.pinned : AppIcons.pin, size: AppSpace.s20, color: words),
              const SizedBox(width: AppSpace.s8),
              Flexible(child: Text(label, style: AppType.headline.copyWith(color: words), textAlign: TextAlign.center)),
            ],
          ),
        ),
      ),
    );
  }
}

/// The tear-off strip along the bottom of the flyer: under a dashed line, six tabs each reading "MESSAGE" and the
/// business's name from bottom to top, with dashed cuts between them. One button: tapping any tab opens the
/// message sheet.
class _TearOffStrip extends StatelessWidget {
  const _TearOffStrip({required this.business, required this.onTap});

  final Business business;
  final VoidCallback onTap;

  static const int tabs = 6;
  static const double height = 84;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Message ${business.ownerName} about ${business.name}',
      excludeSemantics: true,
      child: GestureDetector(
        key: const Key('flyer-message'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: height,
          // The lettering on the tabs is decoration that repeats six times, so like the chip strip and the
          // title pill it follows the text size only up to 130 % (a screen reader gets the whole sentence).
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: AppType.chromeMaxTextScale,
            child: CustomPaint(
              painter: const _TearCutsPainter(tabs: tabs),
              child: Row(
                children: <Widget>[
                  for (int i = 0; i < tabs; i++)
                    Expanded(
                      child: Center(
                        // quarterTurns 3 = a quarter turn anticlockwise: the words read from bottom to top.
                        child: RotatedBox(
                          quarterTurns: 3,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'MESSAGE',
                                maxLines: 1,
                                softWrap: false,
                                overflow: TextOverflow.fade,
                                style: AppType.kicker.copyWith(color: AppColors.brandBlue),
                              ),
                              SizedBox(
                                width: height - AppSpace.s16,
                                child: Text(business.name, maxLines: 1, overflow: TextOverflow.fade, softWrap: false,
                                    style: AppType.caption),
                              ),
                            ],
                          ),
                        ),
                      ),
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

/// The dashed line above the strip and the dashed cuts between its tabs: one point wide, ink at 35 %.
class _TearCutsPainter extends CustomPainter {
  const _TearCutsPainter({required this.tabs});

  final int tabs;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = AppBoard.tearOffDash
      ..strokeWidth = 1;
    _dashed(canvas, Offset(0, 0.5), Offset(size.width, 0.5), paint);
    final double tabWidth = size.width / tabs;
    for (int i = 1; i < tabs; i++) {
      _dashed(canvas, Offset(tabWidth * i, AppSpace.s8), Offset(tabWidth * i, size.height - AppSpace.s8), paint);
    }
  }

  void _dashed(Canvas canvas, Offset from, Offset to, Paint paint) {
    const double dash = 4;
    const double gap = 4;
    final double length = (to - from).distance;
    final Offset step = (to - from) / length;
    for (double d = 0; d < length; d += dash + gap) {
      final double end = d + dash > length ? length : d + dash;
      canvas.drawLine(from + step * d, from + step * end, paint);
    }
  }

  @override
  bool shouldRepaint(_TearCutsPainter old) => old.tabs != tabs;
}
