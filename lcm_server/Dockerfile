# The recipe for LCM's server image (SDD 10.1, the Serverpod API container). It follows the Dockerfile that
# `serverpod create` writes; LCM's changes are the pinned versions, LCM's port and one image for one job.
#
# Build from the repository root, so the build can see pubspec.lock beside lcm_server:
#   docker build -f lcm_server/Dockerfile .

# ---- Stage 1: compile. This stage has the whole Dart SDK and is thrown away after the build. ----
FROM dart:3.13.2 AS build

# A workspace holding only the server, so `dart pub get` uses the versions locked in pubspec.lock.
WORKDIR /app
COPY pubspec.lock .
COPY lcm_server lcm_server
RUN printf '%s\n' \
  'name: _' \
  'environment:' \
  '  sdk: ^3.12.2' \
  'workspace:' \
  '  - lcm_server' \
  > pubspec.yaml
RUN dart pub get

# Compile the server into one native program. It is built for the chip of the machine running this build, so
# the image must be built on ARM for LCM's ARM (t4g) EC2 machine.
WORKDIR /app/lcm_server
RUN dart build cli --target bin/main.dart --output build
RUN mv build/bundle/bin/main build/bundle/bin/server

# The copy steps below fail on a missing folder, so make sure each exists.
RUN mkdir -p config migrations

# ---- Stage 2: the image that runs. Only the compiled program and the files it reads at start. ----
FROM alpine:3.24
WORKDIR /app

# How the server starts. The Compose file sets the rest (database address, passwords, Keycloak) from the
# environment file on the machine.
ENV runmode=production
ENV serverid=default
ENV logging=normal
ENV role=monolith

# Which commit this image was built from. The build on GitHub passes it in (--build-arg LCM_COMMIT=...), and
# the developer dashboard shows it beside the newest commit on GitHub. Left out, the dashboard says "unknown".
ARG LCM_COMMIT=""
ENV LCM_COMMIT=$LCM_COMMIT

# The few system libraries a compiled Dart program needs, taken from the Dart image.
COPY --from=build /runtime/ /

# The compiled server and its native libraries.
COPY --from=build /app/lcm_server/build/bundle/ ./

# Settings (config/production.yaml; no passwords file is ever in the image) and the database migrations the
# server applies at start.
COPY --from=build /app/lcm_server/config/ config/
COPY --from=build /app/lcm_server/migrations/ migrations/

# The API port (project-config.json, ports.api). Only Caddy reaches it, over the private Docker network.
EXPOSE 43891

ENTRYPOINT ./bin/server --mode=$runmode --server-id=$serverid --logging=$logging --role=$role
