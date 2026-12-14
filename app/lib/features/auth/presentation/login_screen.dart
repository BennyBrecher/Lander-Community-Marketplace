// The login screen: the first screen, and the first glass moment. SRS 3.1 (Login); spec 4.1, changed by the SRS
// on 2026-10-25 from an email-only gate to a username and password.
//
// Deep Lander blue shading to Lander blue, top to bottom. "LCM" in the biggest type in the app, with a flame
// full stop. Three cut-paper pictures (a book cover, headphones, a lamp) drift slowly in the open space between
// the words and a glass card that holds the username and password fields, the "Sign in" button, and two links:
// "Create an account" (the wizard, onboarding/) and, in the demo build, "Try the demo" (one-tap demo accounts).
//
// The pictures sit in the room above the card's resting place (scaled down if a phone has less room), and the
// book cover tucks its lower corner behind the card's TOP edge, on the right, where the card has no words: that
// is the first glass moment, the book seen bending through the card's rim. The card is a slightly clearer pane
// than a sheet (GlassTier.card) so the book shows through, and everything behind its words is plain blue. While
// the keyboard is up, and the card rides up over that room, the pictures and the words above them fade away.
//
// One rule: a username and password that belong together get in. Anything else gets a red outline, an icon AND a
// sentence (never colour alone), a shake, and the error tap from the phone's motor; the username stays, the
// password is cleared, and the student may try again as often as they like (SRS 3.1). Accounts live only on this
// phone for now, with the password kept as a salted hash (features/auth/data/password_hash.dart); real sign-in
// arrives with AWS Cognito, Amazon's sign-in service. Settings > About says so.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/backend/backend.dart';
import '../../../core/glass/lcm_glass.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/main_button.dart';
import '../../listings/presentation/tiles/tile_look.dart';
import '../../listings/presentation/tiles/tile_objects.dart';
import '../../listings/presentation/tiles/tile_painter.dart';
import '../data/demo_accounts.dart';
import '../data/session.dart';
import 'demo_accounts_sheet.dart';
import 'gate_parts.dart';
import 'onboarding/onboarding_draft.dart';
import 'server_sign_in_card.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

/// Which field is missing when "Sign in" is pressed with one left empty.
enum _Missing { username, password }

class _LoginScreenState extends ConsumerState<LoginScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _username = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final FocusNode _usernameFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();

  /// Set when the last try failed: an empty field, or a username and password that do not belong together.
  _Missing? _missing;
  bool _refused = false;

  /// Counts 0 to 1 while the card shakes after a refused try.
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: AppMotion.travel,
  );

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    _usernameFocus.dispose();
    _passwordFocus.dispose();
    _shake.dispose();
    super.dispose();
  }

  void _submit() {
    final _Missing? missing = _username.text.trim().isEmpty
        ? _Missing.username
        : _password.text.isEmpty
        ? _Missing.password
        : null;
    if (missing == null &&
        ref
            .read(sessionProvider.notifier)
            .signIn(_username.text, _password.text)) {
      // Nothing else to do here: the router sees the new session and swaps this screen for Home by itself.
      playHaptic(ref, Haptic.success);
      return;
    }
    playHaptic(ref, Haptic.error);
    setState(() {
      _missing = missing;
      _refused = missing == null;
    });
    if (_refused) _password.clear(); // the username stays; the password is typed again
    if (!MediaQuery.disableAnimationsOf(context)) _shake.forward(from: 0);
    (missing == _Missing.username ? _usernameFocus : _passwordFocus)
        .requestFocus();
  }

  void _typed(String _) {
    // The red outline and the sentence clear as soon as the student starts fixing them.
    if (_refused || _missing != null) {
      setState(() {
        _refused = false;
        _missing = null;
      });
    }
  }

  void _createAccount() {
    playHaptic(ref, Haptic.selection);
    // A fresh wizard each time it is opened from here.
    ref.read(onboardingDraftProvider.notifier).reset();
    unawaited(
      context.push(RoutePaths.onboarding(OnboardingStep.inOrder.first.name)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final bool still = MediaQuery.disableAnimationsOf(context);
    // The words at the top step aside while the keyboard is up: the taller card rides over where they sit.
    final double wordsOpacity = keyboard > 0 ? 0 : 1;
    final Duration fade = still ? Duration.zero : AppMotion.fade;

    // Light clock and battery icons over the deep blue.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: GlassSchemeScope(
        scheme: GlassScheme.light,
        child: DecoratedBox(
          decoration: const BoxDecoration(gradient: AppGate.background),
          child: Stack(
            children: <Widget>[
              // The words at the top. Decoration to a screen reader, except the wordmark, which is the app's name.
              Positioned(
                left: AppSpace.s24,
                top: 96,
                child: AnimatedOpacity(
                  opacity: wordsOpacity,
                  duration: fade,
                  child: ExcludeSemantics(
                    child: Text('LANDER COMMUNITY MARKETPLACE', style: _kicker),
                  ),
                ),
              ),
              Positioned(
                left: AppSpace.s20,
                top: 118,
                child: AnimatedOpacity(
                  opacity: wordsOpacity,
                  duration: fade,
                  child: Semantics(
                    header: true,
                    label: 'LCM',
                    excludeSemantics: true,
                    child: Text.rich(
                      TextSpan(
                        text: 'LCM',
                        style: AppType.wordmark,
                        children: <InlineSpan>[
                          TextSpan(
                            text: '.',
                            style: AppType.wordmark.copyWith(
                              color: AppColors.brandFlame,
                            ),
                          ),
                        ],
                      ),
                      textScaler: TextScaler.noScaling,
                    ),
                  ),
                ),
              ),
              Positioned(
                left: AppSpace.s24,
                top: 222,
                width: 320,
                child: AnimatedOpacity(
                  opacity: wordsOpacity,
                  duration: fade,
                  child: Text(
                    'Buy, sell and find student-run services — inside the Lander community only.',
                    style: _lead,
                  ),
                ),
              ),

              // The pictures and the card, placed together by _GateLayout: the card rests 58 above the bottom of
              // the screen (and rides up to 12 above the keyboard); the pictures fill the room above its resting
              // place. TweenAnimationBuilder glides the card's bottom edge to its new place when the keyboard
              // comes or goes.
              Positioned.fill(
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(
                    end: keyboard > 0
                        ? keyboard + AppSpace.s12
                        : _cardRestBottom,
                  ),
                  duration: still ? Duration.zero : AppMotion.move,
                  curve: AppMotion.moveCurve,
                  child: _card(),
                  builder:
                      (BuildContext context, double cardBottom, Widget? card) =>
                          CustomMultiChildLayout(
                            delegate: _GateLayout(
                              cardBottom: cardBottom,
                              restBottom: _cardRestBottom,
                              stageTop: _stageTop,
                            ),
                            children: <Widget>[
                              LayoutId(
                                id: _GatePart.pictures,
                                child: AnimatedOpacity(
                                  key: const Key('sign-in-pictures'),
                                  opacity: keyboard > 0 ? 0 : 1,
                                  duration: fade,
                                  child: const _PictureStage(),
                                ),
                              ),
                              LayoutId(id: _GatePart.card, child: card!),
                            ],
                          ),
                ),
              ),
              // "Is LCM up?": a quiet way to the public status page, top right, clear of the words and the card.
              // It is here in every sign-in state, because that page is where a stopped database is started.
              Positioned(
                right: AppSpace.s24,
                top: MediaQuery.paddingOf(context).top,
                child: GateLink(
                  key: const Key('login-status'),
                  label: 'Is LCM up?',
                  onBlue: true,
                  onTap: () => unawaited(context.push(RoutePaths.status)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The glass card: the title, the two fields, the error, the button and the links. It shakes sideways when a
  /// try is refused.
  Widget _card() {
    return AnimatedBuilder(
      animation: _shake,
      builder: (BuildContext context, Widget? card) => Transform.translate(
        offset: Offset(_shakeOffset(_shake.value), 0),
        child: card,
      ),
      child: LcmGlassSurface(
        key: const Key('sign-in-card'),
        tier: GlassTier.card,
        radius: AppRadius.sheet,
        padding: const EdgeInsets.all(AppSpace.s24),
        // The server build's card has no password field at all (server_sign_in_card.dart).
        // AutofillGroup lets the iPhone's password manager fill both fields together.
        child: usesServer
            ? const ServerSignInCard()
            : AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Semantics(
                      header: true,
                      child: const Text(
                        'Sign in',
                        key: Key('sign-in-title'),
                        style: AppType.title3,
                      ),
                    ),
                    const SizedBox(height: AppSpace.s4),
                    const Text(
                      'Students and alumni only.',
                      style: AppType.footnote,
                    ),
                    const SizedBox(height: AppSpace.s16),
                    const GateLabel('Username', required: true),
                    const SizedBox(height: AppSpace.s8),
                    GateField(
                      key: const Key('login-username'),
                      controller: _username,
                      focus: _usernameFocus,
                      error: _missing == _Missing.username,
                      placeholder: 'Your username',
                      autofill: const <String>[AutofillHints.username],
                      onChanged: _typed,
                      onSubmitted: _passwordFocus.requestFocus,
                    ),
                    if (_missing == _Missing.username) ...<Widget>[
                      const SizedBox(height: AppSpace.s8),
                      const GateError(
                        'Type your username.',
                        key: Key('login-username-error'),
                      ),
                    ],
                    const SizedBox(height: AppSpace.s12),
                    const GateLabel('Password', required: true),
                    const SizedBox(height: AppSpace.s8),
                    GateField(
                      key: const Key('login-password'),
                      controller: _password,
                      focus: _passwordFocus,
                      error: _missing == _Missing.password || _refused,
                      placeholder: 'Your password',
                      obscure: true,
                      action: TextInputAction.done,
                      autofill: const <String>[AutofillHints.password],
                      onChanged: _typed,
                      onSubmitted: _submit,
                    ),
                    if (_missing == _Missing.password) ...<Widget>[
                      const SizedBox(height: AppSpace.s8),
                      const GateError(
                        'Type your password.',
                        key: Key('login-password-error'),
                      ),
                    ],
                    if (_refused) ...<Widget>[
                      const SizedBox(height: AppSpace.s8),
                      const GateError(
                        'That username and password do not match. Check both and try again.',
                        key: Key('login-error'),
                      ),
                    ],
                    const SizedBox(height: AppSpace.s16),
                    MainButton(
                      key: const Key('login-submit'),
                      label: 'Sign in',
                      flame: true,
                      onPressed: _submit,
                    ),
                    const SizedBox(height: AppSpace.s4),
                    // Wrap, not Row: at large text sizes the second link moves under the first instead of being cut.
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      children: <Widget>[
                        GateLink(
                          key: const Key('login-create'),
                          label: 'Create an account',
                          onTap: _createAccount,
                        ),
                        if (demoSignIns.isNotEmpty)
                          GateLink(
                            key: const Key('login-demo'),
                            label: 'Try the demo',
                            onTap: () {
                              playHaptic(ref, Haptic.selection);
                              unawaited(showDemoAccountsSheet(context, ref));
                            },
                          ),
                      ],
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  /// How far the card's bottom edge rests above the bottom of the screen while the keyboard is down.
  static const double _cardRestBottom = 58;

  /// Where the pictures' room starts, from the top of the screen: under the lead line and 10 points of air.
  static const double _stageTop = 276;

  /// The shake: four swings that shrink to nothing, 8 points wide at the start.
  static double _shakeOffset(double t) =>
      t == 0 ? 0 : math.sin(t * math.pi * 4) * 8 * (1 - t);

  // The two lines above the card, in soft white on the deep blue (10.4 to 1).
  static final TextStyle _kicker = AppType.kicker.copyWith(
    color: AppColors.whiteSoft,
  );
  static final TextStyle _lead = AppType.body.copyWith(
    color: AppColors.whiteSoft,
  );
}

/// The two things _GateLayout places.
enum _GatePart { pictures, card }

/// Places the card and the pictures. A "layout delegate" is a small class that is handed the screen's size and
/// decides where each child goes; this one needs the card's height before it can place the pictures, which is
/// exactly what it can find out here.
class _GateLayout extends MultiChildLayoutDelegate {
  _GateLayout({
    required this.cardBottom,
    required this.restBottom,
    required this.stageTop,
  });

  /// Where the card's bottom edge is now, up from the bottom of the screen (it moves with the keyboard).
  final double cardBottom;

  /// Where the card's bottom edge rests with the keyboard down.
  final double restBottom;

  /// Where the pictures' room starts, from the top of the screen.
  final double stageTop;

  @override
  void performLayout(Size size) {
    final double width = size.width - 2 * AppSpace.chromeInset;
    // As tall as its words need (at very large text sizes that can be taller than the screen, as before).
    final Size card = layoutChild(
      _GatePart.card,
      BoxConstraints(minWidth: width, maxWidth: width),
    );
    positionChild(
      _GatePart.card,
      Offset(AppSpace.chromeInset, size.height - cardBottom - card.height),
    );
    // The pictures' board is drawn so that its line [_PictureStage.cardLine] meets the top of the card where it
    // RESTS: everything above that line is open room, and only the book reaches below it, behind the card's
    // top edge. The board shrinks (never grows) to fit a narrower phone or a shorter room.
    final double restingTop = size.height - restBottom - card.height;
    final double room = restingTop - stageTop;
    final double scale = <double>[
      1,
      size.width / _PictureStage.board.width,
      room / _PictureStage.cardLine,
    ].reduce(math.min).clamp(0, 1).toDouble();
    final double boardHeight = _PictureStage.board.height * scale;
    layoutChild(
      _GatePart.pictures,
      BoxConstraints.tight(Size(size.width, boardHeight)),
    );
    positionChild(
      _GatePart.pictures,
      Offset(0, restingTop - _PictureStage.cardLine * scale),
    );
  }

  @override
  bool shouldRelayout(_GateLayout oldDelegate) =>
      oldDelegate.cardBottom != cardBottom ||
      oldDelegate.restBottom != restBottom ||
      oldDelegate.stageTop != stageTop;
}

/// The three drifting pictures, arranged on a board 440 x 320 and shrunk to fit when the room is smaller (a short
/// phone, or very large text making the card taller). The lamp overlaps the book's edge a little, like paper
/// cut-outs laid on a table.
///
/// The card's top edge crosses the board at [cardLine]. The headphones and the lamp stay above it with air to
/// spare; the book, on the right, hangs about 40 points below it, behind the card, where the card's corner has
/// no words (the title and the line under it end well to the left).
class _PictureStage extends StatelessWidget {
  const _PictureStage();

  static const Size board = Size(440, 320);

  /// Where the resting card's top edge crosses the board.
  static const double cardLine = 280;

  @override
  Widget build(BuildContext context) {
    // Each lap time comes from AppGate.driftSeconds (23, 31 and 37 seconds).
    return FittedBox(
      fit: BoxFit.contain,
      alignment: Alignment.topCenter,
      child: SizedBox.fromSize(
        size: board,
        child: Stack(
          clipBehavior: Clip.none,
          children: <Widget>[
            _DriftingTile(
              key: const Key('gate-book'),
              left: 246,
              top: 106,
              width: 150,
              height: 200,
              turnDegrees: -6,
              lapSeconds: AppGate.driftSeconds[0],
              child: const _BookCover(),
            ),
            _DriftingTile(
              key: const Key('gate-headphones'),
              left: 34,
              top: 44,
              width: 140,
              height: 116,
              turnDegrees: 4,
              lapSeconds: AppGate.driftSeconds[1],
              child: const _CutPaper(
                object: TileObject.headphones,
                stockIndex: 0,
                backdrop: TileBackdrop.circle,
              ),
            ),
            _DriftingTile(
              key: const Key('gate-lamp'),
              left: 118,
              top: 156,
              width: 120,
              height: 99,
              turnDegrees: -3,
              lapSeconds: AppGate.driftSeconds[2],
              child: const _CutPaper(
                object: TileObject.lamp,
                stockIndex: 1,
                backdrop: TileBackdrop.arch,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A picture that drifts 10 points either way on a slow lap, turned a little, with a white border and a soft
/// shadow. With Reduce Motion on it holds still.
class _DriftingTile extends StatefulWidget {
  const _DriftingTile({
    required this.left,
    required this.top,
    required this.width,
    required this.height,
    required this.turnDegrees,
    required this.lapSeconds,
    required this.child,
    super.key,
  });

  final double left;
  final double top;
  final double width;
  final double height;
  final double turnDegrees;
  final int lapSeconds;
  final Widget child;

  @override
  State<_DriftingTile> createState() => _DriftingTileState();
}

class _DriftingTileState extends State<_DriftingTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _lap = AnimationController(
    vsync: this,
    duration: Duration(seconds: widget.lapSeconds),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Never-ending motion keeps the screen redrawing, so it runs only when the iPhone allows motion.
    if (MediaQuery.disableAnimationsOf(context)) {
      _lap.stop();
    } else if (!_lap.isAnimating) {
      _lap.repeat();
    }
  }

  @override
  void dispose() {
    _lap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Widget framed = ExcludeSemantics(
      child: RepaintBoundary(
        child: Transform.rotate(
          angle: widget.turnDegrees * math.pi / 180,
          child: Container(
            width: widget.width + AppGate.tileBorder * 2,
            height: widget.height + AppGate.tileBorder * 2,
            padding: const EdgeInsets.all(AppGate.tileBorder),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(
                AppRadius.tile + AppGate.tileBorder,
              ),
              boxShadow: AppShadows.lift,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.tile),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
    return AnimatedBuilder(
      animation: _lap,
      builder: (BuildContext context, Widget? tile) {
        // A slow loop: across on a sine, up and down on a cosine, so the path is a small oval.
        final double t = _lap.value * 2 * math.pi;
        return Positioned(
          left: widget.left + AppGate.drift * math.sin(t),
          top: widget.top + AppGate.drift * math.cos(t) * 0.6,
          child: tile!,
        );
      },
      child: framed,
    );
  }
}

/// One of the hand-cut objects on its paper, drawn by the same painter as every listing's picture.
class _CutPaper extends StatelessWidget {
  const _CutPaper({
    required this.object,
    required this.stockIndex,
    required this.backdrop,
  });

  final TileObject object;
  final int stockIndex;
  final TileBackdrop backdrop;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: TilePainter(
        look: TileLook(
          stockIndex: stockIndex,
          backdrop: backdrop,
          turnDegrees: 0,
          cover: AppCovers.all.first,
          coverLayout: CoverLayout.band,
        ),
        subject: HandCutSubject(object),
      ),
      child: const SizedBox.expand(),
    );
  }
}

/// A textbook cover lettered with the course this app is built for.
class _BookCover extends StatelessWidget {
  const _BookCover();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.white,
      child: CustomPaint(
        painter: StandingCoverPainter(
          look: const TileLook(
            stockIndex: 0,
            backdrop: TileBackdrop.circle,
            turnDegrees: 0,
            cover: CoverColours(
              cover: AppColors.brandBlue,
              text: AppColors.white,
              accent: AppColors.brandFlame,
            ),
            coverLayout: CoverLayout.band,
          ),
          subject: const BookCoverSubject(
            code: 'MCON 357',
            title: 'Lander Community Marketplace',
          ),
          title: '',
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}
