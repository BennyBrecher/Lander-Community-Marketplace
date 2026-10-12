// The three notification switches on the Settings page, remembered on the phone. Spec 4.12.
//
// THE DEMO BUILD SENDS NO NOTIFICATIONS. The switches exist so the choice is saved and ready for the AWS backend
// (push notifications arrive with it); the page says so under the switches.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/preferences.dart';
import '../../../core/theme/app_tokens.dart';

/// What a student can be told about. Each has its own storage key, so adding a fourth is one line here.
enum NotificationKind {
  messages('Messages', 'When a buyer or seller writes to you', AppIcons.message, 'lcm.notify.messages'),
  bids('Bids on my listings', 'When someone bids on an auction you posted', AppIcons.bids, 'lcm.notify.bids'),
  priceDrops('Price drops', 'When a listing you saved gets cheaper', AppIcons.priceDrop, 'lcm.notify.price_drops');

  const NotificationKind(this.label, this.detail, this.icon, this.storageKey);

  final String label;
  final String detail;
  final IconData icon;

  /// The key the switch is saved under. Only [NotificationSwitch] reads or writes it.
  final String storageKey;
}

/// One switch. On until the student turns it off.
///
/// A "family" is a provider that takes an argument: `ref.watch(notificationSwitchProvider(NotificationKind.bids))`
/// is the Bids switch, and each kind keeps its own value.
class NotificationSwitch extends Notifier<bool> {
  NotificationSwitch(this.kind);

  final NotificationKind kind;

  @override
  bool build() => ref.watch(sharedPreferencesProvider).getBool(kind.storageKey) ?? true;

  void set({required bool on}) {
    unawaited(ref.read(sharedPreferencesProvider).setBool(kind.storageKey, on));
    state = on;
  }
}

final notificationSwitchProvider =
    NotifierProvider.family<NotificationSwitch, bool, NotificationKind>(NotificationSwitch.new);
