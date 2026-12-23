"""Store art: the game's own 3D models staged in one cave with a real camera.
python promo.py <scene> [scale%] [samples]   writes layers to $ART_OUT/promo/<scene>/{back,mid,text}.png, then promo_post.py finishes them"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from toy import *
import toy, board, bosses, pets, items
FONT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../art/fonts/Bungee-Regular.ttf')
LAYER = {}


def tag(objs, layer):
    for o in objs:
        if o.type != 'LIGHT': LAYER[o.name] = layer


def put(name, loc, scale=1, rot=(0, 0, 0), frame=0, layer='mid', then=None):
    """build one game asset at the origin, then move the whole thing into the scene"""
    before = set(bpy.data.objects); old = S.root; key = S.lights['key'].location.copy()
    S.root = grp('slot', (0, 0, 0), None); f, n, kw = toy.ASSETS[name]; random.seed(name); p = f()
    if p: p(frame, frame / n)
    S.lights['key'].location = key; slot = S.root; S.root = old
    new = [o for o in bpy.data.objects if o not in before]
    for o in new:
        if o is not slot and o.parent is None: o.parent = slot
    slot.scale = (scale,) * 3; slot.location = loc; slot.rotation_euler = [math.radians(a) for a in rot]
    tag(new, layer); return slot


def light(loc, col, power, size=1, at=(0, 0, 0)):
    d = bpy.data.lights.new('l', 'AREA'); d.energy = power; d.color = hexc(col)[:3]; d.size = size
    o = bpy.data.objects.new('l', d); bpy.context.scene.collection.objects.link(o); o.location = loc
    o.rotation_euler = (Vector(at) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler(); o.visible_camera = False; return o


def bulb(loc, col, power, r=.3):
    d = bpy.data.lights.new('b', 'POINT'); d.energy = power; d.color = hexc(col)[:3]; d.shadow_soft_size = r
    o = bpy.data.objects.new('b', d); bpy.context.scene.collection.objects.link(o); o.location = loc; o.visible_camera = False; return o


def stage(w, h, cam, at, lens=50, pct=100, samples=64, amb=.2):
    s = reset(res=w, samples=samples, transparent=True); s.render.resolution_y = h; s.render.resolution_percentage = pct
    s.render.threads = 4; s.cycles.max_bounces = 6; s.cycles.use_adaptive_sampling = True; s.cycles.adaptive_threshold = .02
    s.world.node_tree.nodes['Background'].inputs[1].default_value = amb
    for l in S.lights.values(): l.data.energy = 0
    c = S.cam; c.data.type = 'PERSP'; c.data.lens = lens; c.location = cam; c.rotation_euler = (Vector(at) - Vector(cam)).to_track_quat('-Z', 'Y').to_euler(); return s


def cave(c1='#5a5470', c2='#3c3850', y=7, w=16, h=11, seed=1, floor=-3.2, hole=None, gems=('#a24dff', '#4fdcff')):
    """chiselled wall, floor, hanging teeth and crystal clusters round the edges"""
    b = set(bpy.data.objects); r = random.Random(seed); a, d = stone(c1), stone(c2)
    for i in range(64):
        x, z = r.uniform(-w, w), r.uniform(floor - 1, h)
        if hole and abs(x - hole[0]) < hole[2] and z > hole[1]: continue
        k = r.uniform(1.1, 2.4); rock((x, y + r.uniform(0, 2.5), z), (k, k * .7, k * r.uniform(.7, 1.3)), a if i % 3 else d, None, seed * 100 + i, .25, rot=(0, r.uniform(-40, 40), 0))
    for i in range(34):
        x = r.uniform(-w * .8, w * .8); yy = r.uniform(-3, y); k = r.uniform(.5, 1.5); rock((x, yy, floor - k * .55), (k * 1.4, k * 1.2, k * .8), d if i % 3 else a, None, seed * 300 + i, .2)
    for i, x in enumerate((-w * .55, -w * .42, -w * .3, w * .3, w * .43, w * .56)):
        for j in range(3):
            q = crystal((x + r.uniform(-.8, .8), y - 1.5 - r.random(), floor + .1), (r.uniform(-.5, .5) - x * .02, -.2, 1), r.uniform(1.1, 2.6), r.uniform(.16, .34), gem(gems[i % len(gems)], 2.2))
        bulb((x, y - 2.8, floor + 1.2), gems[i % len(gems)], 90)
    tag([o for o in bpy.data.objects if o not in b], 'back')


def shards(n, c, R, mats, seed=0, size=(.05, .2), cone_=None, layer='mid', gap=.8, flat=.5):
    b = set(bpy.data.objects); r = random.Random(seed)
    for i in range(n):
        a = r.uniform(0, 2 * pi) if cone_ is None else math.radians(r.uniform(*cone_)); q = gap + (R - gap) * r.random() ** .7
        p = (c[0] + q * cos(a), c[1] - flat * r.uniform(-.4, 1.6), c[2] + q * sin(a)); k = r.uniform(*size) * (1.2 - .5 * q / R); m = mats[i % len(mats)]
        if i % 2: o = rock(p, k, m, None, seed + i, .3, rot=[r.uniform(0, 180) for _ in range(3)])
        else: crystal(p, (cos(a), r.uniform(-1, .3), sin(a)), k * 3, k * .75, m, None, 5)
    tag([o for o in bpy.data.objects if o not in b], layer)


def coins(n, area, seed=0, k=.22, layer='mid'):
    r = random.Random(seed); b = set(bpy.data.objects)
    for i in range(n):
        x, y, z = (r.uniform(*q) for q in area); rot = [r.uniform(-70, 70) for _ in range(3)]
        g = grp('coin', (0, 0, 0), None); items.coin(g, 1); g.location = (x, y, z); g.scale = (k * r.uniform(.8, 1.25),) * 3; g.rotation_euler = [math.radians(q) for q in rot]
    tag([o for o in bpy.data.objects if o not in b], layer)


def outline(text, size, track=1.13):
    """font text as clean polygons (needs: pip install shapely fonttools), centred"""
    from fontTools.ttLib import TTFont
    from fontTools.pens.recordingPen import DecomposingRecordingPen
    from shapely.geometry import Polygon
    from shapely.affinity import translate, scale
    from shapely.ops import unary_union
    F = TTFont(FONT); gs, cm = F.getGlyphSet(), F.getBestCmap(); x = 0; out = Polygon()
    for ch in text:
        n = cm[ord(ch)]; pen = DecomposingRecordingPen(gs); gs[n].draw(pen); cs = []; cur = []
        for op, ar in pen.value:
            if op == 'moveTo': cur = [ar[0]]
            elif op == 'lineTo': cur.append(ar[0])
            elif op in ('qCurveTo', 'curveTo'):
                P = list(ar)
                if op == 'curveTo': segs = [P]
                else: segs = [(P[i], P[i + 1] if i == len(P) - 2 else tuple((u + v) / 2 for u, v in zip(P[i], P[i + 1]))) for i in range(len(P) - 1)]
                for sg in segs:
                    Q = [cur[-1], *sg]
                    for k in range(1, 9):
                        R_ = Q; t = k / 8
                        while len(R_) > 1: R_ = [tuple(u + (v - u) * t for u, v in zip(m, n_)) for m, n_ in zip(R_, R_[1:])]
                        cs_pt = R_[0]; cur.append(cs_pt) if k < 9 else None
            elif op in ('closePath', 'endPath'): cs.append(cur)
        g = Polygon()
        for c in cs: g = g.symmetric_difference(Polygon(c).buffer(0))
        out = unary_union([out, translate(g, x, 0)]); x += gs[n].width * track
    k = size / F['head'].unitsPerEm * .445; mx = [(out.bounds[i] + out.bounds[i + 2]) / 2 for i in (0, 1)]
    return scale(translate(out, -mx[0], -mx[1]), k, k, origin=(0, 0))


def title(s, loc, size, m, rim, rot=(0, 0, 0), layer='text', depth=.12):
    """our chunky headline: bright face, thick dark steel backing"""
    b = set(bpy.data.objects); P = outline(s, size); bv = .014 * size; r = .012 * size
    for poly, mm, y, d in ((P.buffer(-r).buffer(2 * r).buffer(-r - bv), m, 0, depth), (P.buffer(.05 * size).buffer(-.02 * size).buffer(.02 * size), rim, depth * 1.15, depth * .9)):
        for i, q in enumerate(sorted(getattr(poly, 'geoms', [poly]), key=lambda q: q.bounds[0])):
            f = lambda c: [(u, v) for u, v in list(c.simplify(size * .0012).coords)[:-1]]
            o = plate(f(q.exterior), mm[i % len(mm)] if isinstance(mm, list) else mm, None, (loc[0], loc[1] + y * size, loc[2]), d * size, bv, holes=[f(h) for h in q.interiors]); o.data.offset = 0
            o.rotation_euler = (pi / 2 + math.radians(rot[0]), math.radians(rot[1]), math.radians(rot[2]))
    tag([o for o in bpy.data.objects if o not in b], layer)


def shoot(name):
    s = bpy.context.scene; d = f'{OUT}/promo/{name}'; os.makedirs(d, exist_ok=True); L = sorted({v for v in LAYER.values()})
    only = os.environ.get('ONLY', '').split(',') if os.environ.get('ONLY') else L
    for l in L:
        if l not in only: continue
        for o in bpy.data.objects:
            if o.name in LAYER: o.visible_camera = LAYER[o.name] == l; o.hide_render = l != 'text' and LAYER[o.name] == 'text'
        s.render.filepath = f'{d}/{l}.png'; bpy.ops.render.render(write_still=True); print('LAYER', l, flush=True)


SC = {}
def scene(f): SC[f.__name__] = f; return f


# head-down, falling: rot y ~ 180 turns the pick over (assets are drawn tilted 42 degrees)
def fall(n, x, y, z, k, a, yaw=0, layer='mid', trail=None):
    if trail: streak((x, y + .5, z), k, trail, layer)
    return put('pick_' + n, (x, y, z), k, (0, a, yaw), 0, layer)


def herogem(loc, r, shades, rot=(0, 0, 0), n=10, h=.95, seed=2, e=.5):
    """a big brilliant: table, star, crown and pavilion facets, each catching a different amount of light"""
    import bmesh
    rnd = random.Random(seed)

    def f(bm, B):
        ring = lambda R, z, o=0: [bm.verts.new((R * cos(2 * pi * (i + o) / n), R * sin(2 * pi * (i + o) / n), z * h)) for i in range(n)]
        t, c, g, u, v = ring(.56, .44), ring(.8, .29, .5), ring(1, .08), ring(.62, -.34, .5), bm.verts.new((0, 0, -.98 * h))
        bm.faces.new(t)
        for i in range(n):
            j = (i + 1) % n; k = (i - 1) % n
            for q in ((t[i], c[i], t[j]), (c[i], g[i], g[j]), (t[i], c[k], g[i], c[i]), (g[i], u[i], g[j]), (g[i], u[k], u[i]), (u[i], u[k], v)): bm.faces.new(q)
        B.ops.recalc_face_normals(bm, faces=bm.faces)
    o = toy._fin(toy._obj(toy._bm(f), loc, rot, r), None, None, smooth=False); o.data.materials.clear()
    for c in shades: o.data.materials.append(mat(c, .12, .1, coat=.99, emit=e)())
    for i, p in enumerate(o.data.polygons): p.material_index = min(1, len(shades) - 1) if i == 0 else rnd.randrange(len(shades))
    b = o.modifiers.new('b', 'BEVEL'); b.width = .012; b.segments = 2; return o


def streak(p, k, c, layer, L=4.2, w=.62):
    """a soft comet tail above a falling pickaxe"""
    me = bpy.data.meshes.new('st'); me.from_pydata([(-w * k, 0, 0), (w * k, 0, 0), (w * k * .5, 0, L * k), (-w * k * .5, 0, L * k)], [], [(0, 1, 2, 3)]); me.uv_layers.new()
    for l, uv in zip(me.uv_layers[0].data, ((0, 0), (1, 0), (1, 1), (0, 1))): l.uv = uv
    m = bpy.data.materials.new('st'); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear(); N, K = nt.nodes.new, nt.links.new
    u, sx, e, t, mx, o = N('ShaderNodeUVMap'), N('ShaderNodeSeparateXYZ'), N('ShaderNodeEmission'), N('ShaderNodeBsdfTransparent'), N('ShaderNodeMixShader'), N('ShaderNodeOutputMaterial')
    M = lambda op, a, b: (lambda n: ([K(v, n.inputs[i]) if hasattr(v, 'links') else setattr(n.inputs[i], 'default_value', v) for i, v in enumerate((a, b))], setattr(n, 'operation', op), n.outputs[0])[2])(N('ShaderNodeMath'))
    K(u.outputs[0], sx.inputs[0]); X, Y = sx.outputs[0], sx.outputs[1]
    side = M('POWER', M('SINE', M('MULTIPLY', X, pi), 0.), 2.2); up = M('MULTIPLY', M('POWER', M('SUBTRACT', 1., Y), 1.6), M('MINIMUM', M('MULTIPLY', Y, 7.), 1.))
    e.inputs[0].default_value = hexc(c); e.inputs[1].default_value = 1.5; K(M('MULTIPLY', M('MULTIPLY', side, up), .8), mx.inputs[0]); K(t.outputs[0], mx.inputs[1]); K(e.outputs[0], mx.inputs[2]); K(mx.outputs[0], o.inputs[0])
    q = toy._obj(me, p, (0, 0, 0), 1); q.data.materials.append(m); q.visible_shadow = q.visible_diffuse = q.visible_glossy = False; tag([q], layer)


@scene
def icon(pct, sm):
    """a golden pickaxe bites into a huge glowing diamond while more pickaxes rain down behind"""
    stage(1024, 1024, (0, -9.5, .2), (0, 0, .05), 50, pct, sm, .34)
    cave('#5a3fa8', '#38287a', hole=(0, .2, 3.0), floor=-2.6, seed=4, gems=('#ff4fd0', '#ff9a2e'))
    b = set(bpy.data.objects); st = stone('#6a5a94')
    for i, (x, y, z, r_) in enumerate(((-1.9, -.4, -2.65, 1.15), (1.9, -.4, -2.7, 1.2), (0, -1.3, -3.05, 1.05), (-3.1, .4, -2.2, 1.0), (3.1, .4, -2.25, 1.05))): rock((x, y, z), (r_, r_ * .9, r_), st, None, 40 + i, .16)
    herogem((0, .1, -1.55), 2.15, ('#0838b0', '#0f7fe0', '#38c8f4', '#0c58d0', '#a8ecff', '#1ca4ec', '#62d8f8'), (30, 0, 9), e=.2)
    for x, z, dx, L, w, c in ((-2.1, -1.8, -.7, 1.5, .26, '#ff4fd0'), (2.2, -1.85, .7, 1.45, .27, '#ff4fd0'), (-2.8, -1.7, -1.1, 1.2, .22, '#a24dff'), (2.95, -1.7, 1.2, 1.2, .22, '#a24dff')): crystal((x, -1.0, z), (dx, -.35, 1), L, w, gem(c, 2.0))
    plate(starpts(8, .55, .11, 80), glow('#fff6d0', 4), None, (.02, -1.75, -.72), .01, .004); ball((.02, -1.7, -.72), .12, glow('#fffbe8', 8)); tag([o for o in bpy.data.objects if o not in b], 'mid')
    put('pick_golden', (-.72, -1.35, 1.12), 1.95, (0, 196, 16))
    shards(26, (0, -1.3, -.7), 3.0, [gem('#8ff0ff', 1.8), gem('#ffc02e', 1.8), gem('#ff4fd0', 1.6)], 3, (.07, .19), (5, 175), gap=1.1)
    for n, x, y, z, k, a, c in (('diamond', 2.75, 2.2, 2.75, .95, 178, '#5fe0ff'), ('cosmic', 2.6, 1.6, .35, 1.0, 165, '#d86bff'), ('dragon', -3.3, 2.4, .1, .85, 190, '#ff6a3a')): fall(n, x, y, z, k, a, 0, 'mid', c)
    light((-4, -7, 6), '#fff0d8', 1300, 1.5).visible_glossy = False; light((5, 3.5, 4), '#36c8ff', 1500, 1.5); light((-5, 3.5, 2), '#ff3fc0', 1500, 1.5); bulb((.1, -2.3, -.2), '#ffe6a0', 45, .3); light((-3.5, -7, -.5), '#ffd9a0', 520, 2.5, (-.7, -1, 1.2)); light((0, 3, 9), '#c8b0ff', 2200, 3, (0, 7, 0)).visible_glossy = False


@scene
def rain(pct, sm):
    stage(1920, 1080, (0, -15, .2), (0, 0, .2), 46, pct, sm, .28)
    cave('#4c5aa8', '#2a3068', hole=(0, .2, 3.4), seed=7, floor=-3.4, gems=('#4fdcff', '#a24dff', '#ff4fd0'))
    P = [('gold', -3.75, -2.65, 1.1), ('ruby', -2.35, -3.0, .8), ('diamond', 2.4, -3.0, .8), ('amethyst', 3.8, -2.6, 1.1), ('emerald', -5.4, -2.5, 1.05), ('starstone', 5.45, -2.5, 1.05)]
    for n, x, z, k in P: put('ore_' + n, (x, -.6 if abs(x) < 3 else .2, z), k, (0, x * 5, 0))
    put('cart_gold', (0, -.9, -2.35), 1.2, (0, 0, 0), 0)
    R = [('diamond', -4.0, -1.6, -.1, 1.25, 188, 14, '#5fe0ff'), ('dragon', 3.95, -1.7, -.1, 1.25, 166, -14, '#ff6a3a'), ('cosmic', -2.2, .8, -1.1, .72, 200, 0, '#b07aff'), ('plasma', 2.3, .7, -1.1, .72, 158, 0, '#3dffd2'), ('omega', 5.6, 1.5, 2.5, .85, 190, 0, '#ffd45a'), ('void', -5.7, 1.5, 2.6, .85, 175, 0, '#d86bff')]
    for n, x, y, z, k, a, w, c in R: fall(n, x, y, z, k, a, w, 'mid', c)
    coins(14, ((-1.7, 1.7), (-2, 0), (-1.45, -.5)), 5, .15)
    shards(20, (0, -.8, -1.6), 2.9, [gem('#7fe9ff', 1.6), gem('#ffc02e', 1.8), gem('#ff4fd0', 1.6)], 6, (.05, .11), (15, 165), gap=1.1)
    title('PICKAXE', (0, -3.2, 1.95), 2.6, mat('#fff2d0', .3, coat=1, emit=.35), mat('#1a1030', .5)); title('RAIN', (0, -3.5, .62), 3.3, mat('#ffb81e', .2, .35, coat=1, emit=.5), mat('#1a1030', .5))
    light((-5, -10, 7), '#fff0d8', 2300, 2); light((8, 4, 5), '#36c8ff', 1500, 2); light((-8, 4, 4), '#ff3fc0', 1200, 2); light((0, 4, 10), '#a8c8ff', 3000, 3, (0, 6, -1)); bulb((0, -2.6, -1.2), '#ffcf6a', 130, .4)


@scene
def boss(pct, sm):
    stage(1920, 1080, (0, -14, -1.9), (0, 0, .35), 40, pct, sm, .2)
    cave('#6c4040', '#38222e', hole=(2, 3.0, 3), seed=9, floor=-3.4, gems=('#ff5a1a', '#ff9a2e'))
    put(BOSS, (2.4, .8, .1), 2.75, (4, 0, -14), 12)
    R = [('diamond', -1.55, -3.0, .95, 1.4, 92, 30, None), ('golden', -4.0, -.8, 1.9, 1.05, 110, 0, None), ('cosmic', -.4, 1.6, 3.2, .75, 124, 0, None), ('void', 6.0, .2, 3.1, .8, 205, 0, None)]
    for n, x, y, z, k, a, w, c in R: fall(n, x, y, z, k, a, w, 'mid', c)
    for n, x, z, k in (('ruby', -5.6, -2.5, .9), ('obsidian', 6.1, -2.6, .95)): put('ore_' + n, (x, .8, z), k)
    shards(34, (.7, -2.2, .7), 3.8, [gem('#ffb52e', 3), stone('#5a4048'), gem('#ff5a1a', 3)], 8, (.05, .16), gap=.9)
    title('BEAT 21', (-2.05, -4.0, -.95), 1.6, mat('#fff2d0', .3, coat=1, emit=.35), mat('#220c12', .5), (0, 0, 8)); title('BOSSES', (-2.0, -4.2, -1.8), 1.85, mat('#ff7a1e', .2, .3, coat=1, emit=.6), mat('#220c12', .5), (0, 0, 8))
    light((-6, -9, 6), '#ffe6c4', 2100, 1.6, (1, 0, 0)); light((8, 4, 6), '#ff7a2e', 2600, 2, (2, 0, 0)); light((-5, 4, 6), '#4a8cff', 2200, 2, (1, 0, 0)); bulb((.6, -3.0, .9), '#ffcf6a', 120, .3); light((5, -10, 1), '#ffb890', 700, 3, (2.4, 0, -.6)); bulb((2.4, -2.6, -2.4), '#ff8a4a', 420, .6)


BOSS = os.environ.get('BOSS', 'boss_5')


@scene
def tiers(pct, sm):
    stage(1920, 1080, (0, -15, .3), (0, 0, .1), 41, pct, sm, .28)
    cave('#46589a', '#262f5c', hole=(3.8, .8, 3.0), seed=12, floor=-3.4, gems=('#4fdcff', '#ffd45a', '#a24dff'))
    L = [('wooden', -4.95, -1.45, .72), ('iron', -3.65, -1.2, .84), ('golden', -2.1, -.85, 1.0), ('diamond', -.25, -.4, 1.2), ('dragon', 1.75, .05, 1.4), ('infinity', 3.75, .55, 1.85)]
    for i, (n, x, z, k) in enumerate(L):
        put('pick_' + n, (x, -.45 * i, z), k, (0, -6, 10)); put('ore_' + ('stone', 'iron', 'gold', 'diamond', 'ruby', 'starstone')[i], (x + .1, .5 - .2 * i, -2.85 + .02 * i), .56 + .07 * i)
        bulb((x + .3, -.45 * i + 1.6, z + .3), ('#c89a6a', '#b8c8e0', '#ffc02e', '#5fe0ff', '#ff4a2a', '#d88aff')[i], 60 + 60 * i)
    coins(16, ((-1, 5), (-3, 0), (-2.5, -1.5)), 9, .14); shards(26, (3.75, -1.6, .6), 2.7, [gem('#ff8ae8', 2), gem('#7ae8ff', 2), gem('#ffd45a', 2)], 11, (.04, .11), gap=1.8)
    title('WOOD TO', (-2.6, -3.2, 2.42), 1.8, mat('#ffd09a', .4, coat=.6, emit=.4), mat('#141a2c', .5)); title('INFINITY', (-1.98, -3.3, 1.52), 2.15, [mat(c, .2, .2, coat=1, emit=.5) for c in ('#ff4a4a', '#ff8a2a', '#ffcf2e', '#5fe04a', '#2ee0c8', '#3fa0ff', '#8a6aff', '#ff5ad8')], mat('#141a2c', .5))
    light((-5, -10, 7), '#fff0d8', 2300, 2); light((9, 4, 5), '#d88aff', 1900, 2, (4, 0, 0)); light((-8, 4, 4), '#36c8ff', 1500, 2); light((4, 4, 10), '#ffe0a8', 2600, 3, (4, 6, -1))


if __name__ == '__main__':
    n = sys.argv[1]; SC[n](int(sys.argv[2]) if len(sys.argv) > 2 else 100, int(sys.argv[3]) if len(sys.argv) > 3 else 96); shoot(n)
