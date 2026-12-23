# Looking For requests as a student would type them, each with the rule that decides which of the 473 demo
# listings truly answer it. kind: P = the request uses different words than the listing, L = the words match,
# T = misspelled, N = nothing on the board answers it.
#
# The requests and their rules live in requests.json, which the server's matching test reads too, so the Python
# bench and the Dart measurement can never drift apart. This file turns the first set into Q, the list bench.py reads:
# (kind, text, rule over listings or None). A request that only a service answers (services.json) has no rule
# over listings here, so bench.py, which scores listings alone, skips it as it skips the N requests.
import json
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))


def _alternative(alt):
    title = re.compile(alt["title"], re.I) if alt.get("title") else None
    no = re.compile(alt["not"], re.I) if alt.get("not") else None
    cat = alt.get("category")
    return lambda l: (title is None or bool(title.search(l["title"]))) and (cat is None or l["category"] == cat) \
        and not (no and no.search(l["title"]))


def rule(alternatives):
    """A listing answers when any one alternative matches it; None when no listing answers."""
    if alternatives is None:
        return None
    alts = [_alternative(a) for a in alternatives]
    return lambda l: any(a(l) for a in alts)


REQUESTS = json.load(open(os.path.join(HERE, "requests.json"), encoding="utf-8"))["requests"]
# bench.py (the container test) keeps to the first set, the 132 requests its pass mark was set on. The requests
# added later (set 2) are for the server's matching measurement, which reads requests.json itself.
Q = [(r["kind"], r["text"], rule(r["listings"])) for r in REQUESTS if r.get("set", 1) == 1]
