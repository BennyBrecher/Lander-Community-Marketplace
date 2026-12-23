// The browser half of browser_window.dart: reads what the browser says about the device and the window.
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

/// The other browsers on an iPhone. Each is Safari underneath and says "Safari/" too, but adds a name of its own.
final RegExp _notSafari = RegExp('CriOS|FxiOS|EdgiOS|OPiOS|OPT/|GSA/|DuckDuckGo|Brave');

/// True in Safari 26 or newer on an iPhone, by the words it sends with each request ("… iPhone … Version/26.0 …
/// Safari/604.1"). Its "Version/" is the only honest number: since Safari 26 the iOS number in the same words stands
/// still.
bool isSafariWithBubble() {
  final String words = web.window.navigator.userAgent;
  if (!RegExp('iPhone|iPod').hasMatch(words) || !words.contains('Safari/') || _notSafari.hasMatch(words)) return false;
  final String? version = RegExp(r'Version/(\d+)').firstMatch(words)?.group(1);
  return version != null && int.parse(version) >= 26;
}

/// True when the page was opened from an icon on the Home Screen. Browsers answer the first question; iPhones have
/// also answered the second, a property of their own, since long before they knew the first.
bool isHomeScreenApp() {
  if (web.window.matchMedia('(display-mode: standalone)').matches) return true;
  final JSAny? own = (web.window.navigator as JSObject).getProperty<JSAny?>('standalone'.toJS);
  return own.isA<JSBoolean>() && (own as JSBoolean).toDart;
}

/// True on an iPhone or iPad. An iPad may call itself a Mac; no Mac has a touch screen.
bool isAppleTouch() {
  final web.Navigator browser = web.window.navigator;
  return RegExp('iPhone|iPad|iPod').hasMatch(browser.userAgent) ||
      (browser.platform == 'MacIntel' && browser.maxTouchPoints > 1);
}

/// One line in the page's head, made the first time and changed from then on.
void writePageEdges(String colours) {
  const String name = 'lcm-edges';
  web.HTMLMetaElement? line = web.document.querySelector('meta[name="$name"]') as web.HTMLMetaElement?;
  if (line == null) {
    line = web.HTMLMetaElement()..name = name;
    line.content = colours;
    web.document.head!.append(line);
  } else {
    line.content = colours;
  }
}
