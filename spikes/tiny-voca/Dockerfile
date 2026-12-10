FROM python:3.12-slim

RUN apt-get update \
    && apt-get install -y --no-install-recommends cmake build-essential autoconf automake libtool pkg-config git \
    && rm -rf /var/lib/apt/lists/*

RUN pip install --no-cache-dir --index-url https://download.pytorch.org/whl/cpu torch \
    && pip install --no-cache-dir numpy soundfile onnxruntime

COPY model/espeak-ng-arz.tar.gz /opt/espeak-ng-arz.tar.gz
RUN mkdir -p /opt/espeak-arz \
    && tar xzf /opt/espeak-ng-arz.tar.gz -C /opt/espeak-arz \
    && cd /opt/espeak-arz \
    && cmake -B build -DCMAKE_BUILD_TYPE=Release -DUSE_LIBPCAUDIO=OFF -DUSE_LIBSONIC=OFF -DUSE_MBROLA=OFF \
    && cmake --build build -j4

ENV ARZ_ESPEAK_ROOT=/opt/espeak-arz/build
ENV DIZIONE_DATA=/model/phonemizer
WORKDIR /work
