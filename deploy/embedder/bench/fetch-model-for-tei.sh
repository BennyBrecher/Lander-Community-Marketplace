#!/usr/bin/env bash
# fetch-model-for-tei.sh <folder> — downloads the model's whole folder for option 2 (Text Embeddings Inference),
# from the same fixed revision the option 1 image is built from, and checks the big files' checksums.
set -euo pipefail
DEST="$1"
BASE="https://huggingface.co/MongoDB/mdbr-leaf-ir/resolve/4262131b32c3182bd06e67e92ae69d7bd66e0c5c"
mkdir -p "$DEST/1_Pooling" "$DEST/2_Dense" "$DEST/onnx"
for f in config.json tokenizer.json tokenizer_config.json special_tokens_map.json vocab.txt modules.json \
         sentence_bert_config.json config_sentence_transformers.json 1_Pooling/config.json 2_Dense/config.json \
         2_Dense/model.safetensors model.safetensors onnx/model.onnx onnx/model.onnx_data; do
  curl -fsSL --retry 3 --retry-delay 5 -o "$DEST/$f" "$BASE/$f"
done
cd "$DEST"
sha256sum -c - <<'SUMS'
da0e79933b9ed51798a3ae27893d3c5fa4a201126cef75586296df9b4d2c62a0  tokenizer.json
b3e7c0e1ef65e39a5ef1ca3bc5e4aef5feafb6e204bd161503145ed062f12c69  2_Dense/model.safetensors
82691b5531ec8323546aa2246f8a5de073aff3bd0d7d98bec0619d2e51ee1297  model.safetensors
9546f40fdbf194103951b7dd3bbf82a14489cab8cc55e9540c13f1dce957573f  onnx/model.onnx
c509bc3c7759c3d851cf610b02b47908e5456f334c19743fa74b1a4cee8fdc27  onnx/model.onnx_data
SUMS
