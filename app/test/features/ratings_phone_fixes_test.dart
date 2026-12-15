// Two phone fixes from the ratings work's second review: the bell shows staff's whole reason for removing a rating
// (its second line is not cut at two lines), and on a service's page the category's stamp beside RUN BY keeps clear
// of the bookmark pinned in the paper's corner, so the two never overlap as the paper scrolls under it.
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/util/words.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/notifications/data/app_notification.dart';
import 'package:lcm/features/notifications/data/notifications_repository.dart';
import 'package:lcm/features/notifications/data/rating_notifications.dart';

import '../support/dashboard_driver.dart' show dashNow, openAddress;
import '../support/pump_app.dart';

Finder keyed(String key) => find.byKey(Key(key), skipOffstage: false);

void main() {
  testOnPhone('the bell shows the whole of staff\'s reason for removing a rating', (WidgetTester tester) async {
    await pumpApp(tester, sessionId: demoStudentId, clock: () => dashNow);
    final AppNotification removed = containerOf(tester)
        .read(notificationsStoreProvider)
        .firstWhere((AppNotification n) => n.recipientId == demoStudentId && n.title == ratingRemovedTitle);
    expect(showsWholeBody(removed), isTrue);
    await openAddress(tester, RoutePaths.notifications);
    final Finder body = find.descendant(of: keyed('notification-${removed.id}'), matching: find.text(keepLastTwo(removed.body)));
    expect(body, findsOneWidget);
    expect(tester.widget<Text>(body).maxLines, isNull);
    final RenderParagraph drawn = tester.renderObject<RenderParagraph>(
      find.descendant(of: body, matching: find.byType(RichText)),
    );
    expect(drawn.didExceedMaxLines, isFalse);
  });

  testOnPhone('on a service\'s page the stamp beside RUN BY keeps clear of the pinned bookmark', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, sessionId: demoStudentId, clock: () => dashNow);
    await openAddress(tester, RoutePaths.service('b01'));
    final Rect bookmark = tester.getRect(keyed('flyer-bookmark'));
    final Rect stamp = tester.getRect(keyed('flyer-stamp'));
    // Side by side across the paper, so however far the paper scrolls the stamp never passes under the bookmark.
    expect(stamp.right, lessThanOrEqualTo(bookmark.left));
    expect(tester.getRect(keyed('flyer-owner')).right, lessThanOrEqualTo(stamp.left));
  });
}
