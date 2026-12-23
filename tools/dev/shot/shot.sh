#!/bin/bash
# Draws the real game UI (Luau, mocked Roblox) to pictures.
# usage: SHOT=scene.luau SHEETS=dir[:dir] OUT=out.png bash shot.sh       scene.luau gets `app`, calls snap("name")
T=$(cd "$(dirname "$0")" && pwd); TOOLS=${TOOLS:-$HOME/plinko-tools}; export T W=${W:-$(mktemp -d)} SW=${SW:-1366} SH=${SH:-768}
cd "$T/../uitest" && UISTATE=${UISTATE:-$PWD/st_end.luau} BUILD_ONLY=1 bash uitest.sh >/dev/null
python3 - <<'PY' || exit 1
import os,re,json
T=os.environ['T']; W=os.environ['W']; src=open(T+'/../uitest/bundle_ui.luau').read(); root=T+'/../../..'
drv=open(T+'/../uitest/uitest.luau').read(); src=src[:src.rindex(drv[:60])]; drv=drv[:drv.index('local ok, err = pcall(function() app.ui:refresh() end)')]
src=src.replace('local anyEnum; anyEnum = setmetatable({}, { __index = function(t, k) return anyEnum end })\nEnum = anyEnum','local ec = {}\nEnum = setmetatable({}, { __index = function(_, g) return setmetatable({}, { __index = function(_, k) local id = g .. "." .. k; ec[id] = ec[id] or { Name = k }; return ec[id] end }) end })')
src=src.replace('return vec(360,640)','local z = rawget(t, "Size") or (rawget(t, "__props") or {}).Size; if type(z) == "table" and rawget(t, "ClassName") == "TextLabel" and z.Y and z.Y.Scale == 0 and z.Y.Offset > 0 then return vec(z.X.Scale > 0 and 224 or z.X.Offset, z.Y.Offset) end return vec(%s,%s)'%(os.environ['SW'],os.environ['SH']))
src=src.replace('function InstMeta.Destroy() end','function InstMeta.Destroy(self) local p = rawget(self, "__par"); if p then local i = table.find(p.__children, self); if i then table.remove(p.__children, i) end end; rawset(self, "__par", nil); rawset(self, "Parent", nil) end')
src=src.replace('if k == "Parent" and v then table.insert(v.__children, t) end','if k == "Parent" and v then table.insert(v.__children, t); rawset(t, "__par", v) end')
# sprite table straight from the packer, so sheets can be checked before they are uploaded
idx=json.load(open(root+'/art/sheets/index.json')); an='local Anim = { Sheets = {}, Worlds = {}, Sprites = {} }\n'
for n,e in idx.items(): an+=f'Anim.Sheets["{e["s"]}"] = "rbxassetid://@{e["s"]}"\nAnim.Sprites["{n}"] = {{ "{e["s"]}", {e["px"]}, {e["c"]}, {e["i"]}, {e["n"]} }}\n'
have={f for d in os.environ['SHEETS'].split(':') for f in os.listdir(d)}
for f in have:
    if f.startswith('w_') and f.endswith('_far.png'): k=f[2:-8]; an+=f'Anim.Worlds["bg_{k}"] = {{ '+', '.join(f'{p} = "rbxassetid://@w_{k}_{p}"' for p in('far','midl','midr','near'))+' }\n'
an+='Anim.Sprites.skill_tnt = Anim.Sprites.peg_tnt; Anim.Sprites.golem = Anim.Sprites.boss_2\nreturn Anim\n'
src=re.sub(r'(modules\["Anim"\] = function\(script\)\n).*?(\nend\n\nmodules)',lambda m:m[1]+an+m[2],src,flags=re.S)
src=src.replace('{ X = 1280, Y = 720 }','{ X = %s, Y = %s }'%(os.environ['SW'],os.environ['SH']))
src+=drv+open(T+'/dump.luau').read()+'\napp.ui:refresh()\n'+open(os.environ['SHOT']).read()
open(W+'/shot.luau','w').write(src)
cfg=open(root+'/src/shared/Config.luau').read(); json.dump({v:k for k,v in re.findall(r'(\w+) = "(rbxassetid://\d+)"',cfg)},open(W+'/ids.json','w'))
PY
cd $W && timeout 100 $TOOLS/luau shot.luau > dump.txt 2>&1; grep -v '^@' dump.txt | head -30
[ -n "$NODRAW" ] || NODE_PATH=${NODE_PATH:-/opt/node22/lib/node_modules} node "$T/draw.js" "$W" "$SHEETS" "$OUT"
