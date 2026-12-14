// Writes config/passwords.yaml for a NEW checkout, if it is missing. Serverpod will not start, and `dart test`
// will not run, without a database password in that file, even for a laptop's own PostgreSQL that checks none.
// The file is git-ignored on purpose, so a fresh clone does not have it.
// Run from lcm_server:  dart run tool/local_passwords.dart
//
// The values are random and only ever guard the local development and test databases on this one computer.
// Production reads its real passwords from environment variables on the machine, never from this file.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

void main() {
  final file = File('config/passwords.yaml');
  if (file.existsSync()) {
    stdout.writeln('config/passwords.yaml is already there; left as it is.');
    return;
  }
  String random() => base64Url
      .encode(List.generate(24, (_) => Random.secure().nextInt(256)))
      .replaceAll('=', '');
  file.writeAsStringSync('''
# Local passwords for this computer only. Git-ignored; never commit it and never put a real password here.
development:
  database: '${random()}'
  serviceSecret: '${random()}'

test:
  database: '${random()}'
''');
  stdout.writeln('Wrote config/passwords.yaml with random local values.');
}
