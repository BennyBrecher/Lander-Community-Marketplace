# LCM's Keycloak image (SDD D6 and 10.1): sign-up, sign-in, email verification, password reset.
# This is Keycloak's own documented two-stage recipe ("Running Keycloak in a container"). Stage one makes the
# choices Keycloak can only make at build time; stage two is the image that runs.
# One number to change at an upgrade. 26.8.2 was Keycloak's current release on 2026-11-30.
ARG KEYCLOAK_VERSION=26.8.2

# ---- Stage one: build ----
FROM quay.io/keycloak/keycloak:${KEYCLOAK_VERSION} AS builder
# The four choices that are fixed when Keycloak is built. A built Keycloak remembers them, so stage two does not
# repeat them (checked on a laptop with this version: started with none of them set, it still served under /auth).
# Its tables live in PostgreSQL: the keycloak database on RDS (SDD D15).
ENV KC_DB=postgres
# Health pages for Docker's own check. Keycloak serves them on a separate port (9000) that nothing outside sees.
ENV KC_HEALTH_ENABLED=true
# Every Keycloak address starts with /auth, because Keycloak shares the site's address with the app (SDD 10.2).
ENV KC_HTTP_RELATIVE_PATH=/auth
# One Keycloak container, so no cluster: its short-lived caches stay inside this one process.
ENV KC_CACHE=local
RUN /opt/keycloak/bin/kc.sh build

# ---- Stage two: the image that runs ----
FROM quay.io/keycloak/keycloak:${KEYCLOAK_VERSION}
COPY --from=builder /opt/keycloak/ /opt/keycloak/
# The realm file is LCM's whole Keycloak configuration. Keycloak reads this folder on its first start only:
# once the realm named lcm exists in the database, later starts skip the file and keep every account.
COPY --chown=keycloak:keycloak realm/lcm-realm.json /opt/keycloak/data/import/lcm-realm.json

# Caddy holds the HTTPS certificate, so inside the private Docker network Keycloak speaks plain HTTP on port 8180.
ENV KC_HTTP_ENABLED=true
ENV KC_HTTP_PORT=8180
# Caddy tells Keycloak the visitor's real address and that the visitor used HTTPS, in X-Forwarded headers.
ENV KC_PROXY_HEADERS=xforwarded
# At most 10 database connections instead of Keycloak's default 100, so RDS's small limit is shared (SDD D14).
ENV KC_DB_POOL_MAX_SIZE=10

# The public address, the database location, the passwords and the mail login come from compose.yaml and the
# env file on the machine, never from this image.
ENTRYPOINT ["/opt/keycloak/bin/kc.sh"]
# start: production mode. --optimized: use the build from stage one instead of rebuilding at every start.
# --import-realm: read the realm file above if the realm does not exist yet.
CMD ["start", "--optimized", "--import-realm"]
