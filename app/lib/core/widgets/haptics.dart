// Haptics: the small taps from the phone's motor. One switch turns them all off (Settings > Haptics).
//
// Every screen sends its taps through here, so the switch is checked in one place (spec 6).
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../storage/preferences.dart';

/// The storage key the switch is saved under. Only this file reads or writes it.
const String hapticsEnabledKey = 'lcm.feel.haptics';

/// Whether haptics are on. On until the student turns them off.
class HapticsEnabledNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(sharedPreferencesProvider).getBool(hapticsEnabledKey) ?? true;

  void set({required bool enabled}) {
    unawaited(ref.read(sharedPreferencesProvider).setBool(hapticsEnabledKey, enabled));
    state = enabled;
  }
}

final NotifierProvider<HapticsEnabledNotifier, bool> hapticsEnabledProvider =
    NotifierProvider<HapticsEnabledNotifier, bool>(HapticsEnabledNotifier.new);

/// The kinds of tap the design uses, and what each is for.
enum Haptic {
  /// Choosing a tab, a chip, a segment or a sort row.
  selection,

  /// Saving a listing; a business card lifting off the board.
  light,

  /// A sheet snapping to a height; tearing a tab off a flyer.
  medium,

  /// Signing in, posting, bidding.
  success,

  /// A wrong email.
  error,
}

/// Plays [kind] if haptics are on. Never used for scrolling.
void playHaptic(WidgetRef ref, Haptic kind) {
  if (!ref.read(hapticsEnabledProvider)) return;
  unawaited(switch (kind) {
    Haptic.selection => HapticFeedback.selectionClick(),
    Haptic.light => HapticFeedback.lightImpact(),
    Haptic.medium => HapticFeedback.mediumImpact(),
    Haptic.success => HapticFeedback.successNotification(),
    Haptic.error => HapticFeedback.errorNotification(),
  });
}
