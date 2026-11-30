# Tests of the server build

`flutter test` runs the tests in `../test`, which all use the demo build (the default). The tests here check the
SERVER build's screens and routing, so they must be compiled as that build. Run them from `app/` with:

```bash
flutter test test_server --dart-define=LCM_BACKEND=server --dart-define=LCM_API_URL=http://api.test/ --dart-define=LCM_AUTH_ISSUER=http://auth.test/realms/lcm
```

No server is needed: `fakes.dart` stands in for Keycloak and Serverpod. The two addresses are made-up names that
nothing contacts; they only have to be present, because a server build made without them shows a setup error
instead of the sign-in screen.

The rules that do not depend on which build is running (the sign-in session's steps, the routing rule, the outcome
mapping, chat sending, catch-up and de-duplication) are tested in `../test` and run with every plain `flutter test`.
