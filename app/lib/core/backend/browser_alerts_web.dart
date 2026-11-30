// The browser half of browser_alerts.dart: reads and asks the browser's own notification permission.
//
// `Notification` is the browser's built-in object for alerts. A browser without it (every iPhone browser tab until
// LCM is on the Home Screen) has no such name at all, and merely mentioning it would be an error there. So the code
// first checks that the name exists.
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

import 'browser_alerts.dart';

bool get _hasNotifications => globalContext.has('Notification');

AlertsPermission _from(String answer) => switch (answer) {
      'granted' => AlertsPermission.allowed,
      'denied' => AlertsPermission.blocked,
      _ => AlertsPermission.notAsked,
    };

AlertsPermission alertsPermissionNow() {
  if (!_hasNotifications) return AlertsPermission.unsupported;
  try {
    return _from(web.Notification.permission);
  } on Object {
    return AlertsPermission.unsupported;
  }
}

Future<AlertsPermission> askForAlerts() async {
  if (!_hasNotifications) return AlertsPermission.unsupported;
  try {
    final JSString answer = await web.Notification.requestPermission().toDart;
    return _from(answer.toDart);
  } on Object {
    return AlertsPermission.unsupported;
  }
}
