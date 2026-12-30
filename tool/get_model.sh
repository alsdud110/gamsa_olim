#!/bin/sh
# EmbeddingGemma 2 텍스트 전용 모델 받기 (Apache 2.0, 약 165MB)
cd "$(dirname "$0")/.." && mkdir -p assets/model
curl -L --fail -o assets/model/embeddinggemma-2-text-270m.litertlm https://huggingface.co/litert-community/embeddinggemma-2-text-270m-litert-lm/resolve/9be6e8b90982095dc05c2bd162e4b954ee4dbac7/embeddinggemma-2-text-270m.litertlm
