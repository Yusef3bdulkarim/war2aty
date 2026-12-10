FROM emscripten/emsdk:latest

COPY model/espeak-ng-arz.tar.gz /src/espeak-ng-arz.tar.gz
RUN mkdir -p /src/espeak && tar xzf /src/espeak-ng-arz.tar.gz -C /src/espeak

WORKDIR /src/espeak
RUN sed -i '312,320s/^{$/{\n\toptind = 0;/' src/espeak-ng.c && sed -n 312,316p src/espeak-ng.c
RUN emcmake cmake -B build-wasm \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_EXECUTABLE_SUFFIX=.mjs \
      -DUSE_LIBPCAUDIO=OFF -DUSE_LIBSONIC=OFF -DUSE_MBROLA=OFF \
      -DUSE_ASYNC=OFF -DUSE_KLATT=OFF -DUSE_SPEECHPLAYER=OFF \
      -DCOMPILE_INTONATIONS=OFF -DENABLE_TESTS=OFF -DESPEAK_BUILD_MANPAGES=OFF \
      "-DCMAKE_EXE_LINKER_FLAGS=-sMODULARIZE=1 -sEXPORT_ES6=1 -sENVIRONMENT=web -sINVOKE_RUN=0 -sEXIT_RUNTIME=0 -sALLOW_MEMORY_GROWTH=1 -sINITIAL_MEMORY=67108864 -sFILESYSTEM=1 -sEXPORTED_RUNTIME_METHODS=callMain,FS" \
    && cmake --build build-wasm --target espeak-ng-bin -j4

RUN mkdir -p /out && find build-wasm -maxdepth 3 \( -name "*.mjs" -o -name "*.wasm" \) -exec cp {} /out/ \; && emcc --version | head -1 > /out/emcc-version.txt && ls -la /out

COPY phonemizer.c /src/phonemizer.c
RUN emcc -O3 /src/phonemizer.c -I src/include \
      build-wasm/src/libespeak-ng/libespeak-ng.a build-wasm/src/ucd-tools/libucd.a \
      -o /out/phonemizer.mjs \
      -sMODULARIZE=1 -sEXPORT_ES6=1 -sENVIRONMENT=web -sALLOW_MEMORY_GROWTH=1 -sINITIAL_MEMORY=67108864 \
      -sFILESYSTEM=1 -sEXPORTED_FUNCTIONS=_war2aty_init,_war2aty_phonemize,_war2aty_phonemize_trace \
      -sEXPORTED_RUNTIME_METHODS=cwrap,FS \
    && ls -la /out
