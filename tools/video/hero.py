"""Big close-up renders of the game's own models for videos: python hero.py <out dir> <size> <samples> name[:frame] ..."""
import sys, os
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '../art3d'))
from toy import *
import toy, board, pets, bosses, items
out, px, sm = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]); os.makedirs(out, exist_ok=True)
for a in sys.argv[4:]:
    n, _, fr = a.partition(':'); f, frames, kw = ASSETS[n]; kw = dict(kw); kw['res'] = px; kw['samples'] = sm
    p = f'{out}/{n}_{fr or 0}.png'
    if os.path.exists(p): continue
    reset(**kw); random.seed(n); g = f(); i = int(fr or 0)
    if g: g(i, i / frames)
    s = bpy.context.scene; s.render.threads_mode = 'FIXED'; s.render.threads = 2; s.render.filepath = p; bpy.ops.render.render(write_still=True); print('HERO', n, i, flush=True)
