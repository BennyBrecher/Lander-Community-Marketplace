// The app's starting point: load the glass shaders and the phone's saved settings, then start LCM.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/backend/backend.dart';
import 'core/glass/glass.dart';
import 'core/storage/preferences.dart';
import 'server_build.dart';

Future<void> main() async {
  // Lets main() use Flutter services (shaders, storage) before runApp starts drawing.
  WidgetsFlutterBinding.ensureInitialized();
  // Loads the liquid-glass shader programs from disk before the first frame is drawn (same as the glass proof).
  await LiquidGlassWidgets.initialize();
  // Opens the phone's key/value storage once; every provider that saves something reads it from here.
  final SharedPreferences prefs = await SharedPreferences.getInstance();

  // ProviderScope is where Riverpod keeps every provider's current value. LiquidGlassWidgets.wrap sits outside
  // everything, exactly as in the proof, so every glass widget below can find its settings.
  runApp(
    LiquidGlassWidgets.wrap(
      // LCM is light-only in the first build. Without this the glass would turn dark whenever the iPhone is in
      // Dark Mode while the pages stayed light.
      brightnessResolver: (_) => Brightness.light,
      child: ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          // A build made for the real server plugs in Keycloak sign-in and the Serverpod services (server_build.dart).
          if (usesServer) ...serverBuildOverrides(),
        ],
        child: const LcmApp(),
      ),
    ),
  );
}
