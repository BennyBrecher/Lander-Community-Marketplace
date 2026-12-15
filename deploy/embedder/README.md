# The embedder

Turns a listing or a Looking For request into a vector: a list of 768 numbers that stands for what the text
means, so "second screen for my laptop" can find "Dell 24 inch monitor" with no word in common.

LCM's embedder is Hugging Face's ready-made Text Embeddings Inference container running the model
MongoDB/mdbr-leaf-ir (Apache-2.0), fixed to one revision. It runs on LCM's own machine and calls nothing outside
it. It is not on the machine yet: the container, with the model inside, is added with the update that stores the
first embeddings. Until then this folder holds the test that chose it.

| File | What it is |
|---|---|
| `bench/run.sh` | Runs the test against one container image and writes its table. |
| `bench/bench.py` | Sends the texts and scores the answers. |
| `bench/report.py` | Turns the numbers into the table and the verdict. |
| `bench/listings.json` | The 473 made-up listings of the test-data college. |
| `bench/requests_list.py` | 71 made-up requests, each with the rule for which listings answer it. |
| `bench/fetch-model-for-tei.sh` | Downloads the model folder, one fixed revision, with checksums. |

The container answers `POST /embed {"inputs": "text"}`.

## Running the test

On GitHub: Actions tab, "Embedding container test", Run workflow. Under a minute. Open the finished run and read
its Summary page: a table ending in "Passes all four checks" or what it failed.

## The bar

At least 40 of the 45 reworded requests found, under 300 MB of memory in use, under 50 ms for one text, and a
clean start inside a 300 MB cap.

On GitHub's ARM machine on 2026-12-14: 41 of 45, 8.4 ms a text, 109 MB, and yes inside the cap. A second
candidate, a small container of our own, also passed (42 of 45, 5.1 ms, 54 MB). The ready-made one was chosen
because a mistake in our own wiring would fail silently, as slightly worse search, while its extra memory would
show at once.
