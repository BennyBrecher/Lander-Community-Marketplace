// The Settings page (slides in over the tabs). Spec 4.12.
//
// Six groups of white panels on the pale page: APPEARANCE (the Glass style: Liquid, Frosted, Solid),
// NOTIFICATIONS (one switch per kind LCM sends in the app: messages, bookmarks on my posts, staff decisions and the
// rest; saved on the phone in the practice copy, and on LCM's server in the server build, where opening the page asks
// the server for them again, and a switch that could not be saved goes back and a toast says so), MARKETPLACE (the
// usual pickup spot), FEEL (haptics), DEMO CONTROLS (demo build only: the pretend connection, the clock jump, the rival
// bidder, the simulated students) and ABOUT LCM (the version, the course and team, and that the content is demo data).
//
// DEMO CONTROLS exist because there is no backend yet: they let a class demo show what the SRS asks for when a
// connection fails or a network filter blocks LCM (SRS 4.4, 6.2), when 30 days pass for a deleted listing (SRS 3.2),
// when two students bid at once (SRS 6.2), and when another student answers a message or bookmarks your post (SRS
// 3.5, 3.3). None is saved: closing LCM puts all four back.
//
// Every icon sits in the same small grey tile, in one colour. A switch row is ONE tap area: tapping anywhere on
// the row flips it.
//
// IN THE STUDENTS' LAPTOP FRAME the page is laid out for a laptop: the groups are cards in TWO COLUMNS that share the
// room, so the page uses its width and no row is a long stretched line.
//
//   ┌──────────────────────────────┬──────────────────────────────┐
//   │ APPEARANCE                   │ DEMO CONTROLS  (demo build)  │
//   │ NOTIFICATIONS                │ ABOUT LCM                    │
//   │ MARKETPLACE   (demo build)   │                              │
//   └──────────────────────────────┴──────────────────────────────┘
//
// What a student sets is on the left, what the build is and how it is shown in class on the right. The two columns
// start at the page's left margin, as the bar over them does, so the first card starts under the title, and in a
// laptop's window they run to the right margin. A card is some 440 to 540 points wide there and never wider than
// [_SettingsScreenState._cardMost] (in a very wide window the two keep to the left and the rest of the room stays
// empty), so each switch or value stands beside its label. Each row is made for a mouse and a keyboard: it tints under
// the mouse, Tab reaches it and Enter or Space works it; the Glass style control and "Jump ahead" sit on their row's
// own line instead of under it; the words are set a size smaller, as on the frame's other pages, and no sentence
// leaves its last word alone on a line; and the two lists of choices (the pickup spot, the demo connection) open as
// dialogs in the middle of the window. An admin's Settings has no students' frame and keeps the phone's one column.
//
// AT LAPTOP WIDTH (in the frame or not) nothing on the page calls the device a phone, and FEEL is not offered: a
// laptop, or a tablet that wide, has nothing to tap back with, and a switch that does nothing is not shown (spec 8,
// rule 24). Under that width every word is as it was.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_info.dart';
import '../../../core/backend/backend.dart';
import '../../../core/backend/browser_window.dart';
import '../../../core/demo/demo_clock.dart';
import '../../../core/demo/demo_network.dart';
import '../../../core/demo/demo_simulation.dart';
import '../../../core/demo/outcome.dart';
import '../../../core/glass/lcm_glass.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/util/words.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/grouped_panel.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/pushed_page.dart';
import '../../../core/widgets/sheet_measure.dart';
import '../../../core/widgets/fade_mask.dart';
import '../../../core/widgets/student_desk.dart';
import '../../../core/widgets/toast.dart';
import '../../auth/data/session.dart';
import '../../listings/data/listings_providers.dart';
import '../../listings/data/pickup_spots.dart';
import '../../listings/meals/data/college_time.dart';
import '../../listings/meals/data/meal.dart' show MealDay;
import '../../listings/meals/data/meal_words.dart' show mealClock, mealWeekday;
import '../../../core/widgets/inset_chip.dart';
import '../../../core/widgets/main_button.dart';
import '../../notifications/data/meal_notifications.dart' show isPracticeMealNotice;
import '../../notifications/data/notifications_repository.dart';
import '../../notifications/data/server_notification_switches.dart';
import '../data/notification_settings.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  @override
  void initState() {
    super.initState();
    // The server build asks each time the page opens which switches are off: one may have been flipped on another
    // device since.
    if (usesServer) unawaited(Future<void>.microtask(() => ref.read(serverSwitchesProvider.notifier).askAgain()));
  }

  Future<void> _choosePickupSpot(BuildContext context, WidgetRef ref) async {
    Widget sheet(BuildContext sheetContext) => _PickupSpotSheet(
          current: ref.read(usualPickupSpotProvider),
          onChoose: (String spot) => Navigator.of(sheetContext).pop(spot),
        );
    // In the students' laptop frame: a dialog in the middle of the window.
    final String? chosen = StudentDesk.at(context)
        ? await showDeskDialog<String>(context, builder: sheet)
        : await showLcmGlassSheet<String>(context: context, halfHeight: 0.5, builder: sheet);
    if (chosen == null) return;
    playHaptic(ref, Haptic.selection);
    ref.read(usualPickupSpotProvider.notifier).choose(chosen);
  }

  Future<void> _chooseConnection(BuildContext context, WidgetRef ref) async {
    Widget sheet(BuildContext sheetContext) => _ConnectionSheet(
          current: ref.read(demoConnectionProvider),
          onChoose: (DemoConnection connection) => Navigator.of(sheetContext).pop(connection),
        );
    final DemoConnection? chosen = StudentDesk.at(context)
        ? await showDeskDialog<DemoConnection>(context, builder: sheet)
        : await showLcmGlassSheet<DemoConnection>(
            context: context,
            // As tall as its choices: it was half the screen, which left about 120 points blank under the last one.
            panelHeight: _ConnectionSheet.fittedHeight(context, ref.read(demoConnectionProvider)),
            builder: sheet,
          );
    if (chosen == null) return;
    playHaptic(ref, Haptic.selection);
    ref.read(demoConnectionProvider.notifier).choose(chosen);
  }

  Future<void> _chooseTimeOfDay(BuildContext context, WidgetRef ref) async {
    Widget sheet(BuildContext sheetContext) => _TimeOfDaySheet(
          now: ref.read(demoClockProvider)(),
          base: ref.read(demoBaseClockProvider)(),
          moved: ref.read(demoClockOffsetProvider) != Duration.zero,
          onChoose: (DateTime? moment) => Navigator.of(sheetContext).pop(_TimeChoice(moment)),
        );
    final _TimeChoice? chosen = StudentDesk.at(context)
        ? await showDeskDialog<_TimeChoice>(context, builder: sheet)
        : await showLcmGlassSheet<_TimeChoice>(context: context, halfHeight: 0.86, builder: sheet);
    if (chosen == null) return;
    playHaptic(ref, Haptic.selection);
    final DemoClockOffset clock = ref.read(demoClockOffsetProvider.notifier);
    final DateTime? moment = chosen.moment;
    // The day's meals start afresh at the new moment (the practice stores are set afresh when the clock moves:
    // practice_meals.dart), so the notices of the old ones go too: those that open a meal's pass or Home.
    ref.read(notificationsStoreProvider.notifier).drop(isPracticeMealNotice);
    if (moment == null) {
      clock.backToReal();
    } else {
      clock.showFrom(moment);
    }
  }

  /// A tap on a notification switch. The practice copy keeps the choice on the phone. The server build shows it at
  /// once and saves it on LCM's server; if that did not get through, the switch has gone back and a toast says why.
  Future<void> _setNotificationSwitch(BuildContext context, WidgetRef ref, NotificationKind kind, bool on) async {
    playHaptic(ref, Haptic.selection);
    if (!usesServer) {
      ref.read(notificationSwitchProvider(kind).notifier).set(on: on);
      return;
    }
    final Outcome? outcome = await ref.read(serverSwitchesProvider.notifier).set(kind, on: on);
    if (outcome == null || outcome is Succeeded || !context.mounted) return;
    playHaptic(ref, Haptic.error);
    showLcmToast(context, message: switchNotSavedWords(outcome), bottomGap: toastGapWithoutTabBar);
  }

  @override
  Widget build(BuildContext context) {
    final bool locked = ref.watch(glassLockedToSolidProvider);
    final String? pickup = ref.watch(usualPickupSpotProvider);
    final bool haptics = ref.watch(hapticsEnabledProvider);
    final bool browser = ref.watch(onWebsiteProvider);
    final bool desk = StudentDesk.of(context);
    // The words are a laptop's from the width a laptop's layouts start at, whether or not the page is in the frame.
    final bool laptop = isDesktopWidth(context);
    // In the students' laptop frame the control sits at the end of its row's line, unless it has a sentence to say
    // under itself (while it is locked), which needs the row's whole width.
    final bool pickerOnLine = desk && !locked;

    final Widget appearance = _Group(
      label: 'Appearance',
      note: locked
          ? null
          : browser
              ? 'Frosted blurs what is behind the glass, Solid hides it. Increase Contrast, in this device\'s '
                  'settings, forces\u00A0Solid.'
          : laptop
              ? 'Liquid bends what is behind LCM\'s glass, Frosted only blurs it, Solid hides it. Reduce Transparency '
                  'and Increase Contrast, in this device\'s settings, force\u00A0Solid.'
              : 'Liquid bends the page behind the bars, Frosted only blurs it, Solid hides it. The iPhone\'s '
                  'Reduce Transparency and Increase Contrast switches force Solid.',
      children: <Widget>[
        if (pickerOnLine)
          const _SettingRow(
            icon: AppIcons.appearance,
            title: 'Glass style',
            trailing: SizedBox(width: _pickerWidth, child: GlassStylePicker()),
          )
        else
          const _SettingRow(
            icon: AppIcons.appearance,
            title: 'Glass style',
            below: Padding(
              padding: EdgeInsets.only(top: AppSpace.s12, bottom: AppSpace.s4),
              child: GlassStylePicker(),
            ),
          ),
      ],
    );
    // College staff are told nothing in the app (every notice is about a student's own listing, service, request,
    // chat, meal or rating, 2026-12-20), so their Settings has no notification switches at all.
    final bool staff = ref.watch(currentAccountProvider)?.role.usesDashboardOnly ?? false;
    final Widget? notifications = staff ? null : _Group(
      label: 'Notifications',
      dividers: true,
      // The last sentence is true of every build (2026-12-17): no build sends anything while LCM is closed yet (the
      // server's push worker is not built, core/backend/browser_alerts.dart). It said they "arrive with LCM's server".
      note: laptop
          ? 'In the app: a small card at the bottom left of the page and a count on the bell (and on Chats, for '
              'messages). Off stops the card and the count; the bell\'s list still keeps everything. Notifications '
              'while LCM is closed are not sent\u00A0yet.'
          : 'In the app: a banner under the header and a count on the bell (and on Chats, for messages). '
              'Off stops the banner and the count; the bell\'s list still keeps everything. Phone notifications '
              'are not sent yet.',
      children: <Widget>[
        for (final NotificationKind kind in NotificationKind.values)
          _SwitchRow(
            key: Key('settings-notify-${kind.name}'),
            icon: kind.icon,
            title: kind.label,
            detail: kind.detail,
            value: ref.watch(notificationSwitchProvider(kind)),
            onChanged: (bool on) => unawaited(_setNotificationSwitch(context, ref, kind, on)),
          ),
      ],
    );
    // The usual pickup spot belongs to the demo build: a listing on the server has no pickup spot yet (the design's
    // listing table has no column for one), so the server build does not offer a setting for it.
    final Widget? marketplace = !appIsDemo
        ? null
        : _Group(
            label: 'Marketplace',
            note: 'A public spot near campus. New listings start at this spot; you can still change it on the form.',
            children: <Widget>[
              _PickRow(
                key: const Key('settings-pickup'),
                icon: AppIcons.pickup,
                title: 'Usual pickup spot',
                value: pickup ?? 'Choose',
                onTap: () => unawaited(_choosePickupSpot(context, ref)),
              ),
            ],
          );
    // Not at laptop width: nothing there taps back, so the switch would do nothing.
    final Widget? feel = laptop
        ? null
        : _Group(
            label: 'Feel',
            children: <Widget>[
              _SwitchRow(
                key: const Key('settings-haptics'),
                icon: AppIcons.haptics,
                title: 'Haptics',
                detail: 'Small taps from the phone when you choose, save or sign in',
                value: haptics,
                onChanged: (bool on) {
                  ref.read(hapticsEnabledProvider.notifier).set(enabled: on);
                  // Played AFTER the switch is set, so turning haptics on gives one tap and off gives none.
                  playHaptic(ref, Haptic.selection);
                },
              ),
            ],
          );
    final Widget? demoControls =
        appIsDemo
            ? _DemoControls(
                onChooseConnection: () => unawaited(_chooseConnection(context, ref)),
                onChooseTime: () => unawaited(_chooseTimeOfDay(context, ref)),
              )
            : null;
    final Widget about = _Group(
      label: 'About LCM',
      dividers: true,
      children: <Widget>[
        _SettingRow(
          key: const Key('settings-version'),
          icon: AppIcons.about,
          title: 'Version',
          trailing: Text(appVersionLabel, style: AppType.subheadStrong.copyWith(color: AppColors.inkSecondary)),
        ),
        _SettingRow(
          key: const Key('settings-team'),
          icon: AppIcons.team,
          title: 'Built for $appCourse',
          detail: 'by ${appTeam.join(' and ')}, Lander College',
        ),
        // What this build runs on. The demo build's two rows say what is made up; the server build's row says what
        // is real and what is not connected yet.
        if (appIsDemo) ...<Widget>[
          const _SettingRow(
            key: Key('settings-demo-data'),
            icon: AppIcons.demoData,
            title: 'Demo data',
            detail: 'The listings, the businesses, the Looking For posts, the ratings and the students who '
                'answer your chats are made-up demo data.',
          ),
          // The technical side of the demo, kept here and out of the screens people use every day.
          _SettingRow(
            key: const Key('settings-demo-server'),
            icon: AppIcons.server,
            title: 'What the demo leaves out',
            detail: laptop
                ? 'This practice copy has no server. Accounts stay on this device, and the school email is '
                    'checked for its shape only. Posted listings, bids, deletions, photos, chats and notifications '
                    'live in this device\'s memory until LCM is closed, and the other students are simulated. The '
                    'live LCM runs on its own server, and students sign in through its own sign-in service.'
                : 'This practice copy has no server. Accounts stay on this phone, and the school email is '
                    'checked for its shape only. Posted listings, bids, deletions, photos, chats and notifications '
                    'live in this phone\'s memory until LCM is closed, and the other students are simulated. The '
                    'live LCM runs on its own server, and students sign in through its own sign-in service.',
          ),
        ] else
          const _SettingRow(
            key: Key('settings-server'),
            icon: AppIcons.server,
            title: "Running on LCM's server",
            detail: "Sign-in, your profile, listings, services, bookmarks and chats are real and kept on "
                "LCM's server. Photos and alerts while LCM is closed are not "
                'connected yet, so this build leaves them out.',
          ),
      ],
    );

    // The laptop's two columns. See the top of this file.
    if (desk) {
      Widget column(String key, List<Widget?> groups) => Column(
            key: Key(key),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: _spaced(groups),
          );
      return PushedPage(
        title: 'Settings',
        // As wide as the two columns at their widest, so with the rail hidden the whole page (Back and the title
        // with it) sits in the window's middle on the content's left edge (round 4 R8; 2026-12-21: the columns alone
        // were centred, and Back stayed at the room's left).
        deskWidth: 2 * (_cardMost + 2 * AppSpace.chromeInset) + 2 * (AppSpace.gutter - AppSpace.chromeInset),
        slivers: <Widget>[
          SliverToBoxAdapter(
            child: Padding(
              // The cards set themselves in by 16; 4 more makes the page's 20 (as on the Account page).
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter - AppSpace.chromeInset),
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints room) {
                  // Half the room each, up to the widest a card reads well at (with the 16 it is set in by each
                  // side).
                  final double each = (room.maxWidth / 2).clamp(0, _cardMost + 2 * AppSpace.chromeInset).toDouble();
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      // No gap of its own between the two: each column's cards are set in by 16, which makes 32.
                      // Tab goes down the left column before it starts on the right one.
                      SizedBox(
                        width: each,
                        child: FocusTraversalGroup(
                          child: column('settings-column-yours', <Widget?>[appearance, notifications, marketplace]),
                        ),
                      ),
                      SizedBox(
                        width: each,
                        child: FocusTraversalGroup(
                          child: column('settings-column-build', <Widget?>[demoControls, about]),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      );
    }

    return PushedPage(
      title: 'Settings',
      // An admin's Settings in a laptop's window: a column in the middle, not the phone's page stretched across it.
      laptopWidth: AppDesk.readingWidth + 2 * AppSpace.gutter,
      slivers: <Widget>[
        const SliverPadding(padding: EdgeInsets.only(top: AppSpace.s8)),
        SliverList.list(
          children: _spaced(<Widget?>[appearance, notifications, marketplace, feel, demoControls, about]),
        ),
      ],
    );
  }

  /// The [groups] that show, with the gap between two groups between each pair.
  static List<Widget> _spaced(List<Widget?> groups) => <Widget>[
        for (final (int i, Widget group) in groups.nonNulls.indexed) ...<Widget>[
          if (i > 0) const SizedBox(height: AppSpace.groupGap),
          group,
        ],
      ];

  /// The widest a card grows in the laptop's two columns: a row's switch is never further than this from its label.
  static const double _cardMost = 560;

  /// The Glass style control at the end of its row's line: as wide as its three words need, so "Glass style" keeps
  /// its line in the narrowest card.
  static const double _pickerWidth = 232;
}

/// One group of rows: the phone's grouped panel, or in the students' laptop frame the same group drawn for a mouse
/// (a box whose rows tint under it and bring their own side margins).
class _Group extends StatelessWidget {
  const _Group({required this.label, required this.children, this.note, this.dividers = false});

  final String label;
  final List<Widget> children;
  final String? note;
  final bool dividers;

  @override
  Widget build(BuildContext context) {
    final String? note = this.note;
    if (StudentDesk.of(context)) {
      return DeskGroup(
        label: label,
        // Its last two words together, so the sentence does not end with a word alone on a line.
        note: note == null ? null : keepLastTwo(note),
        dividers: dividers,
        // The line between two rows starts under their words, past the icon tile.
        dividerInset: AppSpace.s16 + AppCards.settingsIconTile + AppSpace.s12,
        children: children,
      );
    }
    return GroupedPanel(
      label: label,
      note: note,
      dividers: dividers,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
      children: children,
    );
  }
}

/// DEMO CONTROLS: the pretend connection, the clock jump and the rival bidder. Demo build only.
class _DemoControls extends ConsumerWidget {
  const _DemoControls({required this.onChooseConnection, required this.onChooseTime});

  final VoidCallback onChooseConnection;
  final VoidCallback onChooseTime;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DemoConnection connection = ref.watch(demoConnectionProvider);
    ref.watch(demoClockOffsetProvider);
    final Duration jumped = ref.read(demoClockOffsetProvider.notifier).jumped;
    final bool rival = ref.watch(rivalBidderProvider);
    final bool simulated = ref.watch(simulatedStudentsProvider);
    final bool desk = StudentDesk.of(context);
    // At laptop width the bid is made in a dialog, and nothing is called a sheet.
    final bool laptop = isDesktopWidth(context);
    final String jumpWords = 'Jump ahead ${demoJump.inDays} days';
    void jump() {
      playHaptic(ref, Haptic.medium);
      ref.read(demoClockOffsetProvider.notifier).jumpAhead();
    }

    return _Group(
      label: 'Demo controls',
      dividers: true,
      note: 'For showing LCM in class. None of these is saved: closing LCM puts them all back.',
      children: <Widget>[
        _PickRow(
          key: const Key('settings-demo-connection'),
          icon: AppIcons.connection,
          title: 'Connection',
          value: connection.label,
          onTap: onChooseConnection,
        ),
        _SettingRow(
          key: const Key('settings-demo-clock'),
          icon: AppIcons.clockJump,
          title: 'Clock',
          // Of the jump only: a time of day is shown in its own row below (round 4, 2026-12-21).
          detail: jumped == Duration.zero
              ? 'Today. Jump ahead to see what happens after 30\u00A0days: deleted listings leave bookmarks and '
                  'Looking For posts\u00A0end.'
              : '${jumped.inDays} days ahead. Close LCM to come back to today.',
          // In the laptop's frame: a button at the end of the row's line, as wide as its words.
          trailing: desk ? DeskButton(key: const Key('settings-demo-jump'), label: jumpWords, onTap: jump) : null,
          below: desk
              ? null
              : Padding(
                  // In line with the row's title, after the icon tile and its gap.
                  padding: const EdgeInsets.only(top: AppSpace.s4, left: AppCards.settingsIconTile + AppSpace.s12),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: _TextButton(key: const Key('settings-demo-jump'), label: jumpWords, onTap: jump),
                  ),
                ),
        ),
        // The practice clock's day and time, running; the practice copy's meals happen at scripted times of day.
        _ClockTicks(
          builder: (BuildContext context) => _PickRow(
            key: const Key('settings-demo-time'),
            icon: AppIcons.clock,
            title: 'Time of day',
            value: practiceClockWords(ref.read(demoClockProvider)()),
            onTap: onChooseTime,
          ),
        ),
        _SwitchRow(
          key: const Key('settings-demo-rival'),
          icon: AppIcons.bids,
          title: 'Rival bidder',
          detail: laptop
              ? 'A made-up student bids ${rivalBidDelay.inSeconds} seconds after you press Place bid, so a bid made '
                  'at the old price is refused.'
              : 'A made-up student bids ${rivalBidDelay.inSeconds} seconds after you open a bid sheet, so a bid '
                  'made at the old price is refused.',
          value: rival,
          onChanged: (bool on) {
            playHaptic(ref, Haptic.selection);
            ref.read(rivalBidderProvider.notifier).set(on: on);
          },
        ),
        _SwitchRow(
          key: const Key('settings-demo-simulated'),
          icon: AppIcons.demoPerson,
          title: 'Simulated students',
          detail: 'The demo sellers and service owners answer your messages ${simulatedReplyDelay.inSeconds} '
              'seconds later, one bookmarks what you post ${simulatedInterestDelay.inSeconds} seconds later, one '
              'bids on an auction you post ${simulatedBidDelay.inSeconds} seconds later, and one claims your '
              'Looking For request ${simulatedClaimDelay.inSeconds} seconds later.',
          value: simulated,
          onChanged: (bool on) {
            playHaptic(ref, Haptic.selection);
            ref.read(simulatedStudentsProvider.notifier).set(on: on);
          },
        ),
      ],
    );
  }
}

/// A word that acts as a button, in link blue, with a 44-point tap area ("Jump ahead 31 days").
class _TextButton extends StatelessWidget {
  const _TextButton({required this.label, required this.onTap, super.key});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget, minWidth: AppMetrics.minTapTarget),
          child: Align(
            alignment: Alignment.centerLeft,
            widthFactor: 1,
            child: Text(label, style: AppType.subheadStrong.copyWith(color: AppColors.brandBlueBright)),
          ),
        ),
      ),
    );
  }
}

/// The sheet of demo connections: one row per choice, with what it does, and a tick on the chosen one.
class _ConnectionSheet extends StatelessWidget {
  const _ConnectionSheet({required this.current, required this.onChoose});

  final DemoConnection current;
  final ValueChanged<DemoConnection> onChoose;

  static const String sentence = 'This practice copy has no server, so this stands in for the network. Every post, '
      'edit, delete, bid and message goes through it.';

  /// The phone sheet's panel height: the title, [sentence] and every choice, added up the way they are laid out
  /// below, ending with the sheet's 24-point bottom margin under the last choice (sheet_measure.dart).
  static double fittedHeight(BuildContext context, DemoConnection current) {
    final SheetMeasure m = SheetMeasure(context);
    double choices = 0;
    for (final DemoConnection c in DemoConnection.values) {
      // The chosen row keeps room for its tick at the end of the line.
      final double width = m.width - (c == current ? AppSpace.s20 : 0);
      final double words = AppSpace.s8 +
          m.text(c.label, c == current ? AppType.subheadStrong : AppType.subhead, width: width) +
          m.text(c.detail, AppType.footnote, width: width) +
          AppSpace.s8;
      choices += math.max(AppCards.formRow, words);
    }
    final double content = AppSpace.s20 +
        AppSpace.s16 +
        m.text('Demo connection', AppType.title3) +
        AppSpace.s4 +
        m.text(sentence, AppType.footnote) +
        AppSpace.s16 +
        choices +
        AppSpace.s24;
    return m.fittedHeight(content);
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: _choicesPadding(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Padding(
            padding: _choicesHeadPadding(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Semantics(header: true, child: const Text('Demo connection', style: AppType.title3)),
                const SizedBox(height: AppSpace.s4),
                const Text(
                  _ConnectionSheet.sentence,
                  style: AppType.footnote,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.s16),
          for (final DemoConnection connection in DemoConnection.values)
            _ChoiceRow(
              key: Key('connection-${connection.name}'),
              label: '${connection.label}. ${connection.detail}',
              chosen: connection == current,
              minHeight: AppCards.formRow,
              onTap: () => onChoose(connection),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(connection.label, style: connection == current ? AppType.subheadStrong : AppType.subhead),
                    Text(connection.detail, style: AppType.footnote),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The margin inside a sheet of choices: under the drag handle on a phone (the top 20 points of a sheet hold it); a
/// laptop's dialog has no handle, only its own margin, less the room each choice keeps for its tint.
EdgeInsets _choicesPadding(BuildContext context) => DashDesktop.of(context)
    ? const EdgeInsets.all(AppDesk.dialogPadding - _ChoiceRow.deskInset)
    : const EdgeInsets.fromLTRB(AppSpace.s24, AppSpace.s20 + AppSpace.s16, AppSpace.s24, AppSpace.s24);

/// What stands over the choices in a sheet (its title and sentence): in a laptop's dialog it is set in as far as the
/// choices' words are.
EdgeInsets _choicesHeadPadding(BuildContext context) =>
    DashDesktop.of(context) ? const EdgeInsets.symmetric(horizontal: _ChoiceRow.deskInset) : EdgeInsets.zero;

/// One choice in a sheet (a pickup spot, a demo connection): its words, and a tick when it is the one in force. In a
/// laptop's dialog it is made for a mouse and a keyboard: it tints under the mouse, Tab reaches it, and Enter or
/// Space chooses it.
class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({
    required this.label,
    required this.chosen,
    required this.minHeight,
    required this.onTap,
    required this.child,
    super.key,
  });

  /// What a screen reader says.
  final String label;
  final bool chosen;
  final double minHeight;
  final VoidCallback onTap;
  final Widget child;

  /// In a dialog each choice has this much room each side of its words, for the tint under the mouse.
  static const double deskInset = AppSpace.s12;

  @override
  Widget build(BuildContext context) {
    final Widget row = ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Row(
        children: <Widget>[
          Expanded(child: child),
          if (chosen) const Icon(AppIcons.tick, size: AppSpace.s20, color: AppColors.brandBlueBright),
        ],
      ),
    );
    if (DashDesktop.of(context)) {
      return DeskPressable(
        onTap: onTap,
        semantics: label,
        selected: chosen,
        ringRadius: AppRadius.thumb,
        builder: (BuildContext context, DeskStates s) => Container(
          padding: const EdgeInsets.symmetric(horizontal: deskInset),
          decoration: ShapeDecoration(
            color: s.pressed ? AppColors.surfaceSunken : (s.hovered ? AppColors.rowHover : AppColors.transparent),
            shape: const RoundedSuperellipseBorder(
              borderRadius: BorderRadius.all(Radius.circular(AppRadius.thumb)),
            ),
          ),
          child: row,
        ),
      );
    }
    return Semantics(
      button: true,
      selected: chosen,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: row),
    );
  }
}

/// One quick choice of Time of day, as the dish picker's rows: its words on the panel, tinted while pressed (and under
/// the mouse in a laptop's dialog).
class _PressRow extends StatelessWidget {
  const _PressRow({required this.label, required this.onTap, super.key});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool mouse = DashDesktop.of(context);
    return DeskPressable(
      onTap: onTap,
      semantics: label,
      ringInside: true,
      ringRadius: 0,
      builder: (BuildContext context, DeskStates s) => Container(
        constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
        color: s.pressed ? AppColors.surfaceSunken : (mouse && s.hovered ? AppColors.rowHover : null),
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s8),
        alignment: Alignment.centerLeft,
        child: Text(label, style: AppType.subhead),
      ),
    );
  }
}

/// The small grey tile every Settings icon sits in: 32 x 32, radius 9, one colour for all (spec 4.12).
class _IconTile extends StatelessWidget {
  const _IconTile(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: AppCards.settingsIconTile,
      child: DecoratedBox(
        decoration: const ShapeDecoration(
          color: AppColors.surfaceSunken,
          shape: RoundedSuperellipseBorder(
            borderRadius: BorderRadius.all(Radius.circular(AppCards.settingsIconTileRadius)),
          ),
        ),
        child: Icon(icon, size: AppSpace.s20, color: AppColors.inkSecondary),
      ),
    );
  }
}

/// A plain row: the icon tile, a title, an optional line of detail under it, an optional [trailing] widget on
/// the right, and an optional [below] widget across the row's full width (the Glass style picker).
class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.icon,
    required this.title,
    this.detail,
    this.trailing,
    this.below,
    this.inPressable = false,
    this.trailingGivesWay = false,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? detail;
  final Widget? trailing;
  final Widget? below;

  /// True lets [trailing] shrink (its words end with "…") rather than push past the row's edge: a choice's value.
  final bool trailingGivesWay;

  /// True for a row that is the inside of a row that can be pressed in the laptop's frame (a switch, a choice): that
  /// one brings the side margins and the least height itself.
  final bool inPressable;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: inPressable ? 0 : AppCards.formRow),
      child: Padding(
        // On the phone the panel around the rows has the side margins. In the laptop's frame each row brings its
        // own, so a row that tints under the mouse is tinted to the box's edges.
        padding: inPressable
            ? EdgeInsets.zero
            : EdgeInsets.symmetric(vertical: AppSpace.s12, horizontal: StudentDesk.of(context) ? AppSpace.s16 : 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
                _IconTile(icon),
                const SizedBox(width: AppSpace.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      // In the laptop's frame the words are set a size smaller, as on its other pages, and a sentence
                      // keeps its last two words together, so none ends with a word alone on a line.
                      Text(title, style: StudentDesk.of(context) ? AppType.subhead : AppType.body),
                      if (detail != null) ...<Widget>[
                        const SizedBox(height: AppSpace.s2),
                        Text(StudentDesk.of(context) ? keepLastTwo(detail!) : detail!, style: AppType.footnote),
                      ],
                    ],
                  ),
                ),
                if (trailing != null) ...<Widget>[
                  const SizedBox(width: AppSpace.s12),
                  // A choice's words give way at a large text size (Time of day's "Sun 12:10 PM" at 200 %): never
                  // more than half the row. A switch or a picker keeps its own width.
                  if (trailingGivesWay)
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.4),
                      child: trailing,
                    )
                  else
                    trailing!,
                ],
              ],
            ),
            ?below,
          ],
        ),
      ),
    );
  }
}

/// A row with a switch. The WHOLE row is the tap area (spec 4.12), and a screen reader reads it as one switch.
class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
    this.detail,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? detail;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final Widget toggle = ExcludeSemantics(
      child: CupertinoSwitch(value: value, activeTrackColor: AppColors.brandBlueBright, onChanged: onChanged),
    );
    // In the laptop's frame: the same one target, tinting under the mouse, with Tab, Enter and Space.
    if (StudentDesk.of(context)) {
      return MergeSemantics(
        child: Semantics(
          toggled: value,
          child: DeskGroupRow(
            onTap: () => onChanged(!value),
            semantics: detail == null ? title : '$title. $detail',
            child: _SettingRow(icon: icon, title: title, detail: detail, trailing: toggle, inPressable: true),
          ),
        ),
      );
    }
    return MergeSemantics(
      child: Semantics(
        toggled: value,
        label: title,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onChanged(!value),
          child: _SettingRow(icon: icon, title: title, detail: detail, trailing: toggle),
        ),
      ),
    );
  }
}

/// A row that opens a choice: the current value on the right, then a chevron.
class _PickRow extends StatelessWidget {
  const _PickRow({required this.icon, required this.title, required this.value, required this.onTap, super.key});

  final IconData icon;
  final String title;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Widget now = Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Flexible(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppType.subheadStrong.copyWith(color: AppColors.brandBlueBright),
          ),
        ),
        const Icon(AppIcons.chevron, size: AppSpace.s20, color: AppColors.inkTertiary),
      ],
    );
    // In the laptop's frame: the same one target, tinting under the mouse, with Tab, Enter and Space.
    if (StudentDesk.of(context)) {
      return DeskGroupRow(
        onTap: onTap,
        semantics: '$title, $value',
        child: _SettingRow(icon: icon, title: title, trailing: now, inPressable: true, trailingGivesWay: true),
      );
    }
    return Semantics(
      button: true,
      label: '$title, $value',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: _SettingRow(icon: icon, title: title, trailing: now, trailingGivesWay: true),
      ),
    );
  }
}

/// The sheet of pickup spots: a title, a sentence, then one row per spot with a tick on the chosen one.
/// Nothing on it is glass (it sits ON glass, spec 3.4).
class _PickupSpotSheet extends StatelessWidget {
  const _PickupSpotSheet({required this.current, required this.onChoose});

  final String? current;
  final ValueChanged<String> onChoose;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: _choicesPadding(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Padding(
            padding: _choicesHeadPadding(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Semantics(header: true, child: const Text('Usual pickup spot', style: AppType.title3)),
                const SizedBox(height: AppSpace.s4),
                Text(
                  'Public spots near campus. Buyers and sellers meet here; nobody shares a home address.',
                  style: AppType.footnote,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.s16),
          for (final String spot in pickupSpots)
            _ChoiceRow(
              key: Key('pickup-$spot'),
              label: spot,
              chosen: spot == current,
              minHeight: AppCards.sortRow,
              onTap: () => onChoose(spot),
              child: Text(spot, style: spot == current ? AppType.subheadStrong : AppType.subhead),
            ),
        ],
      ),
    );
  }
}


// ─── Time of day (Demo controls) ──────────────────────────────────────────────────────────────────────────────

/// "Sun 12:10 PM": the practice clock's day and time on the college's clock (short, so it fits beside its title on a
/// 375-wide phone).
String practiceClockWords(DateTime now) {
  final CollegeWall wall = collegeWall(now);
  final String day = mealWeekday(MealDay(wall.year, wall.month, wall.day)).substring(0, 3);
  return '$day ${mealClock(now)}';
}

/// One quick choice of Time of day: the time on the college's clock and what the practice copy's meals show then
/// (app-lane where-to-look: the scripted asks and trades). [mealDay] true lands on a day that has both meals (see
/// [practiceChoiceDay]); false is the Saturday choice.
typedef PracticeTimeChoice = ({String what, bool mealDay, int hour, int minute});

const List<PracticeTimeChoice> practiceTimeChoices = <PracticeTimeChoice>[
  (what: '11:00 AM, before lunch trades', mealDay: true, hour: 11, minute: 0),
  (what: '12:10 PM, lunch: free, trade and wanted', mealDay: true, hour: 12, minute: 10),
  (what: '12:55 PM, after a trade is taken', mealDay: true, hour: 12, minute: 55),
  (what: '5:35 PM, dinner: a free meal', mealDay: true, hour: 17, minute: 35),
  (what: '6:15 PM, dinner: a trade', mealDay: true, hour: 18, minute: 15),
  (what: 'no meals', mealDay: false, hour: 12, minute: 0),
];

const List<String> _weekdayNames = <String>[
  'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday', //
];

/// The days with both meals: Sunday to Thursday.
const Set<int> practiceMealDays = <int>{
  DateTime.sunday, DateTime.monday, DateTime.tuesday, DateTime.wednesday, DateTime.thursday, //
};

/// The moment a quick choice sets the practice clock to: the most recent moment at or before the [base] clock (the real
/// time plus any jumps, never a time chosen before) that fits it. A meal-day choice lands on the last day with both
/// meals (Sunday to Thursday) on which its time is not after [base]; the no-meals choice on the last Saturday, midday.
/// So a choice never moves the clock forward (2026-12-21: a Sunday choice made on a Monday moved it six days ahead,
/// and every auction on Home read "Ended"), never lands more than 7 days back, and lands on the same moment whatever
/// was chosen before.
DateTime practiceChoiceMoment(DateTime base, PracticeTimeChoice choice) => practiceMomentBefore(
      base,
      weekdays: choice.mealDay ? practiceMealDays : const <int>{DateTime.saturday},
      hour: choice.hour,
      minute: choice.minute,
    );

/// The weekday a quick choice lands on, seen from the [base] clock.
int practiceChoiceDay(DateTime base, PracticeTimeChoice choice) =>
    collegeWall(practiceChoiceMoment(base, choice)).weekday;

/// "Monday 12:10 PM, lunch: free, trade and wanted", "Saturday, no meals": a quick choice's words, naming the day it
/// lands on.
String practiceChoiceWords(DateTime base, PracticeTimeChoice choice) =>
    '${_weekdayNames[practiceChoiceDay(base, choice) - 1]}${choice.mealDay ? ' ' : ', '}${choice.what}';

/// The most recent moment at or before [base] that falls on one of [weekdays] at [hour]:[minute] on the college's
/// clock. It is never more than 7 days back.
DateTime practiceMomentBefore(DateTime base, {required Set<int> weekdays, required int hour, required int minute}) {
  final CollegeWall wall = collegeWall(base);
  for (int back = 0; back <= 7; back++) {
    // A calendar day counted on a UTC holder, so a change of the clocks never skips or repeats a day.
    final DateTime date = DateTime.utc(wall.year, wall.month, wall.day).subtract(Duration(days: back));
    if (!weekdays.contains(date.weekday)) continue;
    final DateTime moment = collegeInstant(date.year, date.month, date.day, hour, minute);
    if (!moment.isAfter(base)) return moment;
  }
  throw StateError('No such weekday in the last 7 days');
}

/// What the Time of day sheet answers: a moment, or null for "Back to the real time".
class _TimeChoice {
  const _TimeChoice(this.moment);

  final DateTime? moment;
}

/// Rebuilds its row each minute, so the practice clock shown keeps running.
class _ClockTicks extends StatefulWidget {
  const _ClockTicks({required this.builder});

  final WidgetBuilder builder;

  @override
  State<_ClockTicks> createState() => _ClockTicksState();
}

class _ClockTicksState extends State<_ClockTicks> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context);
}

/// The Time of day sheet (a dialog on a laptop): quick choices that say what they show, a weekday and a time of the
/// student's own in 5-minute steps, and "Back to the real time".
class _TimeOfDaySheet extends StatefulWidget {
  const _TimeOfDaySheet({required this.now, required this.base, required this.moved, required this.onChoose});

  /// The practice clock now: the free pick starts at its day and time.
  final DateTime now;

  /// The base clock (the real time plus any jumps): every choice lands at or before it.
  final DateTime base;
  final bool moved;
  final ValueChanged<DateTime?> onChoose;

  static const String sentence = 'Meals happen at set times, New York time. A choice goes back to the last time the '
      'clock read that, so nothing else on LCM ends early. The clock runs on from there, and your own meals, asks '
      'and trades of the day are cleared.';

  @override
  State<_TimeOfDaySheet> createState() => _TimeOfDaySheetState();
}

class _TimeOfDaySheetState extends State<_TimeOfDaySheet> {
  final ScrollController _scroll = ScrollController();

  /// While a step button is held: it repeats.
  Timer? _repeat;

  @override
  void dispose() {
    _repeat?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  late int _weekday = collegeWall(widget.now).weekday;

  /// Minutes after midnight, in 5-minute steps.
  late int _minutes = (collegeWall(widget.now).hour * 60 + collegeWall(widget.now).minute) ~/ 5 * 5;

  static const List<String> _days = <String>['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  String get _timeWords {
    final int hour = _minutes ~/ 60;
    final int minute = _minutes % 60;
    return '${hour % 12 == 0 ? 12 : hour % 12}:${minute.toString().padLeft(2, '0')}\u00A0${hour < 12 ? 'AM' : 'PM'}';
  }

  void _step(int by) => setState(() => _minutes = (_minutes + by) % (24 * 60));

  /// One quiet step button: "-1 h", "-5 min", "+5 min", "+1 h". A tap steps once; held, it repeats.
  Widget _stepButton(String key, String words, String spoken, int by) => Semantics(
        button: true,
        label: spoken,
        excludeSemantics: true,
        child: GestureDetector(
          key: Key(key),
          behavior: HitTestBehavior.opaque,
          onTap: () => _step(by),
          onLongPressStart: (_) {
            _step(by);
            _repeat?.cancel();
            _repeat = Timer.periodic(const Duration(milliseconds: 150), (_) => _step(by));
          },
          onLongPressEnd: (_) => _repeat?.cancel(),
          onLongPressCancel: () => _repeat?.cancel(),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: AppMetrics.minTapTarget, minHeight: AppMetrics.minTapTarget),
            child: Center(
              widthFactor: 1,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
                child: Text(words, style: AppType.subheadStrong.copyWith(color: AppColors.brandBlueBright)),
              ),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final EdgeInsets outer = _choicesPadding(context);
    // The quick choices and the day-and-time picker scroll, with their scrollbar showing, between the title and a foot
    // that is always in sight: "Set ..." and "Back to the real time" (2026-12-21: at 1024 by 640 and on a phone both
    // were below the edge).
    return Padding(
      padding: outer,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Padding(
            padding: _choicesHeadPadding(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Semantics(header: true, child: const Text('Time of day', style: AppType.title3)),
                const SizedBox(height: AppSpace.s4),
                const Text(_TimeOfDaySheet.sentence, style: AppType.footnote),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.s8),
          Flexible(
            child: RawScrollbar(
              controller: _scroll,
              thumbVisibility: true,
              thumbColor: AppColors.inkTertiary,
              radius: const Radius.circular(AppSpace.s4),
              child: FadeWhenMore(
                controller: _scroll,
                child: SingleChildScrollView(
                  key: const Key('demo-time-scroll'),
                  controller: _scroll,
                  // A gutter at the right for the scrollbar, so it is never drawn on the words (round 4 R2), and room
                  // at the foot for the fade.
                  padding: const EdgeInsets.only(right: AppSpace.s12, bottom: AppSpace.s16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      // The quick choices as the dish picker's rows: on a light panel, a hairline between rows,
                      // tinted while pressed (round 4 R2).
                      ClipRSuperellipse(
                        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.panel)),
                        child: ColoredBox(
                          color: AppColors.canvas,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              for (int i = 0; i < practiceTimeChoices.length; i++) ...<Widget>[
                                if (i > 0)
                                  const Padding(
                                    padding: EdgeInsets.only(left: AppSpace.s16),
                                    child: SizedBox(height: 1, child: ColoredBox(color: AppColors.separator)),
                                  ),
                                _PressRow(
                                  key: Key('demo-time-$i'),
                                  label: practiceChoiceWords(widget.base, practiceTimeChoices[i]),
                                  onTap: () =>
                                      widget.onChoose(practiceChoiceMoment(widget.base, practiceTimeChoices[i])),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpace.s12),
                      Padding(
                        padding: _choicesHeadPadding(context),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            const Text('Or pick a day and a time', style: AppType.subheadStrong),
                            const SizedBox(height: AppSpace.s8),
                            // One line in a laptop's dialog, four and three on a phone.
                            EvenChipRow(
                              labels: _days,
                              chips: <Widget>[
                                for (int d = 1; d <= 7; d++)
                                  InsetChip(
                                    key: Key('demo-time-day-$d'),
                                    label: _days[d - 1],
                                    selected: _weekday == d,
                                    oneOf: true,
                                    dense: true,
                                    stretch: true,
                                    onTap: () => setState(() => _weekday = d),
                                  ),
                              ],
                            ),
                            const SizedBox(height: AppSpace.s4),
                            // The time with its four steps grouped beside it, by the hour and by 5 minutes.
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              alignment: WrapAlignment.center,
                              children: <Widget>[
                                _stepButton('demo-time-hour-earlier', '-1 h', 'An hour earlier', -60),
                                _stepButton('demo-time-earlier', '-5 min', '5 minutes earlier', -5),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8),
                                  child: Text(_timeWords, key: const Key('demo-time-shown'), style: AppType.title3),
                                ),
                                _stepButton('demo-time-later', '+5 min', '5 minutes later', 5),
                                _stepButton('demo-time-hour-later', '+1 h', 'An hour later', 60),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpace.s12),
          Padding(
            padding: _choicesHeadPadding(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                MainButton(
                  key: const Key('demo-time-set'),
                  label: 'Set ${_days[_weekday - 1]} $_timeWords',
                  height: 48,
                  onPressed: () => widget.onChoose(
                    practiceMomentBefore(
                      widget.base,
                      weekdays: <int>{_weekday},
                      hour: _minutes ~/ 60,
                      minute: _minutes % 60,
                    ),
                  ),
                ),
                Center(
                  child: _TextButton(
                    key: const Key('demo-time-real'),
                    label: 'Back to the real time',
                    onTap: () => widget.onChoose(null),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
