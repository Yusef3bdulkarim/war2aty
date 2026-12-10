FROM python:3.12-slim

ARG MODEL_REPO=oddadmix/tiny-voca-neural-egyptian-code-switching
ARG MODEL_REVISION=608ae27657690b44f18559a44f68b743e7c5604e
ARG ESPEAK_TARBALL_SHA256=d6d1c6444acd0263b2aebcebf87fe516e3a8708fed012af8607ecb8044e9030f

RUN apt-get update \
    && apt-get install -y --no-install-recommends cmake build-essential autoconf automake libtool pkg-config \
    && rm -rf /var/lib/apt/lists/*

RUN pip install --no-cache-dir --index-url https://download.pytorch.org/whl/cpu torch==2.15.0 \
    && pip install --no-cache-dir numpy==2.5.5 huggingface_hub==2.7.0

RUN python -c "from huggingface_hub import snapshot_download; snapshot_download('${MODEL_REPO}', revision='${MODEL_REVISION}', local_dir='/model', allow_patterns=['code/**', 'phonemizer/**', 'config.json', 'espeak-ng-arz.tar.gz'])" \
    && echo "${ESPEAK_TARBALL_SHA256}  /model/espeak-ng-arz.tar.gz" | sha256sum -c - \
    && mkdir -p /opt/espeak-arz \
    && tar xzf /model/espeak-ng-arz.tar.gz -C /opt/espeak-arz \
    && rm /model/espeak-ng-arz.tar.gz \
    && cd /opt/espeak-arz \
    && cmake -B build -DCMAKE_BUILD_TYPE=Release -DUSE_LIBPCAUDIO=OFF -DUSE_LIBSONIC=OFF -DUSE_MBROLA=OFF \
    && cmake --build build -j4

ENV ARZ_ESPEAK_ROOT=/opt/espeak-arz/build \
    DIZIONE_DATA=/model/phonemizer \
    MODEL_REPO=${MODEL_REPO} \
    MODEL_REVISION=${MODEL_REVISION} \
    PYTHONIOENCODING=utf-8

WORKDIR /repo
ENTRYPOINT ["python", "/repo/supabase/tools/speech_golden/generate_golden.py"]
