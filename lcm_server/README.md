# lcm_server

LCM's server: one Serverpod application that holds every marketplace rule (SDD 3.1 and 4.2).

- `lib/src/<module>/` holds one module per row of SDD table T-server. Each module owns its model files
  (`*.spy.yaml`, one per table or per answer the app receives), a service with the rules, and an endpoint class
  whose methods the app calls.
- `lib/src/generated/` and the whole `../lcm_client` package are written by `serverpod generate`. Never edit them.
- `migrations/` holds the SQL the generator wrote from the model files. `lib/src/shared/schema_extras.dart` adds
  what the model files cannot say (the search table, check constraints, the starting rows).

Commands, run in this folder:

    serverpod generate          # rewrite the generated code after a model file or endpoint changes
    serverpod create-migration  # write the SQL for a changed table
    bash tool/postgres18.sh test   # run every test: starts PostgreSQL 18, runs `dart test`, stops it again.
                                # A plain `dart test` works only while that PostgreSQL is running
    dart analyze && dart format .

PostgreSQL: every local run uses version 18, the major version RDS runs, and one test fails the run on any other.
Serverpod's built-in PostgreSQL is switched off (no `dataPath` in `config/`), because Serverpod 4.1 can only start
version 16. On a Mac, once: `brew install postgresql@18`; `tool/postgres18.sh` finds it and nothing is left running
in the background. Without Homebrew, run any PostgreSQL 18 and name it with the `LCM_TEST_PG_*` variables, as
`.github/workflows/tests.yml` does.

On a new checkout, once:

    dart run tool/local_passwords.dart   # writes the git-ignored config/passwords.yaml Serverpod insists on

To run the server on a laptop (it listens on port 43891; the script starts PostgreSQL 18 first and stops it after):

    LCM_KEYCLOAK_ISSUER=<the Keycloak realm address> bash tool/postgres18.sh run dart run bin/main.dart --apply-migrations

Other tools:

    dart run tool/generate_category_seed.dart   # rebuild the category rows after the team's list changes
    python3 ../tools/demo-seed/build_seed.py    # rebuild lib/src/demo/demo_seed.dart from the private dataset
                                                # (only on the laptop that holds it; see tools/demo-seed/README.md)

## The dashboards' modules

| Folder | What it holds |
|---|---|
| `lib/src/operations/` | The public status call and Start; the rules for stopping and starting the database (`ops_service.dart`); the health card |
| `lib/src/operations/cloud/` | The one door to AWS: `rds_request.dart` is the request builder (course constraint C2), `cloud_gateway.dart` makes the calls, `instance_role_credentials.dart` reads the machine role's short-lived credentials |
| `lib/src/admin/` | The signed-in dashboard calls (`admin_endpoint.dart`); who may call them (`admin_gate.dart`: the two developer keys and the fresh sign-in); the record tools (`admin_service.dart`); the ordered delete of a student or listing (`purge.dart`); the log (`admin_audit_log.dart`); Keycloak's admin interface (`keycloak_admin.dart`) |
| `lib/src/demo/` | The demo college: `demo_service.dart` loads and clears it, `demo_seed.dart` is the generated seed |

On a laptop none of the AWS settings are set, so the dashboard's AWS cards answer "not configured" and everything
else works. `deploy/README.md` lists the settings; `docs/ops/aws-setup.md`, steps 25 to 33, sets them up on the
machine.
