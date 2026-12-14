// The frame for a page that slides in OVER the tabs (Account, Settings, and later a listing's own page or the
// post form): a back button top-left, the title in a glass pill, no tab bar. Spec 4.0.
import 'package:flutter/widgets.dart';

import '../glass/glass.dart';
import '../glass/lcm_glass.dart';
import '../router/leave_page.dart';
import '../theme/app_tokens.dart';
import 'chrome_backing.dart';

class PushedPage extends StatelessWidget {
  const PushedPage({
    required this.title,
    required this.slivers,
    this.trailing,
    this.leading,
    this.scheme = GlassScheme.light,
    this.controller,
    super.key,
  });

  final String title;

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
    final EdgeInsets safe = MediaQuery.paddingOf(context);
    final bool light = scheme == GlassScheme.light;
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
          Positioned.fill(child: ChromeBacking(topCover: headerBottom(context), boardAmount: light ? 0 : 1)),
        ],
        body: CustomScrollView(
          controller: controller,
          slivers: <Widget>[
            // Content starts just past the soft edge, so at rest nothing is dimmed: 138 on the reference phone.
            SliverPadding(padding: EdgeInsets.only(top: headerBottom(context) + AppMetrics.chromeFade)),
            ...slivers,
            SliverPadding(padding: EdgeInsets.only(bottom: safe.bottom + AppSpace.s40)),
          ],
        ),
      ),
    );
  }
}
