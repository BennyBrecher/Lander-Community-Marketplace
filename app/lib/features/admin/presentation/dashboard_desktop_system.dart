// The desktop layout's pages about the system itself: Health, AWS, and the demo college.
//
// Each is a grid of PANELS: three columns in a wide window, two in a narrower one, every panel with its own facts
// and its own actions. The panels are the phone's cards themselves (dashboard_system.dart, dashboard_demo_log.dart),
// drawing themselves for a mouse, so a fact or an action cannot be on one layout and missing from the other.
// What a page adds is only where things sit: its header, with the section's own button at the right.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/demo/demo_clock.dart';
import '../../../core/theme/app_tokens.dart';
import '../data/admin_models.dart';
import '../data/admin_providers.dart';
import 'dashboard_demo_log.dart';
import 'dashboard_matching.dart';
import '../data/admin_words.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/dashboard/dashboard_parts.dart';
import 'dashboard_screen.dart';
import 'dashboard_system.dart';

/// How many columns of panels fit: three from about a 1280-point window up, two below.
int deskPanelColumns(double width) => width >= 940 ? 3 : 2;

/// The panels of a page, dealt into as many columns as its width has room for.
class DeskPanels extends StatelessWidget {
  const DeskPanels({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (BuildContext context, BoxConstraints box) =>
        DeskMasonry(columns: deskPanelColumns(box.maxWidth), children: children),
  );
}

/// One panel alone on a page, at a width its rows read well at, against the page's left edge.
class DeskLonePanel extends StatelessWidget {
  const DeskLonePanel({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topLeft,
    child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: child),
  );
}

// ─── Health ───────────────────────────────────────────────────────────────────────────────────────────────────────

class DeskHealthPage extends ConsumerStatefulWidget {
  const DeskHealthPage({super.key});

  @override
  ConsumerState<DeskHealthPage> createState() => _DeskHealthPageState();
}

class _DeskHealthPageState extends HealthCore<DeskHealthPage> {
  @override
  Widget build(BuildContext context) {
    final DateTime now = ref.read(demoClockProvider)();
    final SystemHealth? health = answer?.valueOrNull;
    return DeskPage(
      title: DashSection.health.label,
      sentence: 'Whether the server, its database, the sign-in server, the certificate and matching are well.',
      actions: <Widget>[
        // Offered once there is a reading, as on the phone; until then the panel below says what is happening.
        if (health != null)
          DeskButton(
            key: const Key('dash-health-refresh'),
            label: 'Check again',
            icon: AppIcons.retry,
            onTap: () => unawaited(reload()),
          ),
      ],
      child: KeyedSubtree(
        key: const Key('dash-health'),
        // Matching reads its own answer, so its panel stands beside Health's whether or not Health's has arrived.
        // (Its key keeps the one panel, and its reading, while the panels before it change.)
        child: health == null
            ? _WithMatching(
                panels: <Widget>[DeskPanel(children: rowsWhenLoaded('dash-health', (_) => const <Widget>[]))],
              )
            // The same eight facts as the phone's one card, in the same order, a group to a panel.
            // Each panel's title carries its state as a chip, so the page reads at a glance: the chip says in a word
            // what the panel's first row says in full.
            : _WithMatching(
                panels: <Widget>[
                  DeskPanel(
                    title: 'Server',
                    trailing: DashChip(
                      freshnessWords(buildFreshness(health)),
                      tone: switch (buildFreshness(health)) {
                        BuildFreshness.upToDate => DashTone.good,
                        BuildFreshness.newerOnGitHub => DashTone.waiting,
                        BuildFreshness.unknown => DashTone.quiet,
                      },
                    ),
                    children: healthServerFacts(health, now),
                  ),
                  DeskPanel(
                    title: 'Database',
                    trailing: _answering(health.databaseOk),
                    children: healthDatabaseFacts(health),
                  ),
                  DeskPanel(
                    title: 'Sign-in and HTTPS',
                    trailing: _answering(health.keycloakOk),
                    children: healthSignInFacts(health, now),
                  ),
                ],
              ),
      ),
    );
  }
}

/// The Matching panel's place among the Health page's panels.
const ValueKey<String> _matchingPanel = ValueKey<String>('health-matching-panel');

/// The Health page's [panels] and the Matching panel. In two columns it is one more panel among them; from three
/// columns up it has the row under them to itself, as wide as the page (2026-12-17: in a third of the row its table
/// wrapped, with two thirds of the room empty beside it).
class _WithMatching extends StatelessWidget {
  const _WithMatching({required this.panels});

  final List<Widget> panels;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (BuildContext context, BoxConstraints box) {
      if (deskPanelColumns(box.maxWidth) < 3) {
        return DeskPanels(children: <Widget>[...panels, const MatchingCard(key: _matchingPanel)]);
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          DeskPanels(children: panels),
          const SizedBox(height: AppSpace.s16),
          const MatchingCard(key: _matchingPanel),
        ],
      );
    },
  );
}

/// "Answering" in green or "Not answering" in red: the words the fact rows use, as a chip.
Widget _answering(bool ok) => DashChip(ok ? 'Answering' : 'Not answering', tone: ok ? DashTone.good : DashTone.bad);

// ─── AWS ──────────────────────────────────────────────────────────────────────────────────────────────────────────

class DeskAwsPage extends ConsumerWidget {
  const DeskAwsPage({required this.awsOff, super.key});

  /// True on a server with no AWS settings: one calm panel then stands in for the seven.
  final bool awsOff;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The page's cards are the phone section's own list, so the two can never differ.
    final List<Widget> cards = DashSection.aws.cards(awsOff: awsOff);
    final bool read = ref.watch(cloudOverviewProvider)?.valueOrNull?.database != null;
    return DeskPage(
      title: DashSection.aws.label,
      sentence: "What Amazon's cloud reports about the parts LCM runs on. One reading fills every panel.",
      actions: <Widget>[
        // "Refresh" reads ALL of AWS again, so here it is the page's button. (On the phone it sits in the database
        // card, under the same key, and is offered once that card has a reading.)
        if (read && !awsOff)
          DeskButton(
            key: const Key('dash-database-refresh'),
            label: 'Refresh',
            icon: AppIcons.retry,
            onTap: () => unawaited(ref.read(cloudOverviewProvider.notifier).load(refresh: true)),
          ),
      ],
      child: awsOff ? DeskLonePanel(child: cards.single) : DeskPanels(children: cards),
    );
  }
}

// ─── The demo college ─────────────────────────────────────────────────────────────────────────────────────────────

class DeskDemoPage extends StatelessWidget {
  const DeskDemoPage({super.key});

  @override
  Widget build(BuildContext context) => DeskPage(
    title: DashSection.demo.label,
    sentence: 'Load it, browse it as a student would see it, and clear it again.',
    child: const DeskLonePanel(child: DemoCollegeCard()),
  );
}
