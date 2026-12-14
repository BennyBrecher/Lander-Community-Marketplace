// The door through which the server emails the developers (SDD 6.5, Amazon SES). Used for one thing: telling
// every developer when someone did something destructive from the dashboard (admin/developer_alerts.dart).
//
// DeveloperMailer is an interface, like CloudGateway: SesDeveloperMailer is the real one, MailNotConfigured is
// used when the sender address is not set (a laptop), and the tests hand in a fake.
import 'package:aws_client/ses_v2_2019_09_27.dart' as ses;

import '../../shared/lcm_env.dart';
import 'instance_role_credentials.dart';

abstract interface class DeveloperMailer {
  /// False when this server sends no email at all.
  bool get configured;

  /// Sends one plain-text email to [to]. Throws when SES refuses or does not answer.
  Future<void> send({
    required List<String> to,
    required String subject,
    required String body,
  });

  /// The real mailer when the environment names a sender and a region, the silent one otherwise.
  static DeveloperMailer fromEnvironment() {
    final settings = MailSettings.fromEnvironment();
    return settings == null
        ? const MailNotConfigured()
        : SesDeveloperMailer(settings);
  }
}

/// Sends through SES v2's SendEmail, signed with the machine role's short-lived credentials, the same way the
/// dashboard's other AWS calls are. Permission: ses:SendEmail on the sender's identity.
class SesDeveloperMailer implements DeveloperMailer {
  SesDeveloperMailer(this.settings, {InstanceRoleCredentials? credentials})
    : _credentials = credentials ?? InstanceRoleCredentials();

  final MailSettings settings;
  final InstanceRoleCredentials _credentials;

  late final ses.SesV2 _ses = ses.SesV2(
    region: settings.region,
    credentialsProvider: _credentials.provide,
  );

  @override
  bool get configured => true;

  @override
  Future<void> send({
    required List<String> to,
    required String subject,
    required String body,
  }) async {
    await _ses.sendEmail(
      fromEmailAddress: settings.from,
      destination: ses.Destination(toAddresses: to),
      content: ses.EmailContent(
        simple: ses.Message(
          subject: ses.Content(data: subject, charset: 'UTF-8'),
          body: ses.Body(
            text: ses.Content(data: body, charset: 'UTF-8'),
          ),
        ),
      ),
    );
  }
}

/// Used when LCM_MAIL_FROM is not set: sends nothing.
class MailNotConfigured implements DeveloperMailer {
  const MailNotConfigured();

  @override
  bool get configured => false;

  @override
  Future<void> send({
    required List<String> to,
    required String subject,
    required String body,
  }) async {}
}
