"""Assigns every request of requests.json to the tuning half or the held-out half, once.

Rules and numbers are chosen on the tuning half only; the held-out half is measured once, at the end. The split is
random with a fixed seed and balanced: within each group of requests of the same kind (P, L, T, N), answered by
the same kind of thing (a listing, a service, nothing) and, for N, the same sort of near-miss, the requests are
shuffled and dealt out in turn. The result is written into the file (the field "half"), so the Python and the Dart
measurements read the same halves and a later run of this script changes nothing.

    python3 split_requests.py            # refuses if the file is already split
"""
import json
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
PATH = os.path.join(HERE, "requests.json")
SEED = 20261216


def main() -> int:
    data = json.load(open(PATH, encoding="utf-8"))
    requests = data["requests"]
    if any("half" in r for r in requests):
        print("requests.json is already split; the halves are fixed.")
        return 1
    groups = {}
    for r in requests:
        answered_by = "service" if r["services"] else "listing" if r["listings"] else "nothing"
        groups.setdefault((r["kind"], answered_by, r.get("near", "")), []).append(r)
    rng = random.Random(SEED)
    turn = 0   # carries over between groups, so odd-sized groups do not all favour one half
    for key in sorted(groups):
        members = sorted(groups[key], key=lambda r: r["id"])
        rng.shuffle(members)
        for r in members:
            r["half"] = "tune" if turn % 2 == 0 else "held"
            turn += 1
    json.dump(data, open(PATH, "w", encoding="utf-8"), indent=1, ensure_ascii=False)
    open(PATH, "a").write("\n")
    for half in ("tune", "held"):
        rs = [r for r in requests if r["half"] == half]
        print(half, len(rs), "with an answer", sum(1 for r in rs if r["kind"] != "N"),
              "of them a service", sum(1 for r in rs if r["services"]),
              "with none", sum(1 for r in rs if r["kind"] == "N"))
    return 0


if __name__ == "__main__":
    sys.exit(main())
