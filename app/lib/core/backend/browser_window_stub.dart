// The stand-in for browser_window_web.dart on anything that is not a browser (a phone build, the tests): there is no
// browser window to read.

bool isSafariWithBubble() => false;

bool isHomeScreenApp() => false;

bool isAppleTouch() => false;

void writePageEdges(String colours) {}
