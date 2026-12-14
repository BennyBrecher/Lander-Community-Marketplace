// An email to every developer when someone does something destructive from the dashboard: a delete, a role
// change, closing or reopening an account, stopping the database, emptying the test data college, resetting
// the lifetime chart. Two developers share these powers; each should hear about what the other (or a thief
// with a stolen password) did.
//
// The email is sent after the action has committed and never holds it up: the action answers at once, and
// the sending happens in the background. If SES refuses, the failure is written to the dashboard's log as one
// more line (email.failed) with AWS's own error word, so a missing email is never silent.
import 'dart:async';

import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';
import '../operations/cloud/developer_mailer.dart';
import 'admin_audit_log.dart';
import 'admin_service.dart';

abstract final class DeveloperAlerts {
  /// The mailer in use. Built from the environment; a test replaces it.
  static DeveloperMailer mailer = DeveloperMailer.fromEnvironment();

  /// The clock the email's "When" line reads; a test replaces it.
  static DateTime Function() clock = DateTime.now;

  /// The longest a send may take before it counts as failed.
  static const _timeout = Duration(seconds: 20);

  static const _audit = AdminAuditLog();
  static final Set<Future<void>> _sending = {};

  /// Waits until every email started so far is sent or has failed. Tests call it; the server never does.
  static Future<void> settled() => Future.wait(_sending.toList());

  /// Emails every developer that [actor] did [what]. [subject] is the line after "LCM: ". Call it after the
  /// action's transaction has committed. It never throws and never waits for SES.
  static Future<void> tell(
    Session session, {
    required Student actor,
    required String subject,
    required String what,
  }) async {
    if (!mailer.configured) return;
    final List<String> to;
    try {
      to = [
        for (final developer in await Student.db.find(
          session,
          where: (t) => t.role.equals(StudentRole.developer),
          orderBy: (t) => t.id,
        ))
          if (!isSeedStudent(developer)) developer.email,
      ];
    } catch (error) {
      session.log(
        'Could not read the developers to email: ${error.runtimeType}.',
        level: LogLevel.warning,
      );
      return;
    }
    if (to.isEmpty) return;

    final when = clock().toUtc();
    final fullSubject = 'LCM: ${actor.username} $subject';
    final body =
        'What: $what\n'
        'Who: ${actor.username}\n'
        'When: ${_utc(when)}\n'
        '\n'
        'If this was not you or your co-developer, change your password now '
        'and check the activity log on the developer dashboard.\n';
    final job = _deliver(
      session.serverpod,
      actor: actor,
      to: to,
      subject: fullSubject,
      body: body,
    );
    _sending.add(job);
    unawaited(job.whenComplete(() => _sending.remove(job)));
  }

  static Future<void> _deliver(
    Serverpod pod, {
    required Student actor,
    required List<String> to,
    required String subject,
    required String body,
  }) async {
    try {
      await mailer.send(to: to, subject: subject, body: body).timeout(_timeout);
    } catch (error) {
      // The request that caused the email has finished by now, so the line is written in a session of its own.
      Session? session;
      try {
        session = await pod.createSession(enableLogging: false);
        await _audit.record(
          session,
          actor: actor,
          action: 'email.failed',
          detail:
              'The email to the developers about "$subject" was not sent: '
              '${awsErrorWord(error)}.',
        );
      } catch (_) {
        // The log could not be written either (the database may be stopping). Nothing more can be done.
      } finally {
        await session?.close();
      }
    }
  }

  /// The first word of an error, which for an AWS refusal is AWS's own error code ("MessageRejected").
  static String awsErrorWord(Object error) {
    final match = RegExp(r'^[A-Za-z][A-Za-z0-9_.]*').firstMatch(
      error.toString(),
    );
    final word = match?.group(0) ?? error.runtimeType.toString();
    return word.length > 60 ? word.substring(0, 60) : word;
  }

  static String _utc(DateTime t) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${t.year}-${two(t.month)}-${two(t.day)} '
        '${two(t.hour)}:${two(t.minute)} UTC';
  }
}
