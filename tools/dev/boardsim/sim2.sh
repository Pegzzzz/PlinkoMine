#!/bin/bash
T="${TOOLS:-$HOME/plinko-tools}"
cd $T/test && python3 - <<'PY'
import os
T="${TOOLS:-$HOME/plinko-tools}"; base="${REPO:-$(git rev-parse --show-toplevel)}/src"
out=open(T+"/test/harness_head.luau").read()
for name,path in [("Config","shared/Config.luau"),("Mine","shared/Mine.luau"),("Stats","shared/Stats.luau"),("Format","shared/Format.luau"),("Anim","shared/Anim.luau"),("Style","client/Style.luau"),("Board","client/Board.luau")]:
    out+=f'\nmodules["{name}"] = function(script)\n{open(os.path.join(base,path)).read()}\nend\n'
out+="MINUTES="+os.environ.get("MIN","40")+"\n"+open(T+"/test/"+os.environ.get("RUN","run.luau")).read()
open(T+"/test/bundle.luau","w").write(out)
PY
timeout 900 ../luau bundle.luau 2>&1 | tail -${TAIL:-25}
