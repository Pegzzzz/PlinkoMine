#!/bin/bash
# run.sh <patterns> [extra args]  - renders on 4 workers
S=${ART_PY:?set ART_PY to a python with bpy}
cd "$(dirname "$0")"
for w in 0 1 2 3; do $S render.py "$1" $w/4 "${@:2}" 2>&1 | grep -v "Saved\|^$" & done; wait
