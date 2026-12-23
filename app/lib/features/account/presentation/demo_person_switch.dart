// "Demo controls" on the Account page: one button that changes places between the two demo students, Yoni Adler and Noam
// Sternberg, so one presenter can show both sides of a request, a chat or a meal (the owner, 2026-12-23). Practice
// build only: the Account page leaves it out of the server build.
//
// It signs in the way the sign-in page's "Try the demo" sheet does, without going through that page. Everything stays as
// it was: the practice copy keeps every student's posts, chats and notices in memory whoever is signed in.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/grouped_panel.dart';
import '../../../core/widgets/student_desk.dart';
import '../../../core/widgets/toast.dart';
import '../../auth/data/account.dart';
import '../../auth/data/people.dart';
import '../../auth/data/session.dart';
import '../../auth/presentation/demo_accounts_sheet.dart';

/// Under the button.
const String demoSwitchNote = 'Demo only. Everything both of them posted stays.';

/// What the toast says after the switch.
String demoSwitchedWords(String name) => 'You are now $name.';

class DemoPersonSwitch extends ConsumerWidget {
  const DemoPersonSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // From Yoni to Noam; from anyone else to Yoni.
    final Account next = ref.watch(currentAccountProvider)?.id == demoStudentId ? demoOwner : demoStudent;
    final List<Widget> button = <Widget>[
      Padding(
        padding: const EdgeInsets.all(AppSpace.s16),
        child: DeskButton(
          key: const Key('account-demo-switch'),
          label: 'Switch to ${next.displayName}',
          icon: AppIcons.tradeBothWays,
          height: DeskButton.dialogHeight,
          onTap: () => _switchTo(context, ref, next),
        ),
      ),
    ];
    return StudentDesk.of(context)
        ? DeskGroup(label: 'Demo controls', note: demoSwitchNote, children: button)
        : GroupedPanel(label: 'Demo controls', note: demoSwitchNote, padding: EdgeInsets.zero, children: button);
  }

  void _switchTo(BuildContext context, WidgetRef ref, Account next) {
    final GoRouter router = GoRouter.of(context);
    if (!becomeDemoPerson(ref, next.id)) return;
    showLcmToast(
      context,
      message: demoSwitchedWords(next.displayName),
      // In a laptop-width window no page has a tab bar: the toast sits low.
      bottomGap: isDesktopWidth(context) ? toastGapWithoutTabBar : null,
    );
    // Where choosing them on the sheet lands.
    router.go(RoutePaths.home);
  }
}
