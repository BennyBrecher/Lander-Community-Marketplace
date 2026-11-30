// The stand-in for browser_alerts_web.dart on anything that is not a browser (a phone build, the tests): there is
// no browser to ask, so the answer is always "unsupported".
import 'browser_alerts.dart';

AlertsPermission alertsPermissionNow() => AlertsPermission.unsupported;

Future<AlertsPermission> askForAlerts() async => AlertsPermission.unsupported;
