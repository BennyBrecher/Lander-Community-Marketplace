// Asking the BROWSER for permission to show alerts (the onboarding wizard's last screen, SDD 7.4).
//
// An alert that shows while LCM is closed is a Web Push notification: the browser, not LCM, draws it, and the
// browser shows nothing unless the person has said yes once. This file only asks that question and reads the
// answer. SENDING alerts needs a part of the server that is not built yet (the push worker and the app's service
// worker, SDD 4.1), and the screens say so.
//
// The asking is browser-only code, so it lives in browser_alerts_web.dart; phones and the tests get the stand-in in
// browser_alerts_stub.dart, which answers "this is not a browser". The line below picks the right file for the
// platform being built ("conditional import").
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'browser_alerts_stub.dart' if (dart.library.js_interop) 'browser_alerts_web.dart' as platform;

/// What the browser says about alerts from LCM.
enum AlertsPermission {
  /// The person said yes.
  allowed,

  /// The person said no. The browser will not ask again; only its own settings can change it.
  blocked,

  /// Nobody has been asked yet.
  notAsked,

  /// This browser cannot show alerts here. On an iPhone that is every browser tab: alerts work only once LCM has
  /// been added to the Home Screen (SDD 7.4).
  unsupported,
}

/// Reads and asks. A class behind a provider, so a test can hand in one that answers without a browser.
class BrowserAlerts {
  const BrowserAlerts();

  /// What the browser says right now, without asking anything.
  AlertsPermission now() => platform.alertsPermissionNow();

  /// Shows the browser's own "Allow notifications?" question and answers with what the person chose. A browser
  /// that already has an answer does not ask again.
  Future<AlertsPermission> ask() => platform.askForAlerts();
}

final Provider<BrowserAlerts> browserAlertsProvider = Provider<BrowserAlerts>((Ref ref) => const BrowserAlerts());
