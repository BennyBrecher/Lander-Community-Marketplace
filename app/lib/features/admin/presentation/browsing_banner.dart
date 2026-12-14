// Home's one slim banner while a developer is BROWSING another college instead of their own (the developer
// dashboard's test-data college): "Browsing LCM Test Data College (read only)", with the way back.
//
// While browsing, the server answers Home, search and listing pages with that college's listings, read only, and
// refuses posting and chat with a plain sentence. The banner is what keeps a developer from mistaking the test-data
// listings for their own college's.
//
// It shows nothing for everyone else, and takes no room then. Home lives in the listings world and is handed this
// by the router (core/router/app_router.dart); it sits at the top of Home's scrolling content, which starts below
// the glass header and the search row (core/widgets/tab_page.dart), so it is never under the glass at rest.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_tokens.dart';
import '../../auth/data/session.dart';
import '../data/admin_models.dart';
import '../data/admin_providers.dart';
import 'dashboard_demo_log.dart';
import '../../../core/widgets/dashboard/dashboard_parts.dart';
import 'dashboard_parts.dart';

class BrowsingBanner extends ConsumerStatefulWidget {
  const BrowsingBanner({super.key});

  @override
  ConsumerState<BrowsingBanner> createState() => _BrowsingBannerState();
}

class _BrowsingBannerState extends ConsumerState<BrowsingBanner> {
  bool _leaving = false;

  /// "Back to my college": tells the server, then has the account and the listings fetched again.
  Future<void> _goBack() async {
    if (_leaving) return;
    setState(() => _leaving = true);
    final AdminAnswer<DemoCollegeStatus> answer = await ref.read(adminApiProvider).setViewingCollege(null);
    if (!mounted) return;
    setState(() => _leaving = false);
    final AdminProblem? problem = answer.problemOrNull;
    dashToast(context, ref, problem: problem, done: 'You are back in your own college.');
    // The fetched profile no longer names a college being browsed, which takes this banner away and makes the
    // listings start again (features/listings/data/server_listings.dart).
    if (problem == null) browsingChanged(ref);
  }

  @override
  Widget build(BuildContext context) {
    final String? college = ref.watch(browsingCollegeNameProvider);
    if (college == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.chromeInset, 0, AppSpace.chromeInset, AppSpace.s16),
      child: Container(
        key: const Key('home-browsing-banner'),
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
        decoration: const ShapeDecoration(
          color: AppColors.statusPendingFill,
          shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.field))),
        ),
        // A Wrap: at a narrow width or a large text size the action moves under the words instead of squeezing them.
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpace.s12,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  'Browsing $college (read only)',
                  key: const Key('home-browsing-words'),
                  style: AppType.subheadStrong.copyWith(color: AppColors.statusPendingText),
                ),
              ),
            ),
            DashAction(
              key: const Key('home-browsing-back'),
              label: _leaving ? 'Going back…' : 'Back to my college',
              colour: AppColors.brandBlue,
              onTap: _leaving ? null : () => unawaited(_goBack()),
            ),
          ],
        ),
      ),
    );
  }
}
