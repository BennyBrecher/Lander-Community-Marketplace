#!/usr/bin/env bash
# postgres18.sh — the one PostgreSQL every local run of LCM's server uses: version 18, the major version RDS runs.
#
# Why: Serverpod can start a PostgreSQL by itself, but Serverpod 4.1 can only start version 16. LCM switched that
# off (config/development.yaml and config/test.yaml name a port and no dataPath), so a laptop, GitHub and
# production all run the same major version. This script starts and stops the laptop's one.
#
#   bash tool/postgres18.sh test                  start it, run every test (`dart test`), stop it
#   bash tool/postgres18.sh test test/integration/admin_test.dart     one file; what follows "test" goes to dart test
#   bash tool/postgres18.sh run <command...>      start it, run the command from this folder (the server, say), stop it
#   bash tool/postgres18.sh start                 start it and leave it running
#   bash tool/postgres18.sh stop                  stop it
#   bash tool/postgres18.sh status                say whether it is running, and its version
#
# Needs PostgreSQL 18 on this computer. On a Mac: `brew install postgresql@18`. Anywhere else: set LCM_PG18_BIN to
# the bin folder of a PostgreSQL 18. It is never installed as a background service: it runs only between start and
# stop, listens on localhost only, and checks no password (safe only because nothing off this computer can reach
# it). Its rows are local ones, the databases lcm (a server run on this laptop) and lcm_test (the tests), kept in
# .serverpod/postgres18/, which git ignores. It runs with fsync off for speed, so a power cut can cost it those
# rows; nothing in it is worth keeping. The port is the one config/test.yaml names.
#
# "test" and "run" stop it again only if they started it. Two of them at once share it, and the one that started
# it stops it when it ends, so do not run two at once.
set -uo pipefail
SERVER="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HOME_DIR="$SERVER/.serverpod/postgres18"
DATA="$HOME_DIR/data"
LOG="$HOME_DIR/postgres.log"
DATABASES="lcm lcm_test"
export LANG="${LANG:-en_US.UTF-8}"

say() { echo "postgres18: $*" >&2; }

usage() {
  say "use: bash tool/postgres18.sh test [dart test arguments] | run <command...> | start | stop | status"
  exit 2
}

# The port: the "port:" line under "database:" in config/test.yaml (config/development.yaml names the same one).
PORT="$(awk '/^database:/ {inside = 1; next} /^[^ #]/ {inside = 0} inside && $1 == "port:" {print $2; exit}' \
  "$SERVER/config/test.yaml")"
case "$PORT" in
  '' | *[!0-9]*) say "could not read the database port from config/test.yaml"; exit 2 ;;
esac

# Where PostgreSQL 18's programs are: LCM_PG18_BIN, else Homebrew's postgresql@18, else whatever is on the PATH.
BIN="${LCM_PG18_BIN:-}"
if [ -z "$BIN" ] && command -v brew >/dev/null 2>&1; then
  prefix="$(brew --prefix postgresql@18 2>/dev/null || true)"
  if [ -n "$prefix" ] && [ -x "$prefix/bin/pg_ctl" ]; then BIN="$prefix/bin"; fi
fi
if [ -z "$BIN" ] && command -v pg_ctl >/dev/null 2>&1; then
  BIN="$(dirname "$(command -v pg_ctl)")"
fi
if [ -z "$BIN" ] || [ ! -x "$BIN/pg_ctl" ]; then
  say "PostgreSQL 18 was not found. On a Mac: brew install postgresql@18. Elsewhere: set LCM_PG18_BIN to its bin folder."
  exit 2
fi
case "$("$BIN/postgres" --version)" in
  *" 18."*) ;;
  *) say "$BIN holds $("$BIN/postgres" --version), not PostgreSQL 18. LCM's local runs use 18 only."; exit 2 ;;
esac

is_running() { [ -f "$DATA/PG_VERSION" ] && "$BIN/pg_ctl" -D "$DATA" status >/dev/null 2>&1; }

version() { "$BIN/psql" -h localhost -p "$PORT" -U postgres -d postgres -Atc 'show server_version'; }

STARTED_HERE=0

start() {
  mkdir -p "$HOME_DIR"
  if [ ! -f "$DATA/PG_VERSION" ]; then
    # A new, empty data folder. "trust" means no password is checked.
    "$BIN/initdb" -D "$DATA" -U postgres --auth=trust -E UTF8 --locale=en_US.UTF-8 >/dev/null || return 2
  fi
  if ! is_running; then
    if ! "$BIN/pg_ctl" -D "$DATA" -l "$LOG" -w -t 30 \
        -o "-p $PORT -c listen_addresses=localhost -c unix_socket_directories='' -c fsync=off -c max_connections=200" \
        start >/dev/null; then
      say "PostgreSQL 18 did not start. Its log: $LOG"
      return 2
    fi
    STARTED_HERE=1
  fi
  local database
  for database in $DATABASES; do
    "$BIN/psql" -h localhost -p "$PORT" -U postgres -d postgres -Atc \
      "select 1 from pg_database where datname = '$database'" | grep -q 1 \
      || "$BIN/createdb" -h localhost -p "$PORT" -U postgres "$database" || return 2
  done
  say "PostgreSQL $(version) is running on port $PORT"
}

stop() { "$BIN/pg_ctl" -D "$DATA" stop -m fast >/dev/null 2>&1 || true; }

stop_if_started_here() { if [ "$STARTED_HERE" = 1 ]; then stop; fi; }

# Starts it, runs "$@" from the server's folder, stops it again whatever the command did, and ends with the
# command's own result.
with_postgres() {
  trap stop_if_started_here EXIT
  start || exit 2
  cd "$SERVER" || exit 2
  "$@"
  exit $?
}

[ $# -ge 1 ] || usage
action="$1"
shift
case "$action" in
  test) with_postgres dart test "$@" ;;
  run)
    [ $# -ge 1 ] || usage
    with_postgres "$@"
    ;;
  start) start || exit 2 ;;
  stop)
    stop
    say "stopped"
    ;;
  status)
    if is_running; then say "PostgreSQL $(version) is running on port $PORT"; else say "not running"; fi
    ;;
  *) usage ;;
esac
