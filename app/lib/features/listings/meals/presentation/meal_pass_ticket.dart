// The meal pass itself: the ticket a student shows at the cafeteria counter to say "this meal was given to me".
// Benny's words (2026-12-09): "a nice approval popup badge/ribbon thingy to display to show that 'user x consents to
// giving his meal of y to user z' in a nice visually pleasing way". It is built from the sketch he approved, piece
// for piece, in LCM's own pieces:
//
//   ┌──────────────────────────────────┐
//   │ ✓ Meal pass              Claimed │   a green band: good. Grey and "Over" once the release time has passed
//   │                                  │
//   │              Dinner              │   the meal, large, and the dish when the giver said
//   │       Wednesday, December 9      │   the day
//   │                                  │
//   │     (EB)        →        (NS)    │   the giver's disc, an arrow, the receiver's disc
//   │   Eli Birnbaum      Noam Sternb… │
//   │      gives            receives   │
//   │                                  │
//   │  Eli Birnbaum gave tonight's     │   the one sentence
//   │  dinner to Noam Sternberg.       │
//   ◖ - - - - - - - - - - - - - - - - -◗   the tear: two notches and a dashed line (core/widgets/ticket_paper.dart)
//   │ Claimed at               6:12 PM │
//   │ Good until       10:30 PM tonight│
//   │ Right now             6:14:07 PM │   a clock that keeps moving
//   │ The clock keeps moving, so a     │
//   │ saved screenshot is easy to spot.│
//   │▓▓▓▓▓▓▓▓▓▓▓▓░░░░░░░░░░░░░░░░░░░░░░│   how much of its time is left (the auction ticket's flame bar)
//   └──────────────────────────────────┘
//
// It is made to be read by someone else at arm's length, outdoors: ink on white paper, the meal at the app's largest
// size, nothing cut at 375 points wide (a long name takes a second line). It draws only what it is handed (a pass and
// the moment it is now), so a test can show it at any moment; meal_pass_screen.dart keeps the moment moving.
import 'package:flutter/widgets.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/account_avatar.dart';
import '../../../../core/widgets/ticket_paper.dart';
import '../../presentation/listing_card.dart' show TimeBar;
import '../data/meal.dart';
import '../data/meal_words.dart';

class MealPassTicket extends StatelessWidget {
  const MealPassTicket({required this.pass, required this.now, this.gaveDish, super.key});

  final MealPass pass;

  /// On a trade's pass, the dish the reader gave for it (their own meal of the pair), for the other side's line.
  final String? gaveDish;

  /// The moment it is now, by the clock the pass was answered with.
  final DateTime now;

  /// The share of the pass's time that is left, from 1 (just claimed) down to 0 (over), in steps of a minute so the
  /// bar moves once a minute and not sixty times.
  static double shareLeft(MealPass pass, DateTime now) {
    final int whole = pass.goodUntil.difference(pass.claimedAt).inMinutes;
    if (whole <= 0) return 0;
    final int left = pass.goodUntil.difference(now).inMinutes;
    return (left / whole).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final bool over = passIsOver(pass, now);
    // The words on a ticket follow the phone's text size only so far: it has to stay one ticket on one screen.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: AppType.chromeMaxTextScale,
      child: Semantics(
        container: true,
        label: over ? '$passTitle, $passOverWord' : '$passTitle, ${passStateWord(pass)}',
        child: TicketPaper(
          key: const Key('meal-pass-ticket'),
          color: AppMeals.passPaper,
          corner: AppMeals.passCorner,
          notch: AppMeals.passNotch,
          top: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              _Band(over: over, state: passStateWord(pass)),
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s20, AppSpace.s20, AppSpace.s20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Semantics(
                      header: true,
                      child: Text(
                        pass.type.label,
                        key: const Key('meal-pass-meal'),
                        textAlign: TextAlign.center,
                        style: AppType.display,
                      ),
                    ),
                    if (pass.dishName != null)
                      Text(
                        pass.dishName!,
                        key: const Key('meal-pass-dish'),
                        textAlign: TextAlign.center,
                        style: AppType.title3,
                      ),
                    Text(
                      mealDayWords(pass.day),
                      key: const Key('meal-pass-day'),
                      textAlign: TextAlign.center,
                      style: AppType.body.copyWith(color: AppColors.inkSecondary),
                    ),
                    const SizedBox(height: AppSpace.s20),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(
                          child: _Person(
                            key: const Key('meal-pass-giver'),
                            person: pass.giver,
                            // A trade: what each student gives ("gives Baked Ziti"); both give, so the arrow goes
                            // both ways (2026-12-21).
                            does: pass.isTrade ? passGivesDishWords(pass.dishName, pass.type) : passGivesWord,
                            disc: over ? AppMeals.discOver : AppMeals.giverDisc,
                          ),
                        ),
                        // Level with the middle of the two discs.
                        SizedBox(
                          height: AppMeals.passDisc,
                          child: ExcludeSemantics(
                            child: Icon(
                              pass.isTrade ? AppIcons.tradeBothWays : AppIcons.handOver,
                              key: const Key('meal-pass-arrow'),
                              size: AppSpace.s24,
                              color: AppColors.inkSecondary,
                            ),
                          ),
                        ),
                        Expanded(
                          child: _Person(
                            key: const Key('meal-pass-receiver'),
                            person: pass.receiver,
                            does: pass.isTrade ? passGivesDishWords(gaveDish, pass.type) : passReceivesWord,
                            disc: over ? AppMeals.discOver : AppMeals.receiverDisc,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpace.s20),
                    Text(
                      passSentence(pass, now),
                      key: const Key('meal-pass-sentence'),
                      textAlign: TextAlign.center,
                      style: AppType.body,
                    ),
                    // What to ask for at the counter, and under whose name: said when the pass names a dish or is one
                    // of a trade's two meals (the sentence above already names the giver of a plain claimed meal).
                    if (pass.dishName != null || pass.isTrade) ...<Widget>[
                      const SizedBox(height: AppSpace.s8),
                      Text(
                        // A trade: the other side's line ("Eitan Roth picks up your Teriyaki Salmon under your
                        // name."); the reader's own is the sentence above.
                        pass.isTrade ? passOtherSideWords(pass, gaveDish) : passPickUpWords(pass),
                        key: const Key('meal-pass-pick-up'),
                        textAlign: TextAlign.center,
                        style: AppType.subheadStrong,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          stub: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s16, AppSpace.s20, AppSpace.s16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    _Fact(
                      key: const Key('meal-pass-claimed-at'),
                      label: passAtLabel(pass),
                      value: mealClock(pass.claimedAt),
                    ),
                    _Fact(
                      key: const Key('meal-pass-good-until'),
                      label: over ? passEndedAtLabel : passGoodUntilLabel,
                      value: over ? mealClock(pass.goodUntil) : passGoodUntilWords(pass),
                    ),
                    _Fact(
                      key: const Key('meal-pass-now'),
                      label: passRightNowLabel,
                      value: mealClockWithSeconds(now),
                      // The moving clock: larger, in the pass's own colour, every digit one width so it never wobbles.
                      valueStyle: AppType.countdown.copyWith(color: over ? AppColors.inkSecondary : AppMeals.passBand),
                    ),
                    const SizedBox(height: AppSpace.s8),
                    Text(
                      over ? passOverNote(pass) : passClockNote,
                      key: const Key('meal-pass-note'),
                      style: AppType.footnote.copyWith(color: over ? AppColors.ink : AppColors.inkSecondary),
                    ),
                  ],
                ),
              ),
              // How much of the pass's time is left: the flame bar an auction's ticket has.
              TimeBar(key: const Key('meal-pass-time-bar'), share: over ? 0 : shareLeft(pass, now)),
            ],
          ),
        ),
      ),
    );
  }
}

/// The band across the top: a tick and "Meal pass" at the left, "Claimed" at the right, white on green; the same in
/// grey, with "Over", once the pass is over. The word carries the state as well as the colour.
class _Band extends StatelessWidget {
  const _Band({required this.over, required this.state});

  final bool over;

  /// "Claimed", or on a trade's pass "Traded".
  final String state;

  @override
  Widget build(BuildContext context) {
    final TextStyle words = AppType.headline.copyWith(color: AppColors.white);
    return ColoredBox(
      key: const Key('meal-pass-band'),
      color: over ? AppMeals.passBandOver : AppMeals.passBand,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s12),
        child: Row(
          children: <Widget>[
            ExcludeSemantics(
              child: Icon(over ? AppIcons.endTime : AppIcons.done, size: AppSpace.s24, color: AppColors.white),
            ),
            const SizedBox(width: AppSpace.s8),
            Expanded(child: Text(passTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: words)),
            const SizedBox(width: AppSpace.s8),
            Text(over ? passOverWord : state, key: const Key('meal-pass-state'), maxLines: 1, style: words),
          ],
        ),
      ),
    );
  }
}

/// One of the two students: their disc (their initials, as everywhere in LCM), their name, and what they do.
class _Person extends StatelessWidget {
  const _Person({required this.person, required this.does, required this.disc, super.key});

  final MealPerson person;
  final String does;
  final Color disc;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${person.name} $does',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          SizedBox.square(
            dimension: AppMeals.passDisc,
            child: DecoratedBox(
              decoration: ShapeDecoration(color: disc, shape: const CircleBorder()),
              child: Center(
                // The letters scale with the disc, not with the phone's text size (core/widgets/account_avatar.dart).
                child: Text(
                  initialsFromName(person.name),
                  maxLines: 1,
                  textScaler: TextScaler.noScaling,
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: AppMeals.passDisc * 0.39,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
                    height: 1,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpace.s8),
          // A long name takes a second line; it is never cut on the first.
          Text(
            person.name,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppType.subheadStrong,
          ),
          Text(does, textAlign: TextAlign.center, style: AppType.footnote),
        ],
      ),
    );
  }
}

/// One fact on the stub: its label at the left, its value at the right.
class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value, this.valueStyle, super.key});

  final String label;
  final String value;
  final TextStyle? valueStyle;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label, $value',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            Text(label, style: AppType.subhead.copyWith(color: AppColors.inkSecondary)),
            const SizedBox(width: AppSpace.s12),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.right,
                maxLines: 1,
                softWrap: false,
                style: valueStyle ?? AppType.headline,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
