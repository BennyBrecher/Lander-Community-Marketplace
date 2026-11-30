// The Settings page (slides in over the tabs). Spec 4.12.
//
// Six groups of white panels on the pale page: APPEARANCE (the Glass style: Liquid, Frosted, Solid),
// NOTIFICATIONS (one switch per kind LCM sends in the app: messages, bookmarks on my posts, service approvals; saved
// on the phone), MARKETPLACE (the usual pickup spot), FEEL (haptics), DEMO CONTROLS (demo build only: the pretend
// connection, the clock jump, the rival bidder, the simulated students) and ABOUT LCM (the version, the course and
// team, and that the content is demo data).
//
// DEMO CONTROLS exist because there is no backend yet: they let a class demo show what the SRS asks for when a
// connection fails or a network filter blocks LCM (SRS 4.4, 6.2), when 30 days pass for a deleted listing (SRS 3.2),
// when two students bid at once (SRS 6.2), and when another student answers a message or bookmarks your post (SRS
// 3.5, 3.3). None is saved: closing LCM puts all four back.
//
// Every icon sits in the same small grey tile, in one colour. A switch row is ONE tap area: tapping anywhere on
// the row flips it.
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_info.dart';
import '../../../core/demo/demo_clock.dart';
import '../../../core/demo/demo_network.dart';
import '../../../core/demo/demo_simulation.dart';
import '../../../core/glass/lcm_glass.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/grouped_panel.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/pushed_page.dart';
import '../../listings/data/listings_providers.dart';
import '../../listings/data/pickup_spots.dart';
import '../data/notification_settings.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _choosePickupSpot(BuildContext context, WidgetRef ref) async {
    final String? chosen = await showLcmGlassSheet<String>(
      context: context,
      halfHeight: 0.5,
      builder: (BuildContext sheetContext) => _PickupSpotSheet(
        current: ref.read(usualPickupSpotProvider),
        onChoose: (String spot) => Navigator.of(sheetContext).pop(spot),
      ),
    );
    if (chosen == null) return;
    playHaptic(ref, Haptic.selection);
    ref.read(usualPickupSpotProvider.notifier).choose(chosen);
  }

  Future<void> _chooseConnection(BuildContext context, WidgetRef ref) async {
    final DemoConnection? chosen = await showLcmGlassSheet<DemoConnection>(
      context: context,
      halfHeight: 0.5,
      builder: (BuildContext sheetContext) => _ConnectionSheet(
        current: ref.read(demoConnectionProvider),
        onChoose: (DemoConnection connection) => Navigator.of(sheetContext).pop(connection),
      ),
    );
    if (chosen == null) return;
    playHaptic(ref, Haptic.selection);
    ref.read(demoConnectionProvider.notifier).choose(chosen);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool locked = ref.watch(glassLockedToSolidProvider);
    final String? pickup = ref.watch(usualPickupSpotProvider);
    final bool haptics = ref.watch(hapticsEnabledProvider);

    return PushedPage(
      title: 'Settings',
      slivers: <Widget>[
        const SliverPadding(padding: EdgeInsets.only(top: AppSpace.s8)),
        SliverList.list(
          children: <Widget>[
            GroupedPanel(
              label: 'Appearance',
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
              note: locked
                  ? null
                  : 'Liquid bends the page behind the bars, Frosted only blurs it, Solid hides it. The iPhone\'s '
                      'Reduce Transparency and Increase Contrast switches force Solid.',
              children: const <Widget>[
                _SettingRow(
                  icon: AppIcons.appearance,
                  title: 'Glass style',
                  below: Padding(
                    padding: EdgeInsets.only(top: AppSpace.s12, bottom: AppSpace.s4),
                    child: GlassStylePicker(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.groupGap),
            GroupedPanel(
              label: 'Notifications',
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
              dividers: true,
              note: 'In the app: a banner under the header and a count on the bell (and on Chats, for messages). '
                  'Off stops the banner and the count; the bell\'s list still keeps everything. Phone notifications '
                  'arrive with LCM\'s server.',
              children: <Widget>[
                for (final NotificationKind kind in NotificationKind.values)
                  _SwitchRow(
                    key: Key('settings-notify-${kind.name}'),
                    icon: kind.icon,
                    title: kind.label,
                    detail: kind.detail,
                    value: ref.watch(notificationSwitchProvider(kind)),
                    onChanged: (bool on) {
                      playHaptic(ref, Haptic.selection);
                      ref.read(notificationSwitchProvider(kind).notifier).set(on: on);
                    },
                  ),
              ],
            ),
            const SizedBox(height: AppSpace.groupGap),
            // The usual pickup spot belongs to the demo build: a listing on the server has no pickup spot yet (the
            // design's listing table has no column for one), so the server build does not offer a setting for it.
            if (appIsDemo) ...<Widget>[
              GroupedPanel(
                label: 'Marketplace',
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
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
              ),
              const SizedBox(height: AppSpace.groupGap),
            ],
            GroupedPanel(
              label: 'Feel',
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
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
            ),
            if (appIsDemo) ...<Widget>[
              const SizedBox(height: AppSpace.groupGap),
              _DemoControls(onChooseConnection: () => unawaited(_chooseConnection(context, ref))),
            ],
            const SizedBox(height: AppSpace.groupGap),
            GroupedPanel(
              label: 'About LCM',
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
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
                // What this build runs on. The demo build's two rows say what is made up; the server build's row
                // says what is real and what is not connected yet.
                if (appIsDemo) ...<Widget>[
                const _SettingRow(
                  key: Key('settings-demo-data'),
                  icon: AppIcons.demoData,
                  title: 'Demo data',
                  detail: 'The listings, the businesses, the Looking For posts, the ratings and the students who '
                      'answer your chats are made-up demo data.',
                ),
                // The technical side of the demo, kept here and out of the screens people use every day.
                const _SettingRow(
                  key: Key('settings-demo-server'),
                  icon: AppIcons.server,
                  title: 'What the demo leaves out',
                  detail: 'Accounts stay on this phone, with each password kept only as a salted hash, and the '
                      'school email is checked for its shape only; AWS Cognito will handle real sign-in. Posted '
                      'listings, bids, deletions, photos, chats and notifications live in this phone\'s memory until '
                      'LCM is closed, and the other students are simulated. All of it moves to LCM\'s AWS server '
                      'later.',
                ),
                ] else
                  const _SettingRow(
                    key: Key('settings-server'),
                    icon: AppIcons.server,
                    title: "Running on LCM's server",
                    detail: "Sign-in, your profile, listings and chats are real and kept on LCM's server. Services, "
                        'the Bounty Board, bookmarks, the notifications list, photos, bidding and alerts while LCM '
                        'is closed are not connected yet, so this build leaves them out.',
                  ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

/// DEMO CONTROLS: the pretend connection, the clock jump and the rival bidder. Demo build only.
class _DemoControls extends ConsumerWidget {
  const _DemoControls({required this.onChooseConnection});

  final VoidCallback onChooseConnection;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DemoConnection connection = ref.watch(demoConnectionProvider);
    final Duration ahead = ref.watch(demoClockOffsetProvider);
    final bool rival = ref.watch(rivalBidderProvider);
    final bool simulated = ref.watch(simulatedStudentsProvider);
    return GroupedPanel(
      label: 'Demo controls',
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
      dividers: true,
      note: 'For showing LCM in class. None of these is saved: closing LCM puts all four back.',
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
          detail: ahead == Duration.zero
              ? 'Today. Jump ahead to see a deleted listing leave bookmarks after 30 days.'
              : '${ahead.inDays} days ahead. Close LCM to come back to today.',
          below: Padding(
            // In line with the row's title, after the icon tile and its gap.
            padding: const EdgeInsets.only(top: AppSpace.s4, left: AppCards.settingsIconTile + AppSpace.s12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: _TextButton(
                key: const Key('settings-demo-jump'),
                label: 'Jump ahead ${demoJump.inDays} days',
                onTap: () {
                  playHaptic(ref, Haptic.medium);
                  ref.read(demoClockOffsetProvider.notifier).jumpAhead();
                },
              ),
            ),
          ),
        ),
        _SwitchRow(
          key: const Key('settings-demo-rival'),
          icon: AppIcons.bids,
          title: 'Rival bidder',
          detail: 'A made-up student bids ${rivalBidDelay.inSeconds} seconds after you open a bid sheet, so a bid '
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
              'seconds later, one bookmarks what you post ${simulatedInterestDelay.inSeconds} seconds later, and one '
              'claims your Looking For request ${simulatedClaimDelay.inSeconds} seconds later.',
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

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      // The top 20 points of a sheet hold its drag handle.
      padding: const EdgeInsets.fromLTRB(AppSpace.s24, AppSpace.s20 + AppSpace.s16, AppSpace.s24, AppSpace.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Semantics(header: true, child: const Text('Demo connection', style: AppType.title3)),
          const SizedBox(height: AppSpace.s4),
          const Text(
            'LCM has no server yet, so this stands in for the network. Every post, edit, delete, bid and message '
            'goes through it.',
            style: AppType.footnote,
          ),
          const SizedBox(height: AppSpace.s16),
          for (final DemoConnection connection in DemoConnection.values)
            Semantics(
              button: true,
              selected: connection == current,
              label: '${connection.label}. ${connection.detail}',
              excludeSemantics: true,
              child: GestureDetector(
                key: Key('connection-${connection.name}'),
                behavior: HitTestBehavior.opaque,
                onTap: () => onChoose(connection),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: AppCards.formRow),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                connection.label,
                                style: connection == current ? AppType.subheadStrong : AppType.subhead,
                              ),
                              Text(connection.detail, style: AppType.footnote),
                            ],
                          ),
                        ),
                        if (connection == current)
                          const Icon(AppIcons.tick, size: AppSpace.s20, color: AppColors.brandBlueBright),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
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
    super.key,
  });

  final IconData icon;
  final String title;
  final String? detail;
  final Widget? trailing;
  final Widget? below;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppCards.formRow),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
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
                      Text(title, style: AppType.body),
                      if (detail != null) ...<Widget>[
                        const SizedBox(height: AppSpace.s2),
                        Text(detail!, style: AppType.footnote),
                      ],
                    ],
                  ),
                ),
                if (trailing != null) ...<Widget>[const SizedBox(width: AppSpace.s12), trailing!],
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
    return MergeSemantics(
      child: Semantics(
        toggled: value,
        label: title,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onChanged(!value),
          child: _SettingRow(
            icon: icon,
            title: title,
            detail: detail,
            trailing: ExcludeSemantics(
              child: CupertinoSwitch(
                value: value,
                activeTrackColor: AppColors.brandBlueBright,
                onChanged: onChanged,
              ),
            ),
          ),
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
    return Semantics(
      button: true,
      label: '$title, $value',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: _SettingRow(
          icon: icon,
          title: title,
          trailing: Row(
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
          ),
        ),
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
      // The top 20 points of a sheet hold its drag handle.
      padding: const EdgeInsets.fromLTRB(AppSpace.s24, AppSpace.s20 + AppSpace.s16, AppSpace.s24, AppSpace.s24),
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
          const SizedBox(height: AppSpace.s16),
          for (final String spot in pickupSpots)
            Semantics(
              button: true,
              selected: spot == current,
              label: spot,
              excludeSemantics: true,
              child: GestureDetector(
                key: Key('pickup-$spot'),
                behavior: HitTestBehavior.opaque,
                onTap: () => onChoose(spot),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: AppCards.sortRow),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(spot, style: spot == current ? AppType.subheadStrong : AppType.subhead),
                      ),
                      if (spot == current)
                        const Icon(AppIcons.tick, size: AppSpace.s20, color: AppColors.brandBlueBright),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
