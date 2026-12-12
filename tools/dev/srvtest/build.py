import os
h=open("head.luau").read()
if "SHARED = Shared" not in h:
    h=h.replace('local Server = newInst("Folder", "Server")','local Server = newInst("Folder", "Server")\nSHARED = Shared\nSERVER = Server')
    open("head.luau","w").write(h)
base=os.environ.get("REPO", os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..")) + "/src"
out=h
for name,path,par in [("Config","shared/Config.luau","SHARED"),("Mine","shared/Mine.luau","SHARED"),("Stats","shared/Stats.luau","SHARED"),("Format","shared/Format.luau","SHARED"),("DataService","server/DataService.luau","SERVER")]:
    out+=f'\nmodules["{name}"] = function()\nlocal script = {{ Parent = {par} }}\n{open(base+"/"+path).read()}\nend\n'
out+='\nfunction MAIN()\n'+open(base+"/server/Main.server.luau").read()+'\nend\n'+open("drive.luau").read()
open("bundle.luau","w").write(out)
