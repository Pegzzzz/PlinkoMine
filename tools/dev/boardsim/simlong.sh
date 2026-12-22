#!/bin/bash
# headless pacing sim. usage: MIN=130 TO=2400 bash simlong.sh > out.txt
T=$(cd "$(dirname "$0")" && pwd); TOOLS=${TOOLS:-$HOME/plinko-tools}
cd $T && T=$T python3 - <<'PY'
import os
T=os.environ["T"]; base=os.path.join(T,"..","..","..","src")
out=open(T+"/harness_head.luau").read()
for name,path in [("Config","shared/Config.luau"),("Mine","shared/Mine.luau"),("Stats","shared/Stats.luau"),("Format","shared/Format.luau"),("Anim","shared/Anim.luau"),("Style","client/Style.luau"),("Board","client/Board.luau")]:
    out+=f'\nmodules["{name}"] = function(script)\n{open(os.path.join(base,path)).read()}\nend\n'
out+="MINUTES="+os.environ.get("MIN","40")+"\nNOPETS="+("true" if os.environ.get("NOPETS") else "false")+"\n"+open(T+"/run.luau").read()
open(T+"/bundle_long.luau","w").write(out)
PY
timeout ${TO:-900} $TOOLS/luau bundle_long.luau 2>&1
