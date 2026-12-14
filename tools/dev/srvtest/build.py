# usage (from this folder): DRIVE=drive.luau python3 build.py && $TOOLS/luau bundle.luau
import os
here=os.path.dirname(os.path.abspath(__file__))
os.chdir(here)
h=open("head.luau").read()
if "SHARED = Shared" not in h:
    h=h.replace('local Server = newInst("Folder", "Server")','local Server = newInst("Folder", "Server")\nSHARED = Shared\nSERVER = Server')
    open("head.luau","w").write(h)
base=os.path.join(here,"..","..","..","src")
out=h
for name,path,par in [("Config","shared/Config.luau","SHARED"),("Mine","shared/Mine.luau","SHARED"),("Stats","shared/Stats.luau","SHARED"),("Format","shared/Format.luau","SHARED"),("DataService","server/DataService.luau","SERVER")]:
    out+=f'\nmodules["{name}"] = function()\nlocal script = {{ Parent = {par} }}\n{open(base+"/"+path).read()}\nend\n'
out+='\nfunction MAIN()\n'+open(base+"/server/Main.server.luau").read()+'\nend\n'+open(os.environ.get("DRIVE","drive.luau")).read()
open("bundle.luau","w").write(out)
