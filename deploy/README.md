# deploy/: how LCM is packaged and run on the machine

One page on what each file here is and why it exists. The step-by-step guide, with every command explained, is
`docs/ops/aws-setup.md`, steps 14 to 24.

## The route in one paragraph
A push to the main branch on GitHub starts a build on GitHub's computers. The build produces three images, which
are sealed packages holding one program each, and stores them in GitHub's registry (ghcr.io) as public packages.
The EC2 machine downloads the images and runs them with Docker Compose. Nothing is compiled on the machine, and the
machine holds no GitHub login, because public images need none. Every password stays in one file on the machine.

## The files
| File | What it is | Why |
|---|---|---|
| `compose.yaml` | The one file Docker Compose starts LCM's containers from (SDD 10.1) | Names each container's image, its settings, which passwords it receives, and how Docker checks it is healthy |
| `env.example` | A template of the secrets file | The real file is `~/lcm/.env` on the machine, never in the repository |
| `caddy/Caddyfile` | Caddy's routing rules | Caddy is the only program the internet reaches (SDD D3). It serves the web app, sends /auth to Keycloak and the api name to Serverpod, and keeps Keycloak's admin pages closed |
| `caddy/Dockerfile` | The recipe for the Caddy image | Stock Caddy plus the rules above plus the built Flutter web app |
| `keycloak/Dockerfile` | The recipe for the Keycloak image | Keycloak's own two-stage recipe: built for PostgreSQL and the /auth path, plus LCM's realm file |
| `keycloak/realm/lcm-realm.json` | LCM's whole Keycloak configuration | Keycloak reads it on its first start, so nobody clicks through an admin console |
| `../.github/workflows/images.yml` | The build recipe GitHub runs | Builds and publishes the three images on every push to main |
| `../lcm_server/Dockerfile` | The recipe for the server image | Written by Serverpod's project generator; it belongs to the server, and the workflow builds it from the repository root |

## Settings the server reads, and where each comes from
| Setting | Set in | What it is |
|---|---|---|
| `LCM_AWS_REGION`, `LCM_RDS_INSTANCE_ID`, `LCM_PHOTO_BUCKET`, `LCM_SITE_HOST` | `compose.yaml` | Where the developer dashboard looks in AWS. Names only, no secret |
| `LCM_OPS_START_PASSPHRASE` | `.env` | Starts a stopped database from the public status page. Not set: Start and Stop are both refused |
| `LCM_KEYCLOAK_ADMIN_URL`, `LCM_KEYCLOAK_ADMIN_CLIENT_ID` | `compose.yaml` | Keycloak's private address and the name of the server's own login there |
| `LCM_KEYCLOAK_ADMIN_SECRET` | `.env` | That login's secret. Not set: deleting a student leaves their sign-in to be removed by hand |
| `LCM_MAIL_FROM` | `compose.yaml` (`.env` may override) | The sender of the email every developer gets after a destructive dashboard action. Empty: no email |
| `LCM_NOTIFICATION_QUEUE_URL`, `LCM_NOTIFICATION_DLQ_URL`, `LCM_IMAGE_QUEUE_URL`, `LCM_IMAGE_DLQ_URL` | `.env` (empty in `compose.yaml`) | The two SQS job queues and their dead-letter queues, for the dashboard's queue card. Not set: that queue shows "not set up" and is never asked. The queues come with the photos update (guide step 33) |
| `LCM_COMMIT` | the image itself | The commit the server image was built from; the build on GitHub writes it in |

The server holds no AWS key. On the machine it uses the machine's own role (guide step 25).

## Three containers today, seven in the design
`compose.yaml` starts Caddy, Serverpod and Keycloak. The SDD's other four (the MCP adapter, two general workers,
the image worker) are not written yet, so they are not in the file; no empty stand-ins run.

## Addresses
| Public address | Goes to | Port inside the private network |
|---|---|---|
| https://lcmarketplace.com | The Flutter web files inside the Caddy container | |
| https://lcmarketplace.com/auth | Keycloak | 8180 |
| https://api.lcmarketplace.com | Serverpod | 43891 |

Only Caddy publishes ports (80 and 443). The other containers are reached by their service names, `keycloak` and
`serverpod`, which Docker turns into private addresses.

## What the realm file sets, and what it leaves alone
- A realm named `lcm`. Students may sign up; the form asks for a username, a password, the school email, and a
  first and last name (SDD 7.4). The email must be verified before the account works. Forgot-password is on.
  Repeated wrong passwords lock an account for a while (Keycloak's brute-force detection, at its default settings).
- One setting that is easy to miss: Keycloak 26.8 asks for the password only after the email is verified unless told
  otherwise. The SDD's sign-up page has the password on it, so the file switches that on
  (`always_set_password_on_register_form`), which is why the two sign-up flows are listed in it.
- One client, `lcm-app`, for the Flutter web app. It has no secret, so it must use the authorization-code flow with
  PKCE. It may return only to https://lcmarketplace.com and, for work on a laptop, http://localhost:43890.
- Every access token carries the audience `lcm-api`, which the server checks (SDD 6.1).
- Mail goes through Amazon SES. The server name, port and sender are in `compose.yaml`; the user name and password
  come from the secrets file. Keycloak copies all five into its database when the realm is first created.
- Nothing else is changed from Keycloak's defaults: no password rules, no email-domain rule (the server enforces the
  school domain, SDD C5), no custom page design yet.

Keycloak imports the file only when the realm does not exist. Editing the file later does not change a running
Keycloak; step 24 of the guide shows the command that does, using the mail login as the example.

## Checked on a laptop on 2026-11-30, and not checked
Checked with the real Keycloak 26.8.2 and Caddy 2.11.9 programs, without Docker: the realm file imports in
production mode against PostgreSQL; the issuer is exactly https://lcmarketplace.com/auth/realms/lcm; a full sign-up
(form, verification email, link, signed in) works with a local mail catcher standing in for SES; a sign-in without
PKCE or with a foreign return address is refused; the token carries the `lcm-api` audience and the name and email
fields; Caddy lets the three public Keycloak path groups through and answers 404 for the admin pages, the master
realm, health and metrics; the health-check command in `compose.yaml` passes against a running Keycloak.

Not checked, because this needs Docker, GitHub or AWS: the workflow has never run; the three images have never been
built; mail through the real SES; the certificates; memory use on the 2 GiB machine.
