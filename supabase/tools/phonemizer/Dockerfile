ARG MODEL_REPO=oddadmix/tiny-voca-neural-egyptian-code-switching
ARG MODEL_REVISION=608ae27657690b44f18559a44f68b743e7c5604e
ARG ESPEAK_TARBALL_SHA256=d6d1c6444acd0263b2aebcebf87fe516e3a8708fed012af8607ecb8044e9030f
ARG EMSDK_IMAGE=emscripten/emsdk:7.0.4@sha256:b464d7ebaa6bd9998343abb6d79151d7c4ad3ed652113dccb3d4bd33fe2b8f8d

FROM python:3.12-slim AS source
ARG MODEL_REPO
ARG MODEL_REVISION
ARG ESPEAK_TARBALL_SHA256
ADD --checksum=sha256:${ESPEAK_TARBALL_SHA256} https://huggingface.co/${MODEL_REPO}/resolve/${MODEL_REVISION}/espeak-ng-arz.tar.gz /src/espeak-ng-arz.tar.gz
RUN mkdir -p /src/espeak && tar xzf /src/espeak-ng-arz.tar.gz -C /src/espeak

FROM python:3.12-slim AS native-data
RUN apt-get update \
    && apt-get install -y --no-install-recommends cmake build-essential brotli \
    && rm -rf /var/lib/apt/lists/*
COPY --from=source /src/espeak /src/espeak
WORKDIR /src/espeak
RUN cmake -B build -DCMAKE_BUILD_TYPE=Release -DUSE_LIBPCAUDIO=OFF -DUSE_LIBSONIC=OFF -DUSE_MBROLA=OFF \
    && cmake --build build -j4 \
    && mkdir -p /data/lang/sem \
    && cd build/espeak-ng-data \
    && cp phontab phonindex phondata intonations arz_dict /data/ \
    && cp lang/sem/arz /data/lang/sem/arz \
    && brotli --quality=11 --lgwin=24 --output=/data/arz_dict.br /data/arz_dict \
    && echo "brotli: $(brotli --version)" > /brotli-version.txt

FROM ${EMSDK_IMAGE} AS wasm
ARG MODEL_REPO
ARG MODEL_REVISION
ARG ESPEAK_TARBALL_SHA256
COPY --from=source /src/espeak /src/espeak
WORKDIR /src/espeak
RUN emcmake cmake -B build-wasm \
      -DCMAKE_BUILD_TYPE=Release \
      -DUSE_LIBPCAUDIO=OFF -DUSE_LIBSONIC=OFF -DUSE_MBROLA=OFF \
      -DUSE_ASYNC=OFF -DUSE_KLATT=OFF -DUSE_SPEECHPLAYER=OFF \
      -DCOMPILE_INTONATIONS=OFF -DENABLE_TESTS=OFF -DESPEAK_BUILD_MANPAGES=OFF \
    && cmake --build build-wasm --target espeak-ng -j4
COPY phonemizer.c /src/phonemizer.c
RUN mkdir -p /out \
    && emcc -O3 /src/phonemizer.c -I src/include \
      build-wasm/src/libespeak-ng/libespeak-ng.a build-wasm/src/ucd-tools/libucd.a \
      -o /out/phonemizer.mjs \
      -sMODULARIZE=1 -sEXPORT_ES6=1 -sENVIRONMENT=web -sALLOW_MEMORY_GROWTH=1 -sINITIAL_MEMORY=67108864 \
      -sFILESYSTEM=1 -sEXPORTED_FUNCTIONS=_war2aty_init,_war2aty_phonemize,_war2aty_phonemize_trace \
      -sEXPORTED_RUNTIME_METHODS=cwrap,FS
COPY --from=native-data /data /out/espeak-ng-data
COPY --from=native-data /brotli-version.txt /src/brotli-version.txt
COPY NOTICE.md /out/NOTICE.md
RUN cp /src/espeak/COPYING /out/COPYING \
    && cd /out \
    && { \
      echo "model_repo: ${MODEL_REPO}"; \
      echo "model_revision: ${MODEL_REVISION}"; \
      echo "source: espeak-ng-arz.tar.gz sha256 ${ESPEAK_TARBALL_SHA256}"; \
      echo "emcc: $(emcc --version | head -1)"; \
      cat /src/brotli-version.txt; \
      echo "outputs:"; \
      find . -type f ! -name BUILD.txt | LC_ALL=C sort | xargs sha256sum; \
    } > BUILD.txt \
    && cat BUILD.txt

FROM scratch
COPY --from=wasm /out/ /
