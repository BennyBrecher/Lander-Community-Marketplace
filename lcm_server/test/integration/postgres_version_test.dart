// The tests run on the PostgreSQL major version production runs, or the whole run is red.
//
// Why a test for it: a query that passes on one major version says nothing certain about another, and a laptop
// can have several installed. This reads the version from the database the tests are really connected to.
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given the database the tests run on',
    (sessionBuilder, endpoints) {
      test('then it is the PostgreSQL major version production runs', () async {
        final session = sessionBuilder.build();
        // server_version_num is the version as one number: 180003 for 18.3.
        final rows = await session.db.unsafeQuery(
          "SELECT current_setting('server_version_num')::int",
        );
        final major = (rows.first[0] as int) ~/ 10000;
        expect(
          major,
          productionPostgresMajor,
          reason:
              'These tests ran on PostgreSQL $major. Production runs '
              '$productionPostgresMajor; use "bash tool/postgres18.sh test".',
        );
      });
    },
    configOverride: testDatabase,
  );
}
