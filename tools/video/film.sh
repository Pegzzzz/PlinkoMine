#!/bin/bash
# film.sh <work dir> scene...   runs the real game code for each scene -> <work>/<scene>/dump.txt (one line per frame)
V=$(cd "$(dirname "$0")" && pwd); R=$V/../..; W=$1; shift
for s in "$@"; do ( mkdir -p "$W/$s"; { echo "SEED = ${SEED:-7}"; cat "$V/rig.luau" "$V/scenes/$s.luau"; } > "$W/$s/scene.luau"
  st=st_end; [ $s = one ] && st=st_end
  NODRAW=1 SHOT="$W/$s/scene.luau" SHEETS="$R/art/sheets:$R/art" OUT=x W="$W/$s" SW=1920 SH=1080 bash "$R/tools/dev/shot/shot.sh" | grep -v "^#" | head -8; echo "$s $(grep -c '^@' $W/$s/dump.txt) frames, $(grep -c '^#' $W/$s/dump.txt) sounds" ) & sleep 1.5; done; wait
