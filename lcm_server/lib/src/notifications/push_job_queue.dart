// The door through which a push alert leaves Serverpod: a job on the SQS notification queue that a general
// worker later sends as Web Push (SDD decision D10). The queue and the worker are not built yet.
import 'package:serverpod/serverpod.dart';

/// One push job: only the notification's ID, never message text (SDD 6.5, Amazon SQS).
class PushJob {
  const PushJob({required this.notificationId, required this.recipientId});

  final int notificationId;
  final int recipientId;
}

/// Where push jobs go after the commit that warrants them.
abstract interface class PushJobQueue {
  Future<void> enqueue(Session session, PushJob job);
}

/// The queue in use until the SQS notification queue exists: it sends nothing and says so once in the log.
/// Nothing is lost, because the notification row saved in PostgreSQL is the record of the alert; a push is only
/// an extra delivery of it.
class PushNotConfigured implements PushJobQueue {
  bool _said = false;

  @override
  Future<void> enqueue(Session session, PushJob job) async {
    if (_said) return;
    _said = true;
    session.log(
      'Push alerts are not configured: no SQS notification queue yet. '
      'In-app notifications are saved as usual.',
      level: LogLevel.warning,
    );
  }
}
