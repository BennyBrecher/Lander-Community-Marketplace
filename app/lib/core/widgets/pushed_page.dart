// The frame for a page that slides in OVER the tabs (Account, Settings, and later a listing's own page or the
// post form): a back button top-left, the title in a glass pill, no tab bar. Spec 4.0.
//
// Inside the students' laptop frame (a laptop-width window, beside the rail: core/router/student_frame.dart) the same
// page is drawn as a desk page instead (student_desk.dart): a back control and the title on a bar at the top of the
// room, and the same slivers under it, no wider than [deskWidth] and in the middle. A screen built on PushedPage
// needs no change to be in the frame.
import 'package:flutter/widgets.dart';

import '../glass/glass.dart';
import '../glass/lcm_glass.dart';
import '../router/leave_page.dart';
import '../theme/app_tokens.dart';
import 'browser_edges.dart';
import 'chrome_backing.dart';
import 'dashboard/dashboard_layout.dart';
import 'student_desk.dart';

class PushedPage extends StatelessWidget {
  const PushedPage({
    required this.title,
    required this.slivers,
    this.trailing,
    this.leading,
    this.scheme = GlassScheme.light,
    this.controller,
    this.deskWidth = AppDesk.maxContent,
    this.deskTitle,
    this.deskActions,
    this.deskInset = true,
    this.laptopWidth,
    super.key,
  });

  final String title;

  /// In the students' laptop frame only: the widest the content grows. A page of reading (a list of settings, a
  /// form) passes [AppDesk.readingWidth], or its own.
  final double deskWidth;

  /// In the students' laptop frame only: the title on the bar, when the phone's is shortened to fit its pill.
  final String? deskTitle;

  /// In the students' laptop frame only: what goes at the bar's right end in place of [trailing], drawn for a mouse.
  final List<Widget>? deskActions;

  /// In the students' laptop frame only: false when the slivers are laid out for the laptop and bring no phone
  /// margin of their own (see [StudentDeskPage.inset]).
  final bool deskInset;

  /// Outside the students' frame (an admin's pages), in a window as wide as a laptop's: the widest the content grows,
  /// in the middle under the title, so a phone page is not stretched across the window with its switches far from
  /// their words (2026-12-17). Null: the content runs the window's width, as on a phone.
  final double? laptopWidth;

  /// The page's content, as slivers (see [TabPage.slivers]).
  final List<Widget> slivers;

  /// An optional control at the top right, such as a share button.
  final Widget? trailing;

  /// The control at the top left. Null = the usual back button. A page with nothing to go back to (the admin
  /// dashboard, an admin's only page) puts something else there.
  final Widget? leading;

  final GlassScheme scheme;
  final ScrollController? controller;

  /// Where the header row ends, measured from the top of the screen: 114 on the reference phone.
  static double headerBottom(BuildContext context) => MediaQuery.paddingOf(context).top + AppMetrics.headerHeight;

  @override
  Widget build(BuildContext context) {
    if (StudentDesk.of(context)) {
      final Widget? trailing = this.trailing;
      return StudentDeskPage(
        title: deskTitle ?? title,
        back: true,
        lead: leading,
        actions: deskActions ?? <Widget>[?trailing],
        slivers: slivers,
        maxWidth: deskWidth,
        inset: deskInset,
        scheme: scheme,
        controller: controller,
      );
    }
    final EdgeInsets safe = MediaQuery.paddingOf(context);
    final bool light = scheme == GlassScheme.light;
    final double? most = laptopWidth;
    final double width = MediaQuery.sizeOf(context).width;
    final double side = most != null && isDesktopWidth(context) && width > most ? (width - most) / 2 : 0;
    return GlassSchemeScope(
      scheme: scheme,
      child: GlassScaffold(
        backgroundColor: light ? AppColors.canvas : AppBoard.wallTop,
        background: light ? null : const DecoratedBox(decoration: BoxDecoration(gradient: AppBoard.wall)),
        // Dark clock and battery icons on a light page, light ones on the board.
        statusBarStyle: light ? GlassStatusBarStyle.dark : GlassStatusBarStyle.light,
        // The package's own edge fade is long and washes out what the glass should bend; LCM lays its own soft
        // backing (chrome_backing.dart) instead.
        edgeFade: false,
        appBar: LcmGlassHeader(
          title: title,
          boardAmount: light ? 0 : 1,
          leading: leading ??
              LcmGlassIconButton(
                key: const Key('page-back'),
                label: 'Back',
                icon: AppIcons.back,
                onPressed: () => leavePage(context),
              ),
          trailing: trailing,
        ),
        // Overlays sit above the page and below the glass header: the right place for the soft backing, which
        // blurs the page away before it reaches the back button or the title.
        bodyOverlays: <Widget>[
          Positioned.fill(
            child: BrowserEdges(
              top: ChromeBacking.topPageColour(light ? 0 : 1),
              bottom: ChromeBacking.bottomPageColour(light ? 0 : 1),
              child: ChromeBacking(topCover: headerBottom(context), boardAmount: light ? 0 : 1),
            ),
          ),
        ],
        body: CustomScrollView(
          controller: controller,
          slivers: <Widget>[
            // Content starts just past the soft edge, so at rest nothing is dimmed: 138 on the reference phone.
            SliverPadding(padding: EdgeInsets.only(top: headerBottom(context) + AppMetrics.chromeFade)),
            for (final Widget sliver in slivers)
              if (side > 0) SliverPadding(padding: EdgeInsets.symmetric(horizontal: side), sliver: sliver) else sliver,
            SliverPadding(padding: EdgeInsets.only(bottom: safe.bottom + AppSpace.s40)),
          ],
        ),
      ),
    );
  }
}
