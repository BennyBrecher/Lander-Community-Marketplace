// Which of the dashboards' TWO LAYOUTS is on the screen, for the small pieces both are built from.
//
// - PHONE (the default): a pushed page, cards one under the other, sheets that slide up from the bottom.
// - DESKTOP (a laptop or desktop browser, from [AppDesk.from] points wide): a console with a rail down the left,
//   panels and tables, and dialogs in the middle of the window (dashboard_desktop_parts.dart).
//
// The data, the words, the confirmations and what each action does are the same in both: only the drawing differs.
// So a shared piece (a card, a fact, a button, a box to type in: dashboard_parts.dart) asks [DashDesktop.of] which
// layout it is in, and draws itself for a thumb or for a mouse. The desktop layout puts ONE [DashDesktop] around
// itself, and around each dialog it opens; everything inside follows.
import 'package:flutter/widgets.dart';

import '../../theme/app_tokens.dart';

/// True when a window this wide gets the desktop layout.
bool isDesktopWidth(BuildContext context) => MediaQuery.sizeOf(context).width >= AppDesk.from;

/// Marks everything inside it as part of the desktop layout.
class DashDesktop extends InheritedWidget {
  const DashDesktop({required super.child, super.key});

  /// True inside the desktop layout. For use while building: the widget is built again if it moves between layouts.
  static bool of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<DashDesktop>() != null;

  /// The same answer for code that runs later (after a button was pressed, after an answer arrived), where a
  /// widget must not sign up for rebuilds.
  static bool at(BuildContext context) => context.getInheritedWidgetOfExactType<DashDesktop>() != null;

  @override
  bool updateShouldNotify(DashDesktop oldWidget) => false;
}
