// The notification switches on the Settings page, remembered on the phone. Spec 4.12.
//
// Changed by the SRS, 2026-10-25 (slice 4; plan section 2.8). The switches are now the kinds of notification LCM
// really raises: a new message (SRS 3.5), someone bookmarking your listing or service (SRS 3.3), and college staff
// approving or turning down your service. The old "Bids on my listings" and "Price drops" switches are gone: LCM never
// sent either, and a control that does nothing is not shown (spec 8, rule 24). Slice 5 adds replies to Looking For
// posts: a student claiming your request (SRS 3.7, Claiming A Bounty: "The original LFL Requester receives a
// notification"), and a requester settling theirs with you. Ratings (approved 2026-12-14) add one more: a student
// rating you or your service, staff removing your rating, and the ask to rate a service you used. Bidding (export E,
// 2026-12-27) adds Auctions: being outbid, the end of an auction you bid on or sell, and a cancel.
//
// Notifications are IN-APP for now (a banner under the header, a count on the Chats tab and on the bell); phone (push)
// notifications need Apple's push service and LCM's server (SRS 4.3, optional). A switch turned off stops that kind's
// banner and its count; the bell's list still keeps every notification, so nothing is lost.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/preferences.dart';
import '../../../core/theme/app_tokens.dart';

/// What a student can be told about. Each has its own storage key, so adding one is one line here.
enum NotificationKind {
  messages('Messages', 'When someone writes to you', AppIcons.message, 'lcm.notify.messages'),
  bookmarks('Bookmarks on my posts', 'When someone bookmarks your listing or service', AppIcons.savedOn,
      'lcm.notify.bookmarks'),
  approvals('Service approvals', 'When college staff approve or turn down your service', AppIcons.approve,
      'lcm.notify.approvals'),
  lookingFor('Replies to my Looking For posts', 'When someone claims your request, or settles theirs with you',
      AppIcons.bountiesOn, 'lcm.notify.looking_for'),
  ratings('Ratings', 'When a student rates you or your service, when staff remove your rating, and when you can rate '
      'a service you used', AppIcons.rating, 'lcm.notify.ratings'),
  auctions('Auctions', 'When you are outbid, when an auction you bid on or sell ends, and when one is canceled',
      AppIcons.bids, 'lcm.notify.auctions');

  const NotificationKind(this.label, this.detail, this.icon, this.storageKey);

  final String label;
  final String detail;
  final IconData icon;

  /// The key the switch is saved under. Only [NotificationSwitch] reads or writes it.
  final String storageKey;
}

/// One switch. On until the student turns it off.
///
/// A "family" is a provider that takes an argument: `ref.watch(notificationSwitchProvider(NotificationKind.messages))`
/// is the Messages switch, and each kind keeps its own value.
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
