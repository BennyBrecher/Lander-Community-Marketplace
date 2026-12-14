# The embedder

Turns a listing or a Looking For request into a vector: a list of 768 numbers that stands for what the text
means, so "second screen for my laptop" can find "Dell 24 inch monitor" with no word in common.

Nothing here runs on LCM's machine yet. This folder holds the candidate container and the test that decides
between it and a ready-made one. The model is MongoDB/mdbr-leaf-ir (Apache-2.0), fixed to one revision.

| File | What it is |
|---|---|
| `Dockerfile`, `server.py`, `requirements.txt` | Option 1: our own container. One Python process, the small model file baked in with checksums, no internet needed once built. |
| `bench/run.sh` | Runs the test against one container image and writes its table. |
| `bench/bench.py` | Sends the texts and scores the answers. |
| `bench/report.py` | Turns the numbers into the table and the verdict. |
| `bench/listings.json` | The 473 made-up listings of the test-data college. |
| `bench/requests_list.py` | 71 made-up requests, each with the rule for which listings answer it. |
| `bench/fetch-model-for-tei.sh` | Downloads the model folder for option 2. |

Both containers answer the same call, `POST /embed {"inputs": "text"}`, so the server's code is the same
whichever wins.

## Running the test

On GitHub: Actions tab, "Embedding container test", Run workflow. About ten minutes. Open the finished run and
read its Summary page: one table per option, each ending in "Passes all four checks" or what it failed.

## The rule

An option passes with at least 40 of the 45 reworded requests found, under 300 MB of memory in use, under
50 ms for one text, and a clean start inside a 300 MB cap. If both pass, option 2 is the pick: it is less of
our own code to keep up. If only one passes, that one.

On the build Mac on 2026-12-13, option 1's code, run without Docker, found 41 of 45 at 2.1 ms a text in 94 MB.
