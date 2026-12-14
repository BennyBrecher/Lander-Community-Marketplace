#!/usr/bin/env bash
# run.sh — the embedding test for ONE container image. Used by .github/workflows/embed-bench.yml.
#
#   run.sh "<label for the report>" <image> [docker run options ...] [-- options for the container ...]
#
# Pass 1: start the container with two processor cores and no memory cap, send every text, score the answers,
#         read how much memory it used.
# Pass 2: start it again inside the 300 MB cap planned for LCM's machine and send a short batch, to see whether
#         it survives there.
# Then report.py writes the table onto the workflow run's Summary page.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LABEL="$1"; IMAGE="$2"; shift 2
DOCKER_ARGS=(); CMD_ARGS=()
while [ $# -gt 0 ]; do
  if [ "$1" = "--" ]; then shift; CMD_ARGS=("$@"); break; fi
  DOCKER_ARGS+=("$1"); shift
done
PORT=7070
URL="http://127.0.0.1:$PORT"
CAP_MB=300

start() {  # start [extra docker options ...]
  docker rm -f embedder >/dev/null 2>&1 || true
  docker run -d --name embedder --cpus=2 "$@" -p "127.0.0.1:$PORT:$PORT" \
    ${DOCKER_ARGS[@]+"${DOCKER_ARGS[@]}"} "$IMAGE" ${CMD_ARGS[@]+"${CMD_ARGS[@]}"} >/dev/null
}
wait_ready() {  # up to three minutes; gives up at once if the container died
  for _ in $(seq 1 90); do
    curl -fs "$URL/health" >/dev/null 2>&1 && return 0
    [ "$(docker inspect -f '{{.State.Running}}' embedder 2>/dev/null)" = "true" ] || return 1
    sleep 2
  done
  return 1
}
fail() {  # the container never answered: put its last lines on the Summary page and stop
  {
    echo "### $LABEL"
    echo
    echo "**It did not start.** $1 The container's last lines:"
    echo
    echo '```'
    docker logs --tail 40 embedder 2>&1
    echo '```'
  } >> "${GITHUB_STEP_SUMMARY:-/dev/stdout}"
  exit 1
}

# ---- pass 1: no memory cap ----
started=$(date +%s.%N)
start || fail "Docker could not start it."
wait_ready || fail "It never answered on /health."
ready=$(date +%s.%N)
BENCH_OUT="$PWD/result.json" python3 "$HERE/bench.py" "$URL" "$LABEL" || fail "The test could not finish."
MEM_NOW="$(docker stats --no-stream --format '{{.MemUsage}}' embedder | awk '{print $1}')"
ID="$(docker inspect -f '{{.Id}}' embedder)"
MEM_PEAK="$(sudo cat "/sys/fs/cgroup/system.slice/docker-$ID.scope/memory.peak" 2>/dev/null || echo "")"
IMAGE_BYTES="$(docker image inspect -f '{{.Size}}' "$IMAGE" 2>/dev/null || echo "")"
START_S="$(python3 -c "print(round($ready - $started, 1))")"

# ---- pass 2: inside the cap ----
CAPPED="no"
if start --memory="${CAP_MB}m" --memory-swap="${CAP_MB}m" && wait_ready \
    && BENCH_LIMIT=60 python3 "$HERE/bench.py" "$URL" "$LABEL (capped)" >/dev/null 2>&1 \
    && [ "$(docker inspect -f '{{.State.OOMKilled}}' embedder)" = "false" ] \
    && [ "$(docker inspect -f '{{.State.Running}}' embedder)" = "true" ]; then
  CAPPED="yes"
fi
docker rm -f embedder >/dev/null 2>&1 || true

python3 "$HERE/report.py" result.json "$MEM_NOW" "$MEM_PEAK" "$IMAGE_BYTES" "$START_S" "$CAPPED" "$CAP_MB" \
  | tee -a "${GITHUB_STEP_SUMMARY:-/dev/null}"
