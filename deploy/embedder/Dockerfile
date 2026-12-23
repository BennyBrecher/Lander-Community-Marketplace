# LCM's embedder image: Hugging Face's Text Embeddings Inference with the model MongoDB/mdbr-leaf-ir baked in.
#
# The model is fetched while GitHub BUILDS the image (bench/fetch-model-for-tei.sh: one fixed revision, checksums
# checked), so the container on LCM's machine downloads nothing when it starts and needs no internet at all.
# Built from the repository root by .github/workflows/images.yml:
#   docker build -f deploy/embedder/Dockerfile deploy/embedder
# The server reaches it at http://embedder:7070 on Compose's private network (deploy/compose.yaml); it has no
# public port. 7070 is the container's own private port, the one the bench always used.

# 1. Fetch the model folder with the same script the embedding test uses.
FROM alpine:3.22 AS model
RUN apk add --no-cache bash curl coreutils
COPY bench/fetch-model-for-tei.sh /fetch-model-for-tei.sh
RUN bash /fetch-model-for-tei.sh /model

# 2. The ready-made server, the same version as the test's and the build Mac's (1.10, for ARM processors).
FROM ghcr.io/huggingface/text-embeddings-inference:cpu-arm64-1.10
COPY --from=model /model /model
# Never reach Hugging Face's site: the model is already here.
ENV HF_HUB_OFFLINE=1
CMD ["--model-id", "/model", "--port", "7070", "--hostname", "0.0.0.0"]
