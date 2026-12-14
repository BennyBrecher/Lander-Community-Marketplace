# syntax=docker/dockerfile:1.7
# LCM's embedder (option 1 of the embedding test): one small Python process holding one small model.
#
# The model files are fetched once, here, while GitHub builds the image, from one fixed revision of the model's
# page, and each file's checksum is checked. A file that differs by one byte stops the build. The finished
# container downloads nothing and needs no internet.
FROM python:3.12-slim

ARG MODEL_BASE=https://huggingface.co/MongoDB/mdbr-leaf-ir/resolve/4262131b32c3182bd06e67e92ae69d7bd66e0c5c
ADD --checksum=sha256:da0e79933b9ed51798a3ae27893d3c5fa4a201126cef75586296df9b4d2c62a0 \
    ${MODEL_BASE}/tokenizer.json /model/tokenizer.json
ADD --checksum=sha256:8c08cb4ecc00bad721b117a85738c537ceb9b85b3eedc52d9c6906fddaa55718 \
    ${MODEL_BASE}/onnx/model_quantized.onnx /model/model_quantized.onnx
ADD --checksum=sha256:e77ea96a124230e23e5bac8e26c3ffe5410154973d8635673fa0220b06c13f8b \
    ${MODEL_BASE}/onnx/model_quantized.onnx_data /model/model_quantized.onnx_data

COPY requirements.txt /app/requirements.txt
RUN pip install --no-cache-dir -r /app/requirements.txt && chmod -R a+rX /model
COPY server.py /app/server.py

# Not root: the process only reads its model and answers on one port.
USER 65534:65534
ENV PYTHONUNBUFFERED=1 EMBEDDER_PORT=7070 EMBEDDER_THREADS=2
EXPOSE 7070
CMD ["python", "/app/server.py"]
