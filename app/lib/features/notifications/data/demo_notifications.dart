// The made-up notifications the DEMO build starts with: what the demo business owner (features/auth/data/people.dart,
// demoOwner) was told about his services before the app was opened. College staff approved two and turned one down,
// and students bookmarked them, a few each week, so his bell and his business dashboard have a history to show.
//
// The notifications feature imports neither listings nor businesses (AGENTS.md rule 7), so each one names its service
// with plain values: the service's name and its page's address, typed here to match
// features/businesses/data/demo_owner_businesses.dart. A test checks the two files agree.
import '../../../core/router/route_paths.dart';
import '../../auth/data/people.dart';
import '../../settings/data/notification_settings.dart';
import 'app_notification.dart';

/// One made-up bookmark: which of the owner's services, which simulated student, and how long before the app opened.
typedef _Bookmark = ({String serviceId, String serviceName, String by, Duration ago});

const String _haircuts = 'Dorm Room Haircuts';
const String _coffee = 'Finals Week Coffee Runs';

const List<_Bookmark> _bookmarks = <_Bookmark>[
  (serviceId: 'p04', serviceName: _coffee, by: 's3', ago: Duration(days: 45, hours: 3)),
  (serviceId: 'p04', serviceName: _coffee, by: 's6', ago: Duration(days: 30, hours: 1)),
  (serviceId: 'p01', serviceName: _haircuts, by: 's5', ago: Duration(days: 27, hours: 2)),
  (serviceId: 'p01', serviceName: _haircuts, by: 's8', ago: Duration(days: 20, hours: 7)),
  (serviceId: 'p01', serviceName: _haircuts, by: 's10', ago: Duration(days: 12, hours: 4)),
  (serviceId: 'p01', serviceName: _haircuts, by: 's12', ago: Duration(days: 10, hours: 9)),
  (serviceId: 'p01', serviceName: _haircuts, by: 's2', ago: Duration(days: 9, hours: 1)),
  (serviceId: 'p01', serviceName: _haircuts, by: 'owner-b14', ago: Duration(days: 6, hours: 5)),
  (serviceId: 'p01', serviceName: _haircuts, by: 's4', ago: Duration(days: 5, hours: 2)),
  (serviceId: 'p01', serviceName: _haircuts, by: 'owner-b21', ago: Duration(days: 3, hours: 8)),
  (serviceId: 'p01', serviceName: _haircuts, by: 's9', ago: Duration(days: 2, hours: 3)),
  (serviceId: 'p01', serviceName: _haircuts, by: 'owner-b09', ago: Duration(days: 1, hours: 6)),
  (serviceId: 'p01', serviceName: _haircuts, by: 's7', ago: Duration(hours: 5)),
];

/// The demo owner's made-up notifications, oldest first (the order the store keeps them in), dated back from
/// [launchedAt], when the app was opened. All are read but the newest bookmark, so his bell shows one.
List<AppNotification> demoNotifications(DateTime launchedAt) {
  AppNotification review(String id, String serviceId, String title, String body, Duration ago) => AppNotification(
        id: id,
        recipientId: demoOwnerId,
        kind: NotificationKind.approvals,
        title: title,
        body: body,
        route: RoutePaths.service(serviceId),
        at: launchedAt.subtract(ago),
        actorId: demoStaffId,
        hasReason: title == serviceNotApprovedTitle,
        read: true,
      );
  final List<AppNotification> notes = <AppNotification>[
    review(
      'note-demo-a1',
      'p04',
      serviceApprovedTitle,
      '$_coffee is on the Service Hub now.',
      const Duration(days: 149),
    ),
    review(
      'note-demo-a2',
      'p01',
      serviceApprovedTitle,
      '$_haircuts is on the Service Hub now.',
      const Duration(days: 39),
    ),
    review(
      'note-demo-a3',
      'p02',
      serviceNotApprovedTitle,
      'Haircuts at Your Door: You already have a service like this one.',
      const Duration(days: 5, hours: 2),
    ),
    for (int i = 0; i < _bookmarks.length; i++)
      AppNotification(
        id: 'note-demo-b${i + 1}',
        recipientId: demoOwnerId,
        kind: NotificationKind.bookmarks,
        title: '${demoPersonById(_bookmarks[i].by)!.displayName} bookmarked your service',
        body: _bookmarks[i].serviceName,
        route: RoutePaths.service(_bookmarks[i].serviceId),
        at: launchedAt.subtract(_bookmarks[i].ago),
        actorId: _bookmarks[i].by,
        read: i < _bookmarks.length - 1,
      ),
  ]..sort((AppNotification a, AppNotification b) => a.at.compareTo(b.at));
  return notes;
}
