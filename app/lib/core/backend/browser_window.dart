// Where LCM is running, when it runs in a browser: on the website at all, and in which kind of window.
//
// The website is one build that is opened in two ways on an iPhone: in a tab of a browser, with the browser's own
// address bar, or from an icon on the Home Screen, with the whole screen to itself. A few things are drawn
// differently on the website (the glass styles offered, the colour of the browser's strips) and one only in a tab of
// Safari with its floating address bubble (how low the tab bar sits). They all ask here.
//
// Reading the window is browser-only code, so it lives in browser_window_web.dart; phones and the tests get the
// stand-in in browser_window_stub.dart. The line below picks the right file for the platform being built
// ("conditional import"), as in browser_alerts.dart.
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'browser_window_stub.dart' if (dart.library.js_interop) 'browser_window_web.dart' as platform;

/// True on the website, false in the installed apps (and in a test that does not say otherwise).
final Provider<bool> onWebsiteProvider = Provider<bool>((Ref ref) => kIsWeb);

/// True in a browser on an iPhone or iPad: the ones whose strips above and below the page take their colour from it
/// (core/widgets/browser_edges.dart). The script in web/index.html asks the browser the same question.
final Provider<bool> followsPageEdgesProvider = Provider<bool>(
  (Ref ref) => ref.watch(onWebsiteProvider) && platform.isAppleTouch(),
);

/// Writes the colours of the page's two edges into its head, for that script: "#011F55 #002F87", top then bottom.
void writePageEdges(String colours) => platform.writePageEdges(colours);

/// True where Safari's address bubble floats under the page: the website in a tab of Safari 26 or newer on an iPhone.
/// Read once, because it cannot change while the page is open.
///
/// There the page ends 16 points above the bubble, which was measured (iOS 26.5, 2026-12-23), so the tab bar sits lower
/// (`AppMetrics.tabBarBottomGapInBrowserTab`). Everywhere else it keeps its usual gap: Safari before 26 and the other
/// browsers on an iPhone have a solid toolbar at the page's foot, which the lower bar would almost touch; on an iPad
/// the address bar is at the top; and opened from the Home Screen there is no address bar at all.
final Provider<bool> floatingAddressBubbleProvider = Provider<bool>(
  (Ref ref) => ref.watch(onWebsiteProvider) && platform.isSafariWithBubble() && !platform.isHomeScreenApp(),
);
