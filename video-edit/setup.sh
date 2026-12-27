#!/usr/bin/env bash
# 영상편집 도구 설치: ffmpeg, Cohere Transcribe 2, HyperFrames, 자막 폰트(Jua)
set -euo pipefail
cd "$(dirname "$0")"

if ! command -v ffmpeg >/dev/null; then
  if command -v brew >/dev/null; then brew install ffmpeg
  else sudo apt-get update && sudo apt-get install -y ffmpeg; fi
fi
command -v uv >/dev/null || { echo "uv가 필요해: https://docs.astral.sh/uv/"; exit 1; }
command -v npm >/dev/null || { echo "Node.js 22.19 이상이 필요해: https://nodejs.org"; exit 1; }

[ -d .venv ] || uv venv --python 3.12 .venv
uv pip install --python .venv/bin/python "transformers[torch,audio]>=5.27.0"
npm install -g hyperframes

mkdir -p fonts
[ -s fonts/Jua-Regular.ttf ] || curl -fsSL -o fonts/Jua-Regular.ttf \
  https://raw.githubusercontent.com/google/fonts/main/ofl/jua/Jua-Regular.ttf
echo "설치 끝. 모델(수 GB)은 transcribe.py를 처음 돌릴 때 받아."
