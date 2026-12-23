// Saying a bookmark change that did not go through (the server build). A tap on a service's bookmark shows at once;
// when the server refuses it, or cannot be reached, the data layer puts the mark back and leaves the sentence in
// serviceBookmarkTroubleProvider (data/server_service_bookmarks.dart). The three pages that show a service's bookmark
// (the Service Hub, a service's page, the Services tab of Bookmarks) listen to it and say the sentence in a toast.
//
// More than one of those pages can be alive at once (the hub stays under an open service's page; a tab keeps its
// page while another tab shows), so only the page IN FRONT says it: one refusal, one toast.
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../../core/backend/server_bookmarks.dart';
import '../../../core/widgets/toast.dart';

/// Shows [trouble]'s sentence as a toast, when the page asking is the one in front: [page] is its own address
/// ("/services", "/service/b01"). [bottomGap] as for any toast: a page with no tab bar passes
/// [toastGapWithoutTabBar].
void sayServiceBookmarkTrouble(
  BuildContext context,
  BookmarkTrouble? trouble, {
  required String page,
  double? bottomGap,
}) {
  if (trouble == null || !context.mounted) return;
  if (GoRouter.of(context).routerDelegate.currentConfiguration.uri.path != page) return;
  showLcmToast(context, message: trouble.sentence, bottomGap: bottomGap);
}
