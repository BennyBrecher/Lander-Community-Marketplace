"""The embedding test: asks a running embedder for vectors and scores them.

It sends the 473 made-up listings of LCM's test-data college and the first set of the Looking For requests of
requests.json (the 132 its pass mark was set on; only the 64 of them that a listing answers are scored here; the
293 added later are for the server's matching measurement), one text per call, then answers three questions about
the container it was pointed at:

  1. Does it find the right listing?  For each of the 45 requests worded differently from the listing they
     want, is a right listing among the five nearest? (41 of 45 on the build Mac, 2026-12-12.)
  2. How long does one text take?     Median and slowest-in-twenty, in milliseconds.
  3. How big are the vectors?         768 numbers each is what the side table is planned for.

Memory is read by the workflow from Docker, not here. Standard library only, so it runs on any Python 3.

    python3 bench.py http://127.0.0.1:7070 "label for the report"
"""
import json
import math
import os
import statistics
import sys
import time
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from requests_list import Q  # noqa: E402  (kind, request text, rule that says which listings answer it)

# The model's own instruction for a search request; listings are sent as they are.
REQUEST_PREFIX = "Represent this sentence for searching relevant passages: "


def embed(base: str, text: str) -> list:
    body = json.dumps({"inputs": text}).encode()
    req = urllib.request.Request(base + "/embed", data=body, headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=60) as r:
        out = json.load(r)
    v = out[0]
    n = math.sqrt(sum(x * x for x in v)) or 1.0
    return [x / n for x in v]


def timed(base: str, texts: list) -> tuple:
    vectors, ms = [], []
    for t in texts:
        start = time.perf_counter()
        vectors.append(embed(base, t))
        ms.append((time.perf_counter() - start) * 1000)
    return vectors, ms


def main() -> int:
    base = sys.argv[1].rstrip("/")
    label = sys.argv[2] if len(sys.argv) > 2 else base
    listings = json.load(open(os.path.join(HERE, "listings.json")))
    embed(base, "warm up")
    embed(base, "warm up again")
    limit = int(os.environ.get("BENCH_LIMIT", "0"))   # the short second pass sends only the first few listings
    if limit:
        listings = listings[:limit]
    docs, doc_ms = timed(base, [f'{l["title"]}. {l["description"]}' for l in listings])
    reqs, req_ms = timed(base, [REQUEST_PREFIX + q for _, q, _ in Q])

    hits = {"P": 0, "L": 0, "T": 0}
    totals = {"P": 0, "L": 0, "T": 0}
    misses = []
    for (kind, text, rule), qv in zip(Q, reqs):
        if rule is None:
            continue   # nothing on the board answers these; they are for the "no match" rule, scored elsewhere
        right = {i for i, l in enumerate(listings) if rule(l)}
        scores = [sum(a * b for a, b in zip(qv, dv)) for dv in docs]
        top5 = sorted(range(len(docs)), key=lambda i: (-scores[i], i))[:5]
        totals[kind] += 1
        if any(i in right for i in top5):
            hits[kind] += 1
        elif kind == "P":
            misses.append(text)

    all_ms = doc_ms + req_ms
    result = {
        "label": label,
        "numbers_per_vector": len(docs[0]),
        "reworded_found": hits["P"], "reworded_total": totals["P"],
        "same_words_found": hits["L"], "same_words_total": totals["L"],
        "typos_found": hits["T"], "typos_total": totals["T"],
        "ms_median": round(statistics.median(all_ms), 1),
        "ms_slowest_in_20": round(sorted(all_ms)[int(len(all_ms) * 0.95)], 1),
        "texts_sent": len(all_ms),
        "reworded_missed": misses,
    }
    print(json.dumps(result, indent=1))
    out = os.environ.get("BENCH_OUT")
    if out:
        json.dump(result, open(out, "w"))
    return 0


if __name__ == "__main__":
    sys.exit(main())
