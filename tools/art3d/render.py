"""python render.py <pattern[,pattern]> [worker/of] [--frames i,j] [--force]   renders matching assets into $ART_OUT"""
import sys, os, fnmatch, glob, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from toy import *
import toy, importlib
for m in ('board', 'pets', 'bosses', 'items'):
    if os.path.exists(os.path.join(os.path.dirname(os.path.abspath(__file__)), m + '.py')): importlib.import_module(m)
pats = sys.argv[1].split(','); w, n = (int(x) for x in (sys.argv[2] if len(sys.argv) > 2 and '/' in sys.argv[2] else '0/1').split('/'))
only = None
if '--frames' in sys.argv: only = [int(x) for x in sys.argv[sys.argv.index('--frames') + 1].split(',')]
names = [k for k in ASSETS if any(fnmatch.fnmatch(k, p) for p in pats)]
for k in names[w::n]:
    f, frames, kw = ASSETS[k]; d = f'{OUT}/{k}'
    if '--force' not in sys.argv and len(glob.glob(d + '/*.png')) >= (len(only) if only else frames): continue
    kw = dict(kw); reset(**kw); random.seed(k)
    try: p = f()
    except Exception as e:
        import traceback; print('FAIL', k); traceback.print_exc(); continue
    if only:
        os.makedirs(d, exist_ok=True)
        for i in only:
            if p: p(i, i / frames)
            bpy.context.scene.render.filepath = f'{d}/{i:02d}.png'; bpy.ops.render.render(write_still=True)
    else: shot(k, frames, p if callable(p) else None)
print('worker done', w)
