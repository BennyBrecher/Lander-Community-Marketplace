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
    dart test                   # run every test; Serverpod starts its own PostgreSQL, no Docker needed
    dart analyze && dart format .

On a new checkout, once:

    dart run tool/local_passwords.dart   # writes the git-ignored config/passwords.yaml Serverpod insists on

To run the server on a laptop (it listens on port 43891 and manages its own PostgreSQL in .serverpod/):

    LCM_KEYCLOAK_ISSUER=<the Keycloak realm address> dart run bin/main.dart --apply-migrations

Other tools:

    dart run tool/generate_category_seed.dart   # rebuild the category rows after the team's list changes
