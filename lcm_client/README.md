# lcm_client

The package the Flutter app calls the server through. Nobody writes it: `serverpod generate`, run in
`../lcm_server`, produces every line under `lib/src/protocol` from the server's endpoint classes and model files
and overwrites it on each run, so a hand edit here is lost (SDD 6.1).
