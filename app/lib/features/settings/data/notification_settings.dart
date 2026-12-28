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
// Export F (2026-12-27) widens three of them, and their words say so: "Service approvals" is now "Staff decisions"
// (it also covers a post LCM staff took down), "Replies to my Looking For posts" is "Looking For" (a post about to
// end too), and each description names everything its switch covers. The storage keys stay as they were, so a
// switch a student had off stays off.
//
// Notifications are IN-APP for now (a banner under the header, a count on the Chats tab and on the bell); phone (push)
// notifications need Apple's push service and LCM's server (SRS 4.3, optional). A switch turned off stops that kind's
// banner and its count; the bell's list still keeps every notification, so nothing is lost.
//
// WHERE A SWITCH IS KEPT. The practice copy keeps it on the phone, here. The server build keeps it on LCM's server,
// one choice per student on every device, and this storage is the copy this browser shows: it is brought in step at
// sign-in, and a tap is sent up (features/notifications/data/server_notification_switches.dart).
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/preferences.dart';
import '../../../core/theme/app_tokens.dart';

/// What a student can be told about. Each has its own storage key, so adding one is one line here. The last space of a
/// description is a non-breaking one, so it never ends with a word alone on a line.
enum NotificationKind {
  messages('Messages', 'When someone writes to you, and news about a meal you gave, asked for or\u00A0traded',
      AppIcons.message, 'lcm.notify.messages'),
  bookmarks('Bookmarks on my posts', 'When someone bookmarks your listing or\u00A0service', AppIcons.savedOn,
      'lcm.notify.bookmarks'),
  approvals('Staff decisions', 'When staff review your service, or take down one of your\u00A0posts', AppIcons.approve,
      'lcm.notify.approvals'),
  lookingFor('Looking For', 'Claims and matches on your posts, a post about to end, and meals given while you wait '
      'for\u00A0one', AppIcons.bountiesOn, 'lcm.notify.looking_for'),
  ratings('Ratings', 'When you or your service are rated, when you can rate, and what staff decide about a\u00A0rating',
      AppIcons.rating, 'lcm.notify.ratings'),
  auctions('Auctions', 'When you are outbid, when an auction you bid on or sell ends, and when one is\u00A0canceled',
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
