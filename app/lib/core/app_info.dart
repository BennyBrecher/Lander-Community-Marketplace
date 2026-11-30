// The app's own name and version, for the About group in Settings.
//
// Flutter has no built-in way to read the version out of pubspec.yaml while the app runs (that needs an extra
// package), so the number is written here as well. test/app_info_test.dart reads pubspec.yaml and fails if the
// two ever disagree, so a version bump that forgets this file cannot ship.
import 'backend/backend.dart';

/// The version people see ("1.0.0"), and the build number the app stores count up ("+1" in pubspec.yaml).
const String appVersion = '1.0.0';
const int appBuildNumber = 1;

/// "1.0.0 (1)": how the About row prints it.
String get appVersionLabel => '$appVersion ($appBuildNumber)';

/// The course and the team, as the proposal names them.
const String appCourse = 'MCON 357';
const List<String> appTeam = <String>['Benny Brecher', 'Covy Stuhl'];

/// True while this is the demo build: the sign-in screen offers one-tap demo accounts (which have no password at
/// all) and the wizard offers the made-up "Sample College". A build made for the real server (core/backend/
/// backend.dart) sets this to false, and both go away.
const bool appIsDemo = !usesServer;
