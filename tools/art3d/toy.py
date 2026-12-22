"""PICKAXE RAIN art kit: small Blender (bpy) modelling kit for our own grounded, chiselled mining look.
Units: a sprite is the box x,z in [-1,1]; the camera looks along +Y from the front."""
import bpy, math, random, os, sys
from mathutils import Matrix, Vector, noise
sin, cos, pi = math.sin, math.cos, math.pi
OUT = os.environ.get('ART_OUT', '/tmp/art3d')


def hexc(c):
    if isinstance(c, str):
        c = c.lstrip('#'); c = c if len(c) == 6 else ''.join(x * 2 for x in c); c = [int(c[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    else:
        c = [x / 255 for x in c]
    return tuple((x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4) for x in c) + (1,)


def mix(a, b, t):
    full = lambda c: c.lstrip('#') if len(c) > 5 else ''.join(x * 2 for x in c[1:])
    f = lambda c: [int(full(c)[i:i + 2], 16) for i in (0, 2, 4)]
    a, b = f(a), f(b)
    return '#%02x%02x%02x' % tuple(int(x + (y - x) * t) for x, y in zip(a, b))


def lite(c, t=.3): return mix(c, '#ffffff', t)
def dark(c, t=.3): return mix(c, '#12062a', t)


# ------------------------------------------------------------------ scene
class S:
    cam = None
    lights = {}
    root = None


def reset(res=220, samples=8, zoom=2.3, tilt=8, yaw=0, transparent=True):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    MATS.clear()
    s = bpy.context.scene
    s.render.engine = 'CYCLES'
    s.cycles.samples = samples
    s.cycles.use_denoising = True
    s.cycles.max_bounces = 5
    s.cycles.transmission_bounces = 4
    s.cycles.caustics_reflective = s.cycles.caustics_refractive = False
    s.cycles.sample_clamp_indirect = 3
    s.render.use_persistent_data = True
    s.render.threads_mode = 'FIXED'
    s.render.threads = int(os.environ.get('ART_THREADS', '1'))
    s.render.resolution_x = s.render.resolution_y = res
    s.render.film_transparent = transparent
    s.render.image_settings.file_format = 'PNG'
    s.render.image_settings.color_mode = 'RGBA'
    s.view_settings.view_transform = 'Standard'
    s.view_settings.look = 'None'
    w = bpy.data.worlds.new('w'); s.world = w
    w.use_nodes = True
    nt = w.node_tree
    bg = nt.nodes.get('Background') or nt.nodes.new('ShaderNodeBackground')
    # soft studio gradient: bright top, violet floor (gives glossy toys something to reflect)
    tc = nt.nodes.new('ShaderNodeTexCoord'); sep = nt.nodes.new('ShaderNodeSeparateXYZ'); ramp = nt.nodes.new('ShaderNodeValToRGB')
    mp = nt.nodes.new('ShaderNodeMapRange'); mp.inputs[1].default_value = -1; mp.inputs[2].default_value = 1
    nt.links.new(tc.outputs['Generated'], sep.inputs[0]); nt.links.new(sep.outputs[2], mp.inputs[0]); nt.links.new(mp.outputs[0], ramp.inputs[0]); nt.links.new(ramp.outputs[0], bg.inputs[0])
    e = ramp.color_ramp.elements
    e[0].color = hexc('#15161c'); e[1].color = hexc('#f4f1ea'); e[1].position = .97
    m = e.new(.55); m.color = hexc('#4b505c'); m = e.new(.8); m.color = hexc('#8d929e')
    bg.inputs[1].default_value = .62
    cd = bpy.data.cameras.new('c'); cd.type = 'ORTHO'; cd.ortho_scale = zoom
    cam = bpy.data.objects.new('c', cd); s.collection.objects.link(cam); s.camera = cam
    a = math.radians(tilt)
    cam.location = (0, -10 * cos(a), 10 * sin(a)); cam.rotation_euler = (pi / 2 - a, 0, 0)
    S.cam = cam

    def area(name, loc, col, power, size):
        d = bpy.data.lights.new(name, 'AREA'); d.energy = power; d.color = hexc(col)[:3]; d.size = size
        o = bpy.data.objects.new(name, d); s.collection.objects.link(o); o.location = loc
        o.rotation_euler = (Vector((0, 0, 0)) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
        S.lights[name] = o
    area('key', (-3.4, -4.2, 5.4), '#ffe6c4', 640, .9)
    area('fill', (4.5, -5, .5), '#9fb4d6', 60, 4)
    area('rimC', (-4.2, 3.4, 2.6), '#c4dcff', 520, 1.2)
    area('rimM', (4.4, 3.2, 2.6), '#ffcf9a', 420, 1.2)
    S.root = grp('root', (0, 0, 0), None)
    S.root.rotation_euler[2] = math.radians(yaw)
    return s


# ------------------------------------------------------------------ materials
MATS = {}


def GREY(c):
    if len(c) == 4: c = '#' + ''.join(x * 2 for x in c[1:])
    v = [int(c[i:i + 2], 16) for i in (1, 3, 5)]; g = int(.3 * v[0] + .55 * v[1] + .15 * v[2]); return '#%02x%02x%02x' % (g, g, g)


def mat(*a, **k):
    """a recipe; the real material is made per scene when it is first used"""
    f = lambda: _mat(*a, **k)
    f.smooth = bool(k.get('coat', .5) >= 1 or k.get('emit', 0) >= 1 or k.get('trans') or k.get('alpha', 1) < 1 or k.get('tex') in ('galaxy', 'rainbow', 'rainbowx', 'rainbowy', 'rainbowz'))
    return f


def _mat(color, rough=.32, metal=0, coat=.5, emit=0, sss=0, trans=0, alpha=1, tex=None, ior=1.45, emitc=None):
    if len(color) == 4: color = '#' + ''.join(x * 2 for x in color[1:])
    if emit < 1 and not tex: color = mix(color, GREY(color), .14)
    if not metal and not trans and coat < 1: coat, rough = coat * .25, min(.85, rough + .2)
    key = (color, rough, metal, coat, emit, sss, trans, alpha, tex, emitc)
    if key in MATS: return MATS[key]
    m = bpy.data.materials.new('m'); m.use_nodes = True
    nt = m.node_tree; p = nt.nodes.get('Principled BSDF')
    I = p.inputs
    I['Base Color'].default_value = hexc(color)
    I['Roughness'].default_value = rough; I['Metallic'].default_value = metal
    I['Coat Weight'].default_value = coat; I['Coat Roughness'].default_value = .12
    I['IOR'].default_value = ior
    if emit: I['Emission Color'].default_value = hexc(emitc or color); I['Emission Strength'].default_value = emit
    if sss: I['Subsurface Weight'].default_value = sss; I['Subsurface Radius'].default_value = (.3, .15, .1)
    if trans: I['Transmission Weight'].default_value = trans
    if alpha < 1: I['Alpha'].default_value = alpha
    if tex: TEX[tex](nt, p, color)
    elif emit < 1 and alpha == 1: _worn(nt, p, color, rough, metal, trans, .35 if sss else .45 if metal else .7)
    MATS[key] = m
    return m


def _coord(nt, scale=(1, 1, 1), rot=(0, 0, 0), kind='Object', loc=(0, 0, 0)):
    tc = nt.nodes.new('ShaderNodeTexCoord'); mp = nt.nodes.new('ShaderNodeMapping')
    mp.inputs['Scale'].default_value = scale; mp.inputs['Rotation'].default_value = rot; mp.inputs['Location'].default_value = loc
    nt.links.new(tc.outputs[kind], mp.inputs[0]); return mp.outputs[0]


def _ramp(nt, fac, stops, const=False):
    r = nt.nodes.new('ShaderNodeValToRGB'); e = r.color_ramp.elements
    if const: r.color_ramp.interpolation = 'CONSTANT'
    while len(e) > 1: e.remove(e[-1])
    e[0].position = stops[0][0]; e[0].color = hexc(stops[0][1])
    for p_, c in stops[1:]:
        x = e.new(p_); x.color = hexc(c)
    nt.links.new(fac, r.inputs[0]); return r.outputs[0]


RB = ['#ff3b5c', '#ff9a2e', '#ffe53b', '#3dea6b', '#38c8ff', '#8a5cff', '#ff5cd6']


def _rainbow(nt, p, color, axis=(0, 0, pi / 4), glow=.25):
    g = nt.nodes.new('ShaderNodeTexGradient')
    nt.links.new(_coord(nt, (.5, .5, .5), axis, loc=(.5, 0, 0)), g.inputs[0])
    c = _ramp(nt, g.outputs[1], [(i / 7, x) for i, x in enumerate(RB)] + [(1, RB[0])])
    nt.links.new(c, p.inputs['Base Color']); nt.links.new(c, p.inputs['Emission Color']); p.inputs['Emission Strength'].default_value = glow


def _noise(nt, scale, detail=3, rough=.5, coordscale=(1, 1, 1)):
    n = nt.nodes.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value = scale; n.inputs['Detail'].default_value = detail; n.inputs['Roughness'].default_value = rough
    nt.links.new(_coord(nt, coordscale), n.inputs['Vector']); return n.outputs[0]


def _galaxy(nt, p, color):
    c = _ramp(nt, _noise(nt, 2.2, 4), [(.3, '#0a0430'), (.45, '#2b1080'), (.55, color), (.66, '#ff5ccf'), (.75, '#fff0ff')])
    nt.links.new(c, p.inputs['Base Color'])
    v = nt.nodes.new('ShaderNodeTexVoronoi'); v.inputs['Scale'].default_value = 7
    nt.links.new(_coord(nt), v.inputs['Vector'])
    st = _ramp(nt, v.outputs['Distance'], [(0, '#ffffff'), (.09, '#bcd0ff'), (.13, '#000000')])
    a = nt.nodes.new('ShaderNodeMix'); a.data_type = 'RGBA'; a.blend_type = 'ADD'; a.inputs[0].default_value = 1
    nt.links.new(c, a.inputs[6]); nt.links.new(st, a.inputs[7])
    nt.links.new(a.outputs[2], p.inputs['Emission Color']); p.inputs['Emission Strength'].default_value = .7


def _lava(nt, p, color):
    v = nt.nodes.new('ShaderNodeTexVoronoi'); v.feature = 'DISTANCE_TO_EDGE'; v.inputs['Scale'].default_value = 1.9
    nt.links.new(_coord(nt), v.inputs['Vector'])
    c = _ramp(nt, v.outputs['Distance'], [(0, '#ffd75e'), (.02, '#ff9a2e'), (.05, '#ff3a12'), (.085, '#6a1a1a'), (.2, '#4a1a28'), (1, '#5a2436')])
    nt.links.new(c, p.inputs['Base Color'])
    e = _ramp(nt, v.outputs['Distance'], [(0, '#ffb52e'), (.03, '#ff5a1a'), (.07, '#000000')])
    nt.links.new(e, p.inputs['Emission Color']); p.inputs['Emission Strength'].default_value = 2.2


def _math(nt, op, a, b=None, clamp=True):
    m = nt.nodes.new('ShaderNodeMath'); m.operation = op; m.use_clamp = clamp
    for i, v in enumerate((a, b)):
        if v is None: continue
        if hasattr(v, 'links') or hasattr(v, 'is_output'): nt.links.new(v, m.inputs[i])
        else: m.inputs[i].default_value = v
    return m.outputs[0]


def _mixc(nt, f, a, b, mode='MIX'):
    m = nt.nodes.new('ShaderNodeMix'); m.data_type = 'RGBA'; m.blend_type = mode
    for i, v in ((0, f), (6, a), (7, b)):
        if hasattr(v, 'is_output'): nt.links.new(v, m.inputs[i])
        else: m.inputs[i].default_value = hexc(v) if isinstance(v, str) else v
    return m.outputs[2]


def _edges(nt, lo=.5, hi=.58):
    """1 on worn outer edges, 0 on flats"""
    b = nt.nodes.new('ShaderNodeBevel'); b.samples = 4; b.inputs[0].default_value = .035
    g = nt.nodes.new('ShaderNodeNewGeometry'); d = nt.nodes.new('ShaderNodeVectorMath'); d.operation = 'DOT_PRODUCT'
    nt.links.new(b.outputs[0], d.inputs[0]); nt.links.new(g.outputs['Normal'], d.inputs[1])
    return _ramp(nt, d.outputs['Value'], [(.86, '#ffffff'), (.985, '#000000')])


def _ao(nt, dist=.35):
    a = nt.nodes.new('ShaderNodeAmbientOcclusion'); a.samples = 4; a.inputs['Distance'].default_value = dist
    return _ramp(nt, a.outputs['AO'], [(.25, '#000000'), (.85, '#ffffff')])


def _bump(nt, p, h, k=.3, d=.05):
    b = nt.nodes.new('ShaderNodeBump'); b.inputs['Strength'].default_value = k; b.inputs['Distance'].default_value = d
    nt.links.new(h, b.inputs['Height']); nt.links.new(b.outputs[0], p.inputs['Normal'])


def _facet(nt, color):
    w = nt.nodes.new('ShaderNodeLayerWeight'); w.inputs[0].default_value = .45
    n = _noise(nt, 3.2, 3)
    return _ramp(nt, _math(nt, 'ADD', _math(nt, 'MULTIPLY', w.outputs['Facing'], .8), _math(nt, 'MULTIPLY', n, .35)), [(.12, mix(color, '#000010', .72)), (.4, mix(color, '#000010', .18)), (.62, lite(color, .12)), (.92, lite(color, .75))])


def _worn(nt, p, color, rough, metal, trans, k=1):
    """every plain surface: grime in the creases, a little wear, uneven gloss"""
    n = _noise(nt, 5, 5, .65)
    c = _ramp(nt, n, [(.3, dark(color, .22 * k)), (.5, color), (.75, lite(color, .1 * k))])
    if trans: c = _facet(nt, color)
    if not trans: c = _mixc(nt, _ao(nt), dark(color, .62), c)
    if metal: c = _mixc(nt, _math(nt, 'MULTIPLY', _edges(nt), .7), c, lite(color, .45))
    nt.links.new(c, p.inputs['Base Color'])
    if metal: nt.links.new(_math(nt, 'ADD', _math(nt, 'MULTIPLY', n, .35), max(0, rough - .12)), p.inputs['Roughness'])
    if not trans: _bump(nt, p, _noise(nt, 14 if metal else 22, 4, .6), .1 if metal else .16, .03)


def _stone(nt, p, color):
    c = _ramp(nt, _noise(nt, 2.6, 8, .68), [(.28, dark(color, .5)), (.45, dark(color, .18)), (.56, color), (.74, lite(color, .2))])
    c = _mixc(nt, _ao(nt, .3), dark(color, .75), c)
    c = _mixc(nt, _math(nt, 'MULTIPLY', _edges(nt), .55), c, lite(color, .42))
    nt.links.new(c, p.inputs['Base Color'])
    v = nt.nodes.new('ShaderNodeTexVoronoi'); v.feature = 'DISTANCE_TO_EDGE'; v.inputs['Scale'].default_value = 1.1
    nt.links.new(_coord(nt), v.inputs['Vector'])
    cr = _ramp(nt, v.outputs['Distance'], [(0, '#000000'), (.02, '#ffffff')])
    _bump(nt, p, _math(nt, 'ADD', _noise(nt, 7, 9, .7), _math(nt, 'MULTIPLY', cr, .18), False), .8, .1)


def _wood(nt, p, color):
    w = nt.nodes.new('ShaderNodeTexWave'); w.bands_direction = 'X'; w.inputs['Scale'].default_value = 2.6; w.inputs['Distortion'].default_value = 5; w.inputs['Detail'].default_value = 4; w.inputs['Detail Scale'].default_value = 1.6
    nt.links.new(_coord(nt, (2.4, 2.4, .35)), w.inputs['Vector'])
    f = _noise(nt, 9, 6, .7, (5, 5, .5))
    h = _math(nt, 'ADD', _math(nt, 'MULTIPLY', w.outputs[1], .55), _math(nt, 'MULTIPLY', f, .5))
    c = _ramp(nt, h, [(.2, dark(color, .6)), (.45, dark(color, .22)), (.65, color), (.9, lite(color, .18))])
    c = _mixc(nt, _ao(nt, .25), dark(color, .75), c)
    c = _mixc(nt, _math(nt, 'MULTIPLY', _edges(nt), .4), c, lite(color, .35))
    nt.links.new(c, p.inputs['Base Color']); _bump(nt, p, h, .45, .04)


def _spots(nt, p, color, c2='#ffffff', scale=2.4, size=.3):
    v = nt.nodes.new('ShaderNodeTexVoronoi'); v.inputs['Scale'].default_value = scale; v.inputs['Randomness'].default_value = .7
    nt.links.new(_coord(nt), v.inputs['Vector'])
    nt.links.new(_ramp(nt, v.outputs['Distance'], [(0, c2), (size, c2), (size + .03, color)]), p.inputs['Base Color'])


def _stripes(nt, p, color, c2='#ffffff', rot=(0, 0, pi / 4), scale=3):
    g = nt.nodes.new('ShaderNodeTexWave'); g.inputs['Scale'].default_value = scale / 2; g.wave_profile = 'SIN'
    nt.links.new(_coord(nt, (1, 1, 1), rot), g.inputs['Vector'])
    nt.links.new(_ramp(nt, g.outputs[0], [(0, color), (.48, color), (.52, c2)]), p.inputs['Base Color'])


def _vgrad(nt, p, color, c2='#ffffff', emit=0):
    g = nt.nodes.new('ShaderNodeTexGradient')
    nt.links.new(_coord(nt, (.5, .5, .5), (0, pi / 2, 0), loc=(.5, 0, 0)), g.inputs[0])
    c = _ramp(nt, g.outputs[1], [(.1, c2), (.9, color)])
    nt.links.new(c, p.inputs['Base Color'])


def _ygrad(nt, p, color, c2='#ffffff'):
    g = nt.nodes.new('ShaderNodeTexGradient'); nt.links.new(_coord(nt, (.6, .6, .6), (0, 0, -pi / 2), loc=(.2, 0, 0)), g.inputs[0])
    nt.links.new(_ramp(nt, g.outputs[1], [(.1, c2), (.8, color)]), p.inputs['Base Color'])


TEX = dict(ygrad=_ygrad, rainbowy=lambda nt, p, c: _rainbow(nt, p, c, (0, 0, -pi / 2)), rainbow=_rainbow, galaxy=_galaxy, lava=_lava, stone=_stone, wood=_wood, spots=_spots, stripes=_stripes, vgrad=_vgrad,
           rainbowz=lambda nt, p, c: _rainbow(nt, p, c, (0, pi / 2, 0)), rainbowx=lambda nt, p, c: _rainbow(nt, p, c, (0, 0, 0)))


def twotone(kind, c1, c2, **k):
    name = f'{kind}:{c2}:{sorted(k.items())}'
    TEX[name] = lambda nt, p, c: TEX[kind](nt, p, c, c2, **k)
    return mat(c1, tex=name)


def metal(c, rough=.22): return mat(c, rough + .1, .9, .1, emit=.05)
def gold(): return mat('#ffbb38', .2, .85, .3, emit=.2, emitc='#d88400')
def steel(): return mat('#aab2c0', .3, .92, .1, emit=.03)
def wood(c='#8a5a34'): return mat(mix(c, '#6b4a30', .35), .62, coat=.05, tex='wood')
def stone(c='#8c8a92'): return mat(mix(c, GREY(c), .45), .85, coat=0, tex='stone')
def glow(c, e=2.5): return mat(c, .4, emit=e)
def gem(c, e=.35): return mat(c, .06, .55, coat=1, emit=min(.9, e * .22), trans=.02, ior=1.8)
def matte(c): return mat(c, .75, coat=0)
def clay(c): return mat(mix(c, GREY(c), .12), .5, coat=.2, sss=.1)


# ------------------------------------------------------------------ groups + primitives
CUR = [None]


def grp(name, loc=(0, 0, 0), parent='root'):
    o = bpy.data.objects.new(name, None); bpy.context.scene.collection.objects.link(o)
    o['home'] = list(loc)
    o.location = loc
    p = S.root if parent == 'root' else parent
    if p:
        o.parent = p; wp = world_home(p); o.location = Vector(loc) - wp; o['local'] = list(o.location)
    else:
        o['local'] = list(loc)
    return o


def world_home(o): return Vector(o['home'])


def _fin(o, m, parent, smooth=True, bevel=0, seg=3, sub=0):
    parent = parent or S.root
    if o.type == 'MESH' and smooth:
        for f in o.data.polygons: f.use_smooth = True
    if m:
        o.data.materials.clear(); o.data.materials.append(m() if callable(m) else m)
    if bevel:
        b = o.modifiers.new('b', 'BEVEL'); b.width = bevel; b.segments = seg; b.limit_method = 'ANGLE'; b.angle_limit = math.radians(25); b.harden_normals = False
    if sub:
        d = o.modifiers.new('s', 'SUBSURF'); d.levels = d.render_levels = sub
    o.parent = parent
    o.matrix_parent_inverse = Matrix.Translation(-world_home(parent))
    return o


def _obj(mesh, loc, rot, scale):
    o = bpy.data.objects.new('o', mesh); bpy.context.scene.collection.objects.link(o)
    o.location = loc; o.rotation_euler = [math.radians(a) for a in rot]
    o.scale = scale if hasattr(scale, '__len__') else (scale,) * 3
    return o


def _bm(fn):
    import bmesh
    bm = bmesh.new(); fn(bm, bmesh); me = bpy.data.meshes.new('m'); bm.to_mesh(me); bm.free(); return me


def ball(loc, r, m, g=None, rot=(0, 0, 0), seg=32):
    R_ = r if hasattr(r, '__len__') else (r,) * 3
    if max(R_) >= .13 and not getattr(m, 'smooth', True):
        rnd = random.Random(int(1000 * (loc[0] + 3 * loc[2] + R_[0]))); me = _bm(lambda bm, B: B.ops.create_icosphere(bm, subdivisions=3 if max(R_) > .28 else 2, radius=1))
        for v in me.vertices: v.co *= 1.02 + .045 * noise.noise(v.co * 2.2 + Vector((rnd.random() * 9, 0, 0)))
        o = _fin(_obj(me, loc, rot, r), m, g, smooth=False); b = o.modifiers.new('b', 'BEVEL'); b.width = .012; b.segments = 1; b.limit_method = 'NONE'; return o
    me = _bm(lambda bm, B: B.ops.create_uvsphere(bm, u_segments=seg, v_segments=seg // 2, radius=1))
    return _fin(_obj(me, loc, rot, r), m, g)


def box(loc, size, m, g=None, rot=(0, 0, 0), bevel=.06, seg=4):
    me = _bm(lambda bm, B: B.ops.create_cube(bm, size=2))
    sx, sy, sz = size if hasattr(size, '__len__') else (size,) * 3
    for v in me.vertices: v.co = (v.co.x * sx, v.co.y * sy, v.co.z * sz)
    return _fin(_obj(me, loc, rot, 1), m, g, bevel=bevel, seg=seg)


def cyl(loc, r, h, m, g=None, rot=(0, 0, 0), r2=None, bevel=.04, seg=32):
    me = _bm(lambda bm, B: B.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r, radius2=r if r2 is None else max(r2, .001), depth=h))
    return _fin(_obj(me, loc, rot, 1), m, g, bevel=bevel)


def cone(loc, r, h, m, g=None, rot=(0, 0, 0), tip=.03, seg=32): return cyl(loc, r, h, m, g, rot, tip, bevel=.03, seg=seg)


def cap(a, b, r, m, g=None, r2=None):
    """capsule between two points"""
    pts = [a, b]; return tube(pts, r, m, g, r2=r2)


def tube(pts, r, m, g=None, r2=None, smooth=False, radii=None, cyclic=False):
    cu = bpy.data.curves.new('t', 'CURVE'); cu.dimensions = '3D'; cu.bevel_depth = 1; cu.bevel_resolution = 6; cu.use_fill_caps = True; cu.resolution_u = 8
    if smooth:
        sp = cu.splines.new('BEZIER'); sp.bezier_points.add(len(pts) - 1); P = sp.bezier_points
        for p, c in zip(P, pts): p.co = c; p.handle_left_type = p.handle_right_type = 'AUTO'
    else:
        sp = cu.splines.new('POLY'); sp.points.add(len(pts) - 1); P = sp.points
        for p, c in zip(P, pts): p.co = (*c, 1)
    n = len(pts)
    for i, p in enumerate(P):
        p.radius = radii[i] if radii else (r if r2 is None else r + (r2 - r) * i / (n - 1))
    sp.use_cyclic_u = cyclic
    o = _fin(_obj(cu, (0, 0, 0), (0, 0, 0), 1), m, g)
    if not cyclic:
        for c, p in ((pts[0], P[0]), (pts[-1], P[-1])):
            if p.radius > .02: ball(c, p.radius, m, g, seg=20)
    return o


def torus(loc, R, r, m, g=None, rot=(90, 0, 0), arc=None):
    n = 40; pts = [(R * cos(2 * pi * i / n), R * sin(2 * pi * i / n), 0) for i in range(n)]
    cu = bpy.data.curves.new('t', 'CURVE'); cu.dimensions = '3D'; cu.bevel_depth = r; cu.bevel_resolution = 6
    sp = cu.splines.new('POLY'); sp.points.add(n - 1)
    for p, c in zip(sp.points, pts): p.co = (*c, 1)
    sp.use_cyclic_u = True
    return _fin(_obj(cu, loc, rot, 1), m, g)


def rock(loc, r, m, g=None, seed=0, rough=.18, sub=2, rot=(0, 0, 0), flat=True, bevel=.05):
    """a boulder split along hard flat faces with chipped corners, like freshly quarried stone"""
    rnd = random.Random(seed); big = max(r) if hasattr(r, '__len__') else r
    me = _bm(lambda bm, B: B.ops.create_icosphere(bm, subdivisions=6 if big > .5 else 5 if big > .2 else 4, radius=1))
    off = Vector((rnd.random() * 50, rnd.random() * 50, rnd.random() * 50)); cuts_ = []
    if flat:
        for n_, lo, hi in ((13, .66, .92), (22, .87, .99)):
            for k in range(n_):
                z = 1 - 2 * (k + .5) / n_; a = k * 2.39996 + rnd.uniform(-.5, .5) + seed; q = math.sqrt(max(0, 1 - z * z))
                cuts_.append((Vector((q * cos(a), q * sin(a), z + rnd.uniform(-.2, .2))).normalized(), rnd.uniform(lo, hi)))
    for v in me.vertices:
        c = v.co.copy(); c *= 1 + rough * .8 * noise.noise(v.co * 1.2 + off)
        for n_, d in cuts_:
            e = c.dot(n_) - d
            if e > 0: c -= n_ * e
        if flat:
            t = noise.noise(v.co * 2.3 + off); c *= 1 + .02 * round(t * 4) + .012 * noise.noise(v.co * 9 + off)
        v.co = c
    o = _fin(_obj(me, loc, rot, r), m, g)
    if flat: me.set_sharp_from_angle(angle=math.radians(24))
    return o


def blade(top, bot, m, g=None, thick=.16, loc=(0, 0, 0), edge=.012):
    """a forged head: two outlines (same length), a raised spine between them, sharp edges"""
    n = len(top)

    def f(bm, B):
        rows = []
        for (ax, az), (bx, bz), i in zip(top, bot, range(n)):
            k = min(1, abs(az - bz) / .3 + .12); cx, cz = (ax + bx) / 2, (az + bz) / 2; q = .52
            pts = [(ax, 0, az), (cx + (ax - cx) * q, -thick * k, cz + (az - cz) * q), (cx + (bx - cx) * q, -thick * k, cz + (bz - cz) * q), (bx, 0, bz), (cx + (bx - cx) * q, thick * k, cz + (bz - cz) * q), (cx + (ax - cx) * q, thick * k, cz + (az - cz) * q)]
            rows.append([bm.verts.new(p) for p in pts])
        for a, b in zip(rows, rows[1:]):
            for i in range(6): bm.faces.new((a[i], a[(i + 1) % 6], b[(i + 1) % 6], b[i]))
        bm.faces.new(rows[0][::-1]); bm.faces.new(rows[-1]); B.ops.recalc_face_normals(bm, faces=bm.faces)
    o = _fin(_obj(_bm(f), loc, (0, 0, 0), 1), m, g, smooth=False); b = o.modifiers.new('b', 'BEVEL'); b.width = edge; b.segments = 2; b.limit_method = 'ANGLE'
    return o


def crystal(base, d, L, r, m, g=None, n=6, tipk=.32):
    """hex crystal growing from base along d"""
    d = Vector(d).normalized()

    def f(bm, B):
        a = [bm.verts.new((r * .8 * cos(2 * pi * i / n), r * .8 * sin(2 * pi * i / n), 0)) for i in range(n)]
        b = [bm.verts.new((r * cos(2 * pi * i / n), r * sin(2 * pi * i / n), L * (1 - tipk))) for i in range(n)]
        t = bm.verts.new((0, 0, L))
        for i in range(n):
            j = (i + 1) % n; bm.faces.new((a[i], a[j], b[j], b[i])); bm.faces.new((b[i], b[j], t))
        bm.faces.new(a[::-1])
    me = _bm(f); o = _obj(me, base, (0, 0, 0), 1); o.rotation_euler = d.to_track_quat('Z', 'Y').to_euler()
    o2 = _fin(o, m, g, smooth=False); b = o2.modifiers.new('b', 'BEVEL'); b.width = r * .06; b.segments = 2
    return o2


def cutgem(loc, r, m, g=None, rot=(0, 0, 0), n=8, h=1.0, table=.55):
    """brilliant-cut gem seen from the side (table up)"""
    def f(bm, B):
        ring = lambda R, z, off=0: [bm.verts.new((R * cos(2 * pi * (i + off) / n), R * sin(2 * pi * (i + off) / n), z)) for i in range(n)]
        t = ring(table, .42 * h); g_ = ring(1, .08 * h, .5); b = bm.verts.new((0, 0, -.85 * h))
        bm.faces.new(t)
        for i in range(n):
            j = (i + 1) % n; bm.faces.new((t[i], g_[i], t[j])); bm.faces.new((g_[i], g_[j], t[j])); bm.faces.new((g_[i], b, g_[j]))
    me = _bm(f); import bmesh
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    o = _fin(_obj(me, loc, rot, r), m, g, smooth=False); b = o.modifiers.new('b', 'BEVEL'); b.width = .025; b.segments = 2
    return o


def plate(pts, m, g=None, loc=(0, 0, 0), depth=.12, bevel=.05, rot=(0, 0, 0), smooth=False, scale=1, holes=()):
    """2D outline (x,z) made thick and rounded, facing the camera"""
    cu = bpy.data.curves.new('p', 'CURVE'); cu.dimensions = '2D'; cu.fill_mode = 'BOTH'; cu.extrude = depth; cu.bevel_depth = bevel; cu.bevel_resolution = 3; cu.offset = -bevel; cu.resolution_u = 10
    for P in [pts, *holes]:
        if smooth:
            sp = cu.splines.new('BEZIER'); sp.bezier_points.add(len(P) - 1)
            for p, c in zip(sp.bezier_points, P): p.co = (c[0] * scale, c[1] * scale, 0); p.handle_left_type = p.handle_right_type = 'AUTO'
        else:
            sp = cu.splines.new('POLY'); sp.points.add(len(P) - 1)
            for p, c in zip(sp.points, P): p.co = (c[0] * scale, c[1] * scale, 0, 1)
        sp.use_cyclic_u = True
    # local XY -> world XZ
    R = Matrix.Rotation(math.radians(rot[2]), 4, 'Z') @ Matrix.Rotation(math.radians(rot[1]), 4, 'Y') @ Matrix.Rotation(math.radians(rot[0]) + pi / 2, 4, 'X')
    o = _obj(cu, loc, (0, 0, 0), 1); o.rotation_euler = R.to_euler()
    return _fin(o, m, g)


def starpts(n=5, R=1, r=.5, a0=90): return [((R if i % 2 == 0 else r) * cos(math.radians(a0) + pi * i / n), (R if i % 2 == 0 else r) * sin(math.radians(a0) + pi * i / n)) for i in range(2 * n)]
def arcpts(R, a, b, n=14, c=(0, 0)): return [(c[0] + R * cos(math.radians(a + (b - a) * i / (n - 1))), c[1] + R * sin(math.radians(a + (b - a) * i / (n - 1)))) for i in range(n)]
def heartpts(s=1, n=36):
    return [(s * 16 * sin(t) ** 3 / 17, s * (13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t)) / 17) for t in [2 * pi * i / n for i in range(n)]]


def text3(s, m, g=None, loc=(0, 0, 0), size=1, depth=.08, rot=(0, 0, 0)):
    cu = bpy.data.curves.new('t', 'FONT'); cu.body = s; cu.size = size; cu.extrude = depth; cu.bevel_depth = min(.025, depth); cu.align_x = 'CENTER'; cu.align_y = 'CENTER'; cu.offset = .02 if depth > .02 else 0
    f = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
    if os.path.exists(f): cu.font = bpy.data.fonts.load(f)
    return _fin(_obj(cu, loc, (90 + rot[0], rot[1], rot[2]), 1), m, g)


# ------------------------------------------------------------------ faces
def eye(g, x, z, y, r=.17, look=(0, 0), white='#ffffff', pupil='#1a0b2e', iris=None, emit=0, mean=0, lidc=None, squash=1.12):
    """bosses (mean): a burning slit under a heavy brow. creatures: a small dark animal eye with a coloured iris"""
    e = grp('eye', (x, y, z), g); s = 1 if x > 0 else -1
    if mean:
        c = iris or (white if white != '#ffffff' else '#ffb02e')
        ball((x, y + r * .12, z), (r * 1.05, r * .5, r * .72), mat('#0b0a0e', .5), e, rot=(0, -s * mean, 0))
        ball((x, y - r * .28, z - r * .05), (r * .74, r * .2, r * .3), glow(c, 5), e, rot=(0, -s * mean, 0))
        ball((x, y - r * .42, z - r * .05), (r * .34, r * .12, r * .16), glow('#fff6e0', 6), e, rot=(0, -s * mean, 0))
        return e
    r *= .72; px, pz = x + look[0] * r * .2, z + look[1] * r * .2
    ball((x, y, z), (r * 1.12, r * .5, r * 1.12), mat('#0e0b10', .4), e)
    ball((px, y - r * .16, pz), (r * .94, r * .5, r * .94), mat(iris or '#6a4326', .08, coat=1, emit=.25), e)
    ball((px, y - r * .34, pz), (r * .62, r * .4, r * .66), mat('#08060a', .05, coat=1), e)
    ball((px - r * .3, y - r * .72, pz + r * .34), r * .16, glow('#ffffff', 2.2), e)
    return e


def eyes(g, x=.24, z=.1, y=-.62, r=.17, **k): return [eye(g, -x, z, y, r, **k), eye(g, x, z, y, r, **k)]


def smile(g, z, y, w=.12, m=None, open_=False, x=0, t=.028, down=False):
    m = m or mat('#2a0f2e', .3)
    if open_:
        P = [(-w, 0), (w, 0)] + arcpts(w, 0, -180)[1:-1]
        plate(P, m, g, (x, y, z), .03, .015)
        ball((x, y - .03, z - w * .62), (w * .5, .03, w * .28), mat('#ff5a7a', .3), g, seg=16)
    else:
        s = -1 if down else 1
        tube([(x + a * w, y + .06 * a * a, z + s * .5 * w * (a * a)) for a in (-1, -.5, 0, .5, 1)], t, m, g, smooth=True)


def cheeks(g, x, z, y, c=None, r=.075): return None


def ear(g, x, z, h, w, m, inner=None, y=0, tilt=12, pointy=True):
    s = 1 if x > 0 else -1; e = grp('ear', (x, y, z), g)
    if pointy:
        P = [(-w, -.05), (-w * .55, h * .62), (0, h), (w * .55, h * .62), (w, -.05)]
        plate(P, m, e, (x, y, z), .05, .05, (0, s * tilt, 0), smooth=False)
        if inner: plate([(a * .55, b * .72) for a, b in P], inner, e, (x, y - .09, z), .02, .03, (0, s * tilt, 0))
    else:
        o = ball((x + s * h * .5 * sin(math.radians(tilt)), y, z + h * .5 * cos(math.radians(tilt))), (w, w * .6, h * .56), m, e, rot=(0, s * tilt, 0))
        if inner: ball((x + s * h * .5 * sin(math.radians(tilt)), y - w * .38, z + h * .5 * cos(math.radians(tilt))), (w * .55, w * .35, h * .4), inner, e, rot=(0, s * tilt, 0))
    return e


# ------------------------------------------------------------------ posing + render
def pose(g, dx=0, dz=0, rot=0, sx=1, sz=None, dy=0, yaw=0, pitch=0):
    L = g['local']; g.location = (L[0] + dx, L[1] + dy, L[2] + dz)
    g.rotation_euler = (math.radians(pitch), math.radians(rot), math.radians(yaw))
    g.scale = (sx, sx, sx if sz is None else sz)


def shot(name, frames, fn, yaw=0, swivel=0):
    """fn(i, t) poses frame i (t = 0..1); writes OUT/name/NN.png"""
    d = f'{OUT}/{name}'; os.makedirs(d, exist_ok=True)
    s = bpy.context.scene
    for i in range(frames):
        if fn: fn(i, i / frames)
        if swivel: S.root.rotation_euler[2] = math.radians(yaw + swivel * sin(2 * pi * i / frames))
        s.render.filepath = f'{d}/{i:02d}.png'
        bpy.ops.render.render(write_still=True)


# ------------------------------------------------------------------ registry
ASSETS = {}


def asset(name, frames=8, **reset_kw):
    def deco(f):
        ASSETS[name] = (f, frames, reset_kw); return f
    return deco


def wave(t, k=1, ph=0): return sin(2 * pi * (t * k + ph))
