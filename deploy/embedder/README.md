# The embedder

Turns a listing, a service or a Looking For request into a vector: a list of 768 numbers that stands for what the
text means, so "second screen for my laptop" can find "Dell 24 inch monitor" with no word in common.

LCM's embedder is Hugging Face's ready-made Text Embeddings Inference container running the model
MongoDB/mdbr-leaf-ir (Apache-2.0), fixed to one revision. It runs on LCM's own machine and calls nothing outside
it. The container answers `POST /embed {"inputs": ["text", ...], "truncate": true}` with one vector per text.

## How the server uses it

Every comparison gives a **match score**: how close in meaning a request and a listing or service are (0 to 1),
*minus* how close the request is to posts in general (its floor: a short product word like "kindle" sits close to
everything, a long sentence close to nothing), *plus* a head start when the thing is in the top-level category the
student picked, *minus* the same when it is the other kind of thing (an item for a request filed under services).
A thing that only matches what a request is FOR (the AirPods, when the request is "a case for my airpods") is
never a match. Every number is a rule on the dashboard's Rules page, under Matching.

- **The "Already on LCM?" check** (`lookingFor.findAnswers`, which now also takes the category picked on the
  form): the draft's title, and its title with its details, are embedded in one call and averaged into one vector,
  which is compared with the stored vectors of the college's available listings and services. Things at or above
  `matching.answer_score` (0.21) are shown, best first, five at most, and only those within
  `matching.answer_spread` (0.06) of the best. Nothing that close: nothing is shown and the app posts straight
  away. The student can always post anyway.
- **"N students are looking for this"** (`lookingFor.findRequestsFor`): right after a student posts a listing, the
  open requests of other students it may answer, at `matching.seller_score` (0.25), five at most.
- **The match alert**: when a listing is posted, or a service is approved, each student whose open request it may
  answer at `matching.alert_score` (0.30) gets one notice (kind `request_match`). Once per request and thing, at
  most `matching.alerts_per_day` (5) a day per student, never for their own posts.
- **When the embedder is down** the check and the seller's list fall back to a strict word rule (most of the
  request title's words must be in the listing's title, and with a category picked the listing must be in its
  top-level category), no alert is sent, and posting is never held up. The filler sends the alerts that were due
  once the embedder is back, for anything posted in the last day.
- **Keeping vectors up to date**: after a listing, service or request is created or edited, its vector is made in
  the background once the write has committed. A filler embeds anything missing shortly after the server starts
  and every ten minutes; a developer can run it and see the counts from the dashboard (`admin.runMatchingFill`,
  `admin.getMatchingStatus`). The vectors live in one table, `embedding`.
- The exact texts embedded are in `lcm_server/lib/src/matching/embedding_texts.dart`, and the fixed posts a
  request's floor is measured against in `matching/yardstick.dart`. The bars were measured on those; change one
  and measure again.

## The container

| File | What it is |
|---|---|
| `Dockerfile` | The image: the ready-made server (`cpu-arm64-1.10`) with the model folder copied in at build time. |
| `../compose.yaml`, service `embedder` | Runs it on the machine: no public port, a 300 MB memory cap, a health check. The server reaches it at `http://embedder:7070` (`LCM_EMBEDDER_URL`). |
| `../../.github/workflows/images.yml`, job `embedder` | Builds and publishes `ghcr.io/bennybrecher/lcm-embedder` on an ARM runner, beside the other images. |

The model is downloaded while GitHub builds the image, by `bench/fetch-model-for-tei.sh` (one fixed revision, with
checksums), so the container downloads nothing when it starts. On a laptop the same model folder runs with the
Homebrew build of the same version: `text-embeddings-router --model-id <model folder> --port <ports.embedder_local>
--hostname 127.0.0.1` (the port is in `project-config.json`).

## The tests

| File | What it is |
|---|---|
| `bench/run.sh` | Runs the container test against one container image and writes its table. |
| `bench/bench.py` | Sends the texts and scores the answers (listings only). |
| `bench/report.py` | Turns the numbers into the table and the verdict. |
| `bench/listings.json` | The 473 made-up listings of the test-data college. |
| `bench/services.json` | 24 made-up student services (barbers, tutoring, tailoring, repairs, food, moving). |
| `bench/requests.json` | 425 made-up requests (the 132 of the first measurement and 293 added for the second), each with a title, details, the category a student would pick, and the rule for which listings and services answer it. 146 have no answer, most of them near-misses: an accessory of something listed, a sibling of it, or an item where only a service is listed. Each is dealt to a tuning half or a held-out half. |
| `bench/split_requests.py` | Dealt the requests to the two halves once, at random with a fixed seed, balanced by kind. |
| `bench/requests_list.py` | Reads the first set of `requests.json` for `bench.py`, so the container test keeps the list its pass mark was set on. |
| `bench/fetch-model-for-tei.sh` | Downloads the model folder, one fixed revision, with checksums. |

**The container test** (GitHub: Actions tab, "Embedding container test", Run workflow): at least 40 of the 45
reworded requests found, under 300 MB of memory in use, under 50 ms for one text, and a clean start inside a 300 MB
cap. On GitHub's ARM machine on 2026-12-14: 41 of 45, 8.4 ms a text, 109 MB, and yes inside the cap. A second
candidate, a small container of our own, also passed (42 of 45, 5.1 ms, 54 MB). The ready-made one was chosen
because a mistake in our own wiring would fail silently, as slightly worse search, while its extra memory would
show at once.

**The matching measurement** goes through the server's own code: it loads the listings and services above into a
scratch college of the test database, embeds them with a running embedder, and sends every request of one half to
the real `findAnswers` with its title, details and category, under each setting of the rules. It prints three
numbers for each: of the requests with a true answer, how many were shown one; of the requests with none, how many
were shown anything; and what share of everything shown was right. The seller's list and the alert are measured
the same way in the other direction. Rules and numbers are chosen on the tuning half; the held-out half is
measured once, at the end. From `lcm_server`:

```
LCM_BENCH_EMBEDDER_URL=http://127.0.0.1:<ports.embedder_local> bash tool/postgres18.sh test test/integration/matching_bench_test.dart -r expanded
```

`LCM_BENCH_HALF=held` measures the held-out half (the short final table); `LCM_BENCH_OUT=<file>` also writes the
tables to a file.

On this Mac on 2026-12-16, with every rule as set:

| | found (a true answer shown) | false alarms (shown something, nothing answers) | right, of everything shown |
|---|---|---|---|
| **Held-out half** (139 with an answer, 73 with none), measured once | | | |
| The old any-word rule | 111 of 139 | 70 of 73 | 17% |
| The first engine, one bar of 0.41 | 106 of 139 | 22 of 73 | 48% |
| The check now | 116 of 139 | 24 of 73 | 62% |
| The check now, the app not sending the category | 100 of 139 | 16 of 73 | 71% |
| Embedder down: the word fallback | 61 of 139 | 8 of 73 | 81% |
| The seller's list (requests reached) | 104 of 139 | 15 of 73 | 50% |
| The match alert (requests told) | 75 of 139 | 5 of 73 | 72% |
| **Tuning half** (140 and 73), where the numbers were chosen | | | |
| The old any-word rule | 106 of 140 | 68 of 73 | 16% |
| The first engine, one bar of 0.41 | 104 of 140 | 22 of 73 | 53% |
| The check now | 119 of 140 | 17 of 73 | 71% |
| The match alert | 71 of 140 | 0 of 73 | 80% |

The tuning half flatters the choices made on it; the held-out half is the fairer reading, and it is 212 requests:
a rough guide, not a precise one. What still goes wrong: loosely worded requests whose answer scores low ("light
for my desk" for a lamp), misspellings (10 of the 16 in the set are found), and siblings of a listed thing that
the model cannot tell apart (hockey tickets for football tickets, a ping pong table for paddles).
