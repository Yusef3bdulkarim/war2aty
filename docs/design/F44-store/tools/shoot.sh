#!/bin/bash
D=$(cd "$(dirname "$0")" && pwd)
timeout 45 "/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe" --headless=new --disable-gpu --no-first-run --hide-scrollbars --allow-file-access-from-files --force-device-scale-factor=${5:-1} --user-data-dir="$(cygpath -w $D)\\edge" --window-size=$3,$4 --screenshot="$(cygpath -w $D)\\$2" "file:///$(cygpath -m $D)/$1" >/dev/null 2>&1; echo "edge exit $?"
