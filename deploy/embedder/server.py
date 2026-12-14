"""LCM's embedder: turns a piece of text into a list of numbers (a vector) that stands for its meaning.

One small web server and nothing else. It speaks the same two calls as Hugging Face's Text Embeddings
Inference, so the LCM server does not care which of the two containers answers:

    GET  /health                    200 once the model is loaded
    POST /embed  {"inputs": "text"}            ->  [[0.01, -0.02, ...]]
    POST /embed  {"inputs": ["one", "two"]}    ->  [[...], [...]]

The model is MongoDB/mdbr-leaf-ir (Apache-2.0), the small quantized file, baked into the image at build time.
Nothing is downloaded when the container starts and it never calls out to the internet.
"""
import json
import os
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from threading import Lock

import numpy as np
import onnxruntime as ort
from tokenizers import Tokenizer

MODEL_DIR = os.environ.get("EMBEDDER_MODEL_DIR", "/model")
PORT = int(os.environ.get("EMBEDDER_PORT", "7070"))
HOST = os.environ.get("EMBEDDER_HOST", "0.0.0.0")   # inside its container; compose gives it no public port
THREADS = int(os.environ.get("EMBEDDER_THREADS", "2"))
MAX_TOKENS = 256          # a listing or a request is a few sentences; longer text is cut here
MAX_TEXTS = 32            # texts in one call
MAX_BODY = 256 * 1024     # bytes in one call

tokenizer = Tokenizer.from_file(os.path.join(MODEL_DIR, "tokenizer.json"))
tokenizer.no_padding()
tokenizer.enable_truncation(max_length=MAX_TOKENS)
options = ort.SessionOptions()
options.intra_op_num_threads = THREADS
options.inter_op_num_threads = 1
session = ort.InferenceSession(
    os.path.join(MODEL_DIR, "model_quantized.onnx"), options, providers=["CPUExecutionProvider"]
)
INPUTS = [i.name for i in session.get_inputs()]
OUTPUTS = [o.name for o in session.get_outputs()]
if "sentence_embedding" not in OUTPUTS:
    sys.exit("embedder: this model file has no sentence_embedding output; wrong file in " + MODEL_DIR)
lock = Lock()  # one text at a time: the machine has two cores and the model already uses both


def embed(text: str) -> list:
    enc = tokenizer.encode(text)
    feed = {
        "input_ids": np.array([enc.ids], np.int64),
        "attention_mask": np.array([enc.attention_mask], np.int64),
    }
    if "token_type_ids" in INPUTS:
        feed["token_type_ids"] = np.zeros((1, len(enc.ids)), np.int64)
    with lock:
        out = dict(zip(OUTPUTS, session.run(None, feed)))
    v = out["sentence_embedding"][0]
    v = v / (np.linalg.norm(v) + 1e-12)   # length 1, so "how alike" is a plain dot product
    return [round(float(x), 6) for x in v]


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def _send(self, code: int, body) -> None:
        raw = json.dumps(body, separators=(",", ":")).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(raw)))
        self.end_headers()
        self.wfile.write(raw)

    def do_GET(self):
        if self.path == "/health":
            self._send(200, {"ok": True})
        else:
            self._send(404, {"error": "not found"})

    def do_POST(self):
        if self.path != "/embed":
            return self._send(404, {"error": "not found"})
        try:
            length = int(self.headers.get("Content-Length", "0"))
            if length <= 0 or length > MAX_BODY:
                return self._send(413, {"error": "the request is empty or too large"})
            inputs = json.loads(self.rfile.read(length)).get("inputs")
            texts = [inputs] if isinstance(inputs, str) else inputs
            if not isinstance(texts, list) or not texts or len(texts) > MAX_TEXTS:
                return self._send(422, {"error": "inputs must be a text or a list of 1 to %d texts" % MAX_TEXTS})
            if not all(isinstance(t, str) and t.strip() for t in texts):
                return self._send(422, {"error": "every input must be a non-empty text"})
            self._send(200, [embed(t) for t in texts])
        except (ValueError, AttributeError):
            self._send(400, {"error": "the body must be JSON like {\"inputs\": \"text\"}"})

    def log_message(self, *_):   # no line per request: the texts are students' words
        pass


if __name__ == "__main__":
    embed("warm up")
    print("embedder: ready on port %d, %d-number vectors" % (PORT, len(embed("warm up again"))), flush=True)
    ThreadingHTTPServer((HOST, PORT), Handler).serve_forever()
