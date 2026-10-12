// Decides how glass is drawn right now: liquid, frosted or solid. The ONE place that decision is made.
//
// Four things feed it:
//   1. The iPhone's "Reduce Transparency" switch. Flutter does not report this one, so the app asks iOS through
//      a "platform channel": a small named pipe between Dart and the iPhone's Swift code (ios/Runner/AppDelegate.swift).
//   2. The iPhone's "Increase Contrast" switch. Flutter does report this one.
//   3. Whether this phone can run the glass shader at all.
//   4. The "Glass style" the student picked in Settings, remembered on the phone.
// Screens never check any of these themselves; they read glassModeProvider (spec 3.3 and 7.2).
import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../storage/preferences.dart';
import 'lcm_glass.dart';

/// The name both ends of the pipe agree on. The Swift side uses the same string.
const String accessibilityChannelName = 'lcm/accessibility';

/// The storage key the Settings choice is saved under. Only this file reads or writes it.
const String glassStyleKey = 'lcm.glass.style';

/// True while the iPhone's Reduce Transparency is on (Settings > Accessibility > Display & Text Size).
///
/// It starts as false, asks iOS once, and then iOS tells it about every change. On a platform with no Swift side
/// (Android, the web, a test) the question simply goes unanswered and it stays false.
class ReduceTransparencyNotifier extends Notifier<bool> {
  static const MethodChannel _channel = MethodChannel(accessibilityChannelName);

  @override
  bool build() {
    _channel.setMethodCallHandler((MethodCall call) async {
      if (call.method == 'reduceTransparencyChanged' && ref.mounted) {
        state = call.arguments == true;
      }
    });
    ref.onDispose(() => _channel.setMethodCallHandler(null));
    unawaited(_ask());
    return false;
  }

  Future<void> _ask() async {
    try {
      final bool? on = await _channel.invokeMethod<bool>('isReduceTransparencyEnabled');
      if (ref.mounted) state = on ?? false;
    } on MissingPluginException {
      // Nobody is listening on the other end (not an iPhone, or a test). Glass stays see-through.
    } on PlatformException {
      // iOS answered with an error. Same outcome: leave it off and do not crash over a visual setting.
    }
  }
}

final NotifierProvider<ReduceTransparencyNotifier, bool> reduceTransparencyProvider =
    NotifierProvider<ReduceTransparencyNotifier, bool>(ReduceTransparencyNotifier.new);

/// True while the iPhone's Increase Contrast is on. Flutter reports it as "high contrast".
class HighContrastNotifier extends Notifier<bool> with WidgetsBindingObserver {
  @override
  bool build() {
    // A WidgetsBindingObserver is told when phone-wide settings change while the app is open.
    WidgetsBinding.instance.addObserver(this);
    ref.onDispose(() => WidgetsBinding.instance.removeObserver(this));
    return _read();
  }

  bool _read() => WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.highContrast;

  @override
  void didChangeAccessibilityFeatures() {
    if (ref.mounted) state = _read();
  }
}

final NotifierProvider<HighContrastNotifier, bool> highContrastProvider =
    NotifierProvider<HighContrastNotifier, bool>(HighContrastNotifier.new);

/// Whether this phone can run the glass shader. Read once: it cannot change while the app is open.
final Provider<bool> glassShaderSupportedProvider = Provider<bool>((Ref ref) => ui.ImageFilter.isShaderFilterSupported);

/// The "Glass style" picked in Settings. Liquid until the student chooses otherwise.
class GlassStyleChoiceNotifier extends Notifier<GlassMode> {
  @override
  GlassMode build() {
    final String? saved = ref.watch(sharedPreferencesProvider).getString(glassStyleKey);
    return GlassMode.values.firstWhere((GlassMode m) => m.name == saved, orElse: () => GlassMode.liquid);
  }

  /// Remembers [mode] on the phone and switches every piece of glass at once.
  void choose(GlassMode mode) {
    unawaited(ref.read(sharedPreferencesProvider).setString(glassStyleKey, mode.name));
    state = mode;
  }
}

final NotifierProvider<GlassStyleChoiceNotifier, GlassMode> glassStyleChoiceProvider =
    NotifierProvider<GlassStyleChoiceNotifier, GlassMode>(GlassStyleChoiceNotifier.new);

/// True when something other than the student's own choice is forcing glass to be solid. Settings shows a note
/// explaining why its "Glass style" row is locked.
final Provider<bool> glassLockedToSolidProvider = Provider<bool>(
  (Ref ref) => ref.watch(reduceTransparencyProvider) || ref.watch(highContrastProvider),
);

/// The mode every piece of glass is drawn in.
final Provider<GlassMode> glassModeProvider = Provider<GlassMode>((Ref ref) {
  // An accessibility switch always wins over a style choice.
  if (ref.watch(glassLockedToSolidProvider)) return GlassMode.solid;
  final GlassMode chosen = ref.watch(glassStyleChoiceProvider);
  // Liquid needs the shader. A phone without it gets solid, which is always readable. (Frosted needs no shader,
  // so a student who picked it keeps it.)
  if (chosen == GlassMode.liquid && !ref.watch(glassShaderSupportedProvider)) return GlassMode.solid;
  return chosen;
});
