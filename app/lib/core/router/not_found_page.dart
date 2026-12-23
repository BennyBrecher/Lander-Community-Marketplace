// The page for an address LCM has no page for (a mistyped or an old link). The router shows it (app_router.dart,
// `errorPageBuilder`) in both builds, to anyone, signed in or not.
import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';
import '../widgets/main_button.dart';
import '../widgets/pushed_page.dart';

/// Its title, also the browser tab's ("Page not found · LCM").
const String notFoundTitle = 'Page not found';

class NotFoundPage extends StatelessWidget {
  const NotFoundPage({required this.onHome, super.key});

  /// "Go to Home". For someone signed out the router then shows the sign-in screen, as for any page of the app.
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) => PushedPage(
        key: const Key('not-found'),
        title: notFoundTitle,
        // No Back: there may be nothing to go back to, and the one button below always leads somewhere.
        leading: const SizedBox.shrink(),
        slivers: <Widget>[
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpace.s32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      'LCM has no page at this address.',
                      textAlign: TextAlign.center,
                      style: AppType.body.copyWith(color: AppColors.inkSecondary),
                    ),
                    const SizedBox(height: AppSpace.s24),
                    MainButton(
                      key: const Key('not-found-home'),
                      label: 'Go to Home',
                      height: 52,
                      expand: false,
                      onPressed: onHome,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
}
