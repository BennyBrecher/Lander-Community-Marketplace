# LCM's Caddy image (SDD 10.1, table T-containers: "Flutter files, HTTPS and WSS, routing").
# It is the stock Caddy image plus two things: LCM's routing rules and the built Flutter web app.
# The GitHub workflow builds the web app first and puts it in the folder web/ beside this file, so this
# recipe only copies files; nothing is compiled here.
FROM caddy:2.11.9-alpine

COPY Caddyfile /etc/caddy/Caddyfile
COPY web/ /srv/web/

# Fail the image build, instead of the live site, if the routing rules have a mistake in them.
RUN caddy validate --config /etc/caddy/Caddyfile --adapter caddyfile
