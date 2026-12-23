#!/bin/bash
# Runs the REAL client entry script (Main.client.luau) against a fake server and presses its buttons.
T=$(cd "$(dirname "$0")" && pwd); TOOLS=${TOOLS:-$HOME/plinko-tools}; export T; W=${W:-$(mktemp -d)}; export W
cd "$T" && UISTATE=${UISTATE:-$T/st_end.luau} BUILD_ONLY=1 bash uitest.sh >/dev/null && python3 - <<'PY'
import os
T=os.environ['T']; b=open(T+'/bundle_ui.luau').read(); drv=open(T+'/uitest.luau').read()
b=b[:b.rindex(drv[:60])]
m=open(T+'/../../../src/client/Main.client.luau').read()
open(os.environ['W']+'/m.luau','w').write(b+open(T+'/maintest_head.luau').read()+'\nlocal function MAINFN(script)\n'+m+'\nAPP = App; SOUNDS = sounds; MUSIC = music\nend\n'+open(T+'/maintest.luau').read())
PY
timeout 100 $TOOLS/luau "$W/m.luau" 2>&1 | tail -${LINES_OUT:-40}
