from toy import *

# ================================================================= ORES
def feat(n, fn, r=.74, a0=20, y=-.28, tz=0, skip=()):
    """repeat a feature round the rim; fn(pos, outward dir, i)"""
    for i in range(n):
        if i in skip: continue
        a = math.radians(a0 + 360 * i / n); d = Vector((cos(a), -.45, sin(a)))
        fn(Vector((cos(a) * r, y, sin(a) * r + tz)), d, i, math.degrees(a))


def ore(name, body, build, seed=1, rough=.12, r=.84, flat=True):
    def f():
        g = grp('g')
        if body: rock((0, .08, 0), (r, r * .9, r * .95), body, g, seed, rough, 2, flat=flat)
        build(g)

        def p(i, t):
            pose(g, yaw=7 * wave(t), rot=1.5 * wave(t, 1, .25))
            S.lights['key'].location = (-3.4 + 3.5 * wave(t), -4.2, 5.4)
        return p
    ASSETS['ore_' + name] = (f, 8, dict(zoom=2.12, tilt=6))


HOST = lambda c='#77757e', t=.0: stone(mix('#7d7a84', c, t))
SPOTS = [(-.2, .22, 1.0), (.36, -.16, .8), (-.34, -.4, .62), (.3, .52, .55), (-.62, .1, .45), (.05, -.62, .42)]


def out(x, z): return Vector((x * .95, -math.sqrt(max(.02, .72 - x * x - z * z)), z))


def lodes(m, n=4, r=.3, seed=0, sq=.72):
    """native metal bulging out of the host rock"""
    def b(g):
        rr = random.Random(seed)
        for i, (x, z, k) in enumerate(SPOTS[:n]):
            rock(out(x, z) * .93, (r * k * 1.25, r * k * sq, r * k), m, g, seed + i, .3, 1, rot=(0, rr.uniform(-40, 40), 0))
            for j in range(2): a = rr.uniform(0, 6.28); rock(out(x + .3 * k * cos(a), z + .27 * k * sin(a)) * .95, r * k * rr.uniform(.28, .42), m, g, seed + 9 * i + j, .3, 1)
    return b


def spires(m, n=3, L=.62, w=.15, seed=0, sides=6, m2=None, tip=.35):
    """crystal clusters fanning out of cracks in the rock"""
    def b(g):
        rr = random.Random(seed)
        for i, (x, z, k) in enumerate(SPOTS[:n]):
            o = out(x, z); base = o * .78; k = .55 + .5 * k
            for j in range(6 if i == 0 else 4):
                a = 6.28 * j / (5 if i == 0 else 3) + rr.uniform(-.3, .3); s = 0 if j == 0 else rr.uniform(.45, .7)
                d = (o.normalized() * .55 + Vector((x * .8 + cos(a) * s, -.25, z * .8 + sin(a) * s + .12)))
                crystal(base + Vector((cos(a), 0, sin(a))) * .09 * k * (j > 0), d, L * k * (1.15 if j == 0 else rr.uniform(.55, .85)), w * k * (1.2 if j == 0 else rr.uniform(.6, .9)), (m2 if m2 and j % 2 else m), g, sides, tip)
    return b


def brilliants(m, n=4, r=.32, seed=0):
    """cut-looking gems half buried in the rock"""
    def b(g):
        rr = random.Random(seed)
        for i, (x, z, k) in enumerate(SPOTS[:n]):
            o = out(x, z); q = cutgem(o * .92, r * (.5 + .55 * k), m, g, h=.9, table=.6); q.rotation_euler = (o.normalized() + Vector((0, -.5, .1))).to_track_quat('Z', 'Y').to_euler(); q.rotation_euler.rotate_axis('Z', rr.random() * 6)
    return b


both = lambda *f: lambda g: [q(g) for q in f]
ore('stone', stone('#8e8b94'), lambda g: (rock((.5, -.52, -.45), .2, stone('#9a97a0'), g, 4), rock((-.52, -.5, -.42), .14, stone('#76737c'), g, 6), rock((-.36, -.58, .42), .13, stone('#85828b'), g, 8)), 2, .16)
ore('coal', HOST('#4a4850', .55), lodes(mat('#101014', .22, coat=1), 5, .36, 3), 5)
ore('copper', HOST('#7a5a4c', .4), both(lodes(metal('#d9763f', .24), 4, .33, 7), lambda g: [rock(out(x, z) * .97, .1, mat('#4fae94', .7), g, 5 + int(9 * x), .3) for x, z in ((.02, .5), (.1, -.36), (-.55, -.12))]), 7)
ore('iron', HOST('#7a6460', .4), lodes(metal('#c9cdd6', .26), 5, .31, 11), 9)
ore('gold', HOST('#6e6254', .4), lodes(gold(), 5, .35, 21), 11)
ore('sapphire', HOST('#4c587c', .45), spires(gem('#2a6bff', .9), 3, .85, .15, 4), 13)
ore('ruby', HOST('#6c4a56', .45), brilliants(gem('#f01840', .6), 4, .34, 2), 15)
ore('emerald', HOST('#4a6a5a', .45), spires(gem('#12c664', .8), 3, .7, .18, 9, tip=.14), 17)
ore('diamond', HOST('#6a7884', .35), brilliants(gem('#b8f1ff', .8), 5, .34, 5), 19)
ore('amethyst', HOST('#5a4c70', .45), spires(gem('#9a4dff', .9), 4, .78, .13, 6), 21)
ore('obsidian', mat('#17141f', .08, coat=1), both(spires(mat('#0f0c18', .04, coat=1), 3, .5, .2, 12, 4, tip=.6), lambda g: [ball(out(x, z) * .86, .12, glow('#8d3cff', 6), g) for x, z in ((.05, .02), (-.5, .35), (.45, -.45))]), 23, .2)
ore('mythril', HOST('#5e5874', .5), both(lodes(metal('#cdb4ff', .16), 4, .34, 31), lambda g: [torus((0, .02, 0), .86, .035, glow('#b88cff', 1.6), g, rot=(78, 14, 0))]), 25, .1)
ore('starstone', HOST('#34386a', .75), both(spires(gem('#ffd45a', 2.6), 3, .75, .14, 15, 4), lambda g: [ball(out(x, z) * 1.02, .035, glow('#fff3b8', 5), g, seg=10) for x, z in ((.5, .3), (.1, .55), (-.55, .4), (-.1, -.3), (.55, -.42), (-.5, -.15))]), 27)
ore('voidcrystal', mat('#120a1e', .25, coat=.6, tex='stone'), spires(gem('#ff2ac8', 3.4), 3, .9, .13, 18, 4, tip=.6), 29, .16)


def prism(g):
    spires(gem('#eef4ff', .8), 1, .74, .19, 22)(g)
    for i, (x, z) in enumerate(((.5, .2), (.35, -.45), (-.15, -.55), (-.58, -.2), (-.55, .35))): o = out(x, z); crystal(o * .8, o + Vector((0, -.2, 0)), .44, .13, gem(['#ff4a5e', '#ffb03a', '#4be07a', '#3aa8ff', '#b05cff'][i], 1), g)
ore('prismite', HOST('#a8a8b4', .5), prism, 31)


def gear(R, m, g, loc, n=8, d=.07, hole=.4, rot=(0, 0, 0)):
    P = []
    for i in range(n):
        for a, k in ((-.32, .78), (-.2, 1), (.2, 1), (.32, .78)): t = 2 * pi * (i + a) / n; P.append((R * k * cos(t), R * k * sin(t)))
    return plate(P, m, g, loc, d, .025, rot, holes=[arcpts(R * hole, 0, 330, 12)[::-1]] if hole else ())


def chron(g):
    gear(.62, metal('#c98f3c', .24), g, (-.12, -.7, .12), 12, .09, .45, (0, 8, 0)); gear(.36, metal('#e7dcc0', .24), g, (.42, -.72, -.36), 9, .08, .4)
    ball((-.12, -.72, .12), .2, glow('#7fe6ff', 2.4), g); cyl((.42, -.78, -.36), .08, .12, steel(), g, rot=(90, 0, 0))
    rock((-.45, -.5, -.5), .16, metal('#c98f3c', .24), g, 5)
ore('chronium', HOST('#5a4a3c', .55), chron, 33)


def omega(g):
    lodes(mat('#f4f1e6', .12, .4, coat=1, emit=.3), 4, .34, 44)(g); [ball(out(x, z) * .88, .13, glow('#ffd36a', 7), g) for x, z in ((.08, 0), (-.5, .3), (.5, -.5))]
    torus((0, 0, 0), .95, .045, gold(), g, rot=(70, 20, 0))
ore('omeganite', HOST('#2c2a30', .8), omega, 35, .1)


def bubble(g):
    rr = random.Random(3)
    for x, z, k in SPOTS + [(.62, .16, .4), (-.05, .62, .4)]: ball(out(x, z) * .95, .14 + .16 * k, mat('#e8609f', .1, coat=1, sss=.2), g)
ore('bubblegum', HOST('#7a4a62', .6), bubble, 37)


def robo(g):
    for x, z, k in SPOTS[:3]: o = out(x, z) * .96; box(o, (.24 * k + .06, .1, .2 * k + .05), metal('#8fa09a', .3), g, rot=(z * 60, 0, x * 50), bevel=.03); ball(o + Vector((0, -.1, 0)), .07, glow('#3dffa0', 6), g)
    for a, b_ in (((-.1, .05), (.3, -.1)), ((-.3, 0), (-.34, -.3)), ((.1, .3), (.3, .6))): tube([tuple(out(*a) * 1.02), tuple(out((a[0] + b_[0]) / 2, (a[1] + b_[1]) / 2) * 1.08), tuple(out(*b_) * 1.02)], .035, metal('#c4763c', .3), g, smooth=True)
ore('robotium', HOST('#4c5a56', .6), robo, 39)


def infi(g):
    ball((0, .05, 0), .72, mat('#6a48d8', .08, coat=1, tex='galaxy'), g)
    for k in range(9): a = k * 2.4; z = 1 - 2 * (k + .5) / 9; q = math.sqrt(1 - z * z); v = Vector((q * cos(a), -abs(q * sin(a)) * .6 + .15, z)); rock(v * .72, .3, stone('#3c3850'), g, k, .2)
    torus((0, 0, 0), .95, .04, gold(), g, rot=(74, -18, 0))
ore('infinitite', None, infi, 41)


# ================================================================= PICKAXES (drawn head-up, tilted like / )
def pick(name, handle, head, bind=None, hm=None, extra=None, thick=.17, w=.24, span=1.04, drop=.36, shape=None, blunt=False, grip='#3a2418'):
    def f():
        o = grp('o'); g = grp('g', (0, 0, 0), o)
        tube([(0, 0, -1.0), (.03, 0, -.5), (0, 0, .1), (0, 0, .8)], .085, handle, g, smooth=True, radii=[.105, .085, .08, .095])
        for k in range(6): torus((.01, 0, -.88 + k * .075), .102, .034, mat(grip, .75, coat=0), g, rot=(8, 0, 0))
        cyl((0, 0, -1.0), .125, .1, bind or steel(), g)
        N_ = 24; xs = [k / N_ * 2 - 1 for k in range(N_ + 1)]
        th = lambda x: (w * .62 + .05) * (1 - abs(x) ** 1.5) ** .8 + .004
        mid = lambda x: .66 - drop * abs(x) ** 1.9
        top = [(span * x, mid(x) + th(x)) for x in xs]; bot = [(span * x * (1 - .05 * abs(x)), mid(x) - th(x)) for x in xs]
        if head: blade(top, bot, head, g, thick)
        box((0, 0, .66), (.17, .19, w * .62 + .09), bind or steel(), g, bevel=.035)
        for z in (.6 - w * .3, .72 + w * .3): cyl((0, -.19, z), .035, .05, steel(), g, rot=(90, 0, 0), bevel=.01, seg=12)
        if extra: extra(g)

        def p(i, t):
            pose(o, rot=42, dx=-.12, dz=-.06); pose(g, yaw=20 * wave(t))
            S.lights['key'].location = (-3.4 + 4 * wave(t, 1, .1), -4.2, 5.4)
        return p
    ASSETS['pick_' + name] = (f, 8, dict(zoom=2.0, tilt=0))


W = wood('#8a5a34'); dk = wood('#5a3a28')
def runes(c, e=5): return lambda g: [box((x, -.17 * (1 - abs(x) * .6), .66 - .36 * abs(x) ** 1.9), (.05, .03, .012), glow(c, e), g, rot=(0, 45 * (1 if k % 2 else -1), 0), bevel=.004) for k, x in enumerate((-.62, -.48, -.34, .34, .48, .62))]
def core(m, r=.13): return lambda g: (torus((0, -.2, .66), r + .02, .035, steel(), g), ball((0, -.2, .66), (r, r * .7, r), m, g))
pick('wooden', W, wood('#a37a4c'), mat('#6b543a', .8), w=.3, thick=.15)
pick('stone', W, stone('#918e98'), mat('#6b4c34', .8), w=.36, thick=.2)
pick('iron', W, metal('#b9bfca', .24), metal('#6a707c', .3), w=.27)
pick('golden', dk, gold(), metal('#7a3030', .3), w=.29)
pick('diamond', mat('#2c3448', .5), gem('#7fe9ff', .8), steel(), w=.34, extra=core(gem('#e6fbff', 1)))
pick('mythril', mat('#33264e', .5), metal('#c3a6ff', .16), metal('#8d7bb8', .2), w=.31, extra=runes('#c79bff'))
pick('starforged', mat('#1e2745', .4), metal('#e9d9a0', .16), metal('#4a5a8c', .25), w=.27, extra=both(runes('#ffe27a', 7), core(glow('#ffe27a', 4), .1)))
pick('cosmic', mat('#241a3e', .4), mat('#6a4fd0', .1, coat=1, tex='galaxy'), gold(), w=.36, extra=core(glow('#ff8ae0', 3)))
pick('plasma', mat('#15202c', .4, .6), metal('#4a5864', .25), steel(), w=.3, extra=both(core(glow('#3dffd2', 5)), lambda g: [tube([(x * k, -.13 * (1 - k * .5), .68 - .36 * k ** 1.9) for k in (.2, .5, .75, .97)], .03, glow('#3dffd2', 6), g, smooth=True) for x in (-1, 1)]))
pick('rainbow', mat('#e4e4ea', .25, coat=1), mat('#ff5c8a', .12, .5, coat=1, tex='rainbowx'), steel(), w=.34, extra=core(glow('#ffffff', 2)))


def dragonx(g):
    for s in (-1, 1): ball((s * .13, -.2, .74), (.06, .04, .03), glow('#ffcf3a', 7), g, rot=(0, s * 20, 0))
    for x in (-.62, -.42, -.24, .24, .42, .62): cone((x, 0, .9 - x * x * .55), .06, .3, mat('#d8c8a8', .5), g, rot=(0, x * 60, 0), tip=.005)
    for k, x in enumerate((-.5, -.3, .3, .5)): ball((x, -.15, .62 - x * x * .4), (.09, .03, .012), glow('#ff5a1a', 6), g, rot=(0, x * 60, 0))
pick('dragon', mat('#3a1416', .5), mat('#8c1c1a', .3, .3, coat=.6), metal('#3a2c2c', .3), w=.4, extra=dragonx, drop=.42)
pick('omega', mat('#e6e2da', .3), mat('#f2efe8', .14, .5, coat=1, emit=.12), gold(), w=.38, extra=both(runes('#ffb52e', 6), core(gem('#ff3048', 2))))
pick('void', mat('#0c0812', .3, coat=1), mat('#0e0916', .08, coat=1), metal('#3a2a4c', .25), w=.36, extra=both(core(glow('#c04bff', 6)), runes('#c04bff', 6)))
pick('chrono', dk, metal('#b98446', .22), metal('#e0c080', .2), w=.24, extra=lambda g: (gear(.4, metal('#c9923e', .22), g, (0, -.17, .66), 12, .05, .72), cyl((0, -.2, .66), .27, .06, mat('#efe8d6', .3), g, rot=(90, 0, 0)), box((0, -.25, .73), (.018, .015, .1), mat('#201814'), g, bevel=.005), box((.05, -.25, .66), (.07, .015, .018), mat('#201814'), g, bevel=.005)))
pick('infinity', mat('#1a1232', .1, coat=1, tex='galaxy'), mat('#f3e2b0', .12, .8, coat=1, emit=.12), metal('#6a5ab0', .2), w=.36, extra=lambda g: [torus((s * .17, -.22, .66), .15, .045, glow('#ff8ae8' if s > 0 else '#7ae8ff', 3), g) for s in (-1, 1)])


# ================================================================= CARTS (riveted ore tubs, front view)
def cart(name, tub, trim, wheel=None, extra=None, load=None, planks=False, lamp=None):
    def f():
        g = grp('g', (0, 0, -.5)); wh = [grp('w', (s * .46, -.42, -.66), None) for s in (-1, 1)]; H_ = grp('H', (0, 0, .6), g)
        plate([(-.98, .5), (.98, .5), (.72, -.5), (-.72, -.5)], tub, g, (0, 0, .02), .38, .04)
        if planks:
            for z in (-.17, .17): box((0, -.43, z), (.84 + z * .26, .012, .016), mat('#120c0a', 1), g, bevel=.004)
        for x in (-.5, .5): plate([(x * 1.18 - .08, .5), (x * 1.18 + .08, .5), (x * .9 + .08, -.5), (x * .9 - .08, -.5)], trim, g, (0, -.06, .02), .38, .015); [ball((x * (1.06 + z * .28), -.48, z), .045, steel(), g, seg=12) for z in (.36, 0, -.36)]
        box((0, 0, .54), (1.06, .5, .075), trim, g, bevel=.03); box((0, -.02, -.54), (.8, .42, .07), trim, g, bevel=.03)
        for x in (-.9, -.6, -.3, 0, .3, .6, .9): ball((x, -.5, .54), .034, steel(), g, seg=10)
        for w in wh:
            x, y, z = w['home']; W_ = wheel or metal('#4a4e58', .35)
            torus((x, y, z), .23, .065, W_, w); cyl((x, y, z), .22, .07, metal('#2a2c33', .5), w, rot=(90, 0, 0)); cyl((x, y - .08, z), .075, .1, trim, w, rot=(90, 0, 0), bevel=.02)
            for k in range(4): box((x, y - .04, z), (.2, .025, .028), W_, w, rot=(0, 45 * k, 0), bevel=.008)
        rr = random.Random(name)
        for k in range(13): rock((-.8 + k * .133, rr.uniform(-.15, .2), .6 + .16 * (1 - abs(k - 6) / 7) + rr.uniform(0, .06)), rr.uniform(.14, .21), (load or stone('#77747e')) if k % 2 else stone('#6a6770'), H_, k, .25)
        if lamp: ball((0, -.5, .02), (.13, .07, .13), glow(lamp, 4), g); torus((0, -.47, .02), .15, .035, steel(), g)
        if extra: extra(g)

        def p(i, t):
            gulp = i >= 6; t = i / 6
            if gulp: pose(g, dz=-.05 if i == 6 else .04, sx=1.04 if i == 6 else .98, sz=.93 if i == 6 else 1.04); pose(H_, dz=.12 if i == 6 else .03)
            else: pose(g, rot=.8 * wave(t)); pose(H_)
            for w in wh: pose(w, rot=0)
        return p
    ASSETS['cart_' + name] = (f, 8, dict(zoom=2.3, tilt=14))


cart('wood', wood('#8a5a34'), metal('#5a5e68', .35), planks=True)
cart('stone', stone('#8f8c96'), metal('#4a4e58', .35))
cart('iron', metal('#8b929e', .3), metal('#a03a30', .35), load=metal('#b9bfca', .3))
cart('gold', gold(), metal('#5a2c2c', .3), load=gold())
cart('diamond', metal('#3c566c', .25), metal('#bcd4e0', .2), load=gem('#9beeff', .8), lamp='#9beeff')
cart('cosmic', mat('#5a3cc0', .1, coat=1, tex='galaxy'), metal('#4a3a78', .2), load=gem('#d86bff', 1.5), lamp='#e88aff')
cart('rainbow', mat('#ff5c8a', .15, .5, coat=1, tex='rainbowx'), metal('#e6e6ee', .15), load=gem('#fff0c0', 1.2), lamp='#ffffff')


# ================================================================= BOARD BITS
@asset('nugget', 8, zoom=2.0)
def nugget():
    g = grp('g'); rock((0, 0, 0), .78, mat('#ffffff', .15, .2, coat=1, emit=.12), g, 8, .2, 1)
    return lambda i, t: pose(g, yaw=360 * t, rot=10 * wave(t))


def haz(g, x, z, w, h, y, n=6):
    """hazard-striped plate"""
    box((x, y, z), (w, .03, h), mat('#d99a1e', .5), g, bevel=.008)
    for k in range(n): u = x - w + w * 2 * (k + .5) / n; plate([(u - w / n * .55, -h), (u + w / n * .05, -h), (u + w / n * .55, h), (u - w / n * .05, h)], mat('#141416', .6), g, (0, y - .025, z), .01, .003)


def rig(hot):
    """the drop rig: a steel winch trolley with a two-jaw grab that lets the pickaxes go"""
    b = grp('b'); st, dkm = metal('#7c828e', .3), metal('#3e424c', .35)
    plate([(-.78, .3), (.78, .3), (.78, -.02), (.5, -.3), (-.5, -.3), (-.78, -.02)], st, b, (0, 0, .12), .34, .03)
    haz(b, 0, .36, .74, .055, -.4, 9)
    for s in (-1, 1):
        cyl((s * .55, 0, .56), .15, .2, dkm, b, rot=(90, 0, 0)); cyl((s * .55, -.13, .56), .06, .08, steel(), b, rot=(90, 0, 0))
        for z in (.2, -.02): ball((s * .68, -.38, z), .035, steel(), b, seg=12)
        tube([(s * .72, -.25, .2), (s * .95, -.2, .02), (s * .72, -.2, -.14)], .04, mat('#1a1a1e', .5), b, smooth=True)
    c = '#ff3a1e' if hot else '#ffc45a'
    cyl((0, -.36, .08), .21, .12, dkm, b, rot=(90, 0, 0)); L_ = ball((0, -.42, .08), (.15, .06, .15), glow(c, 7 if hot else 4), b)
    if hot: [tube([(s * .3, -.4, .2), (s * .46, -.42, .08), (s * .38, -.42, 0), (s * .56, -.42, -.12)], .022, glow('#ffb52e', 8), b) for s in (-1, 1)]
    J = []
    for s in (-1, 1): j = grp('j', (s * .3, 0, -.22), b); plate([(s * .42, -.16), (s * .1, -.16), (s * .02, -.6), (s * .3, -.52), (s * .46, -.34)], dkm, j, (0, -.05, 0), .24, .03); cyl((s * .3, -.33, -.24), .07, .08, steel(), j, rot=(90, 0, 0)); J.append((j, s))

    def p(i, t):
        spit = i >= 6; t = i / 6
        pose(b, dz=(.05 if i == 6 else -.03) if spit else .012 * wave(t), rot=0 if spit else .8 * wave(t))
        for j, s in J: pose(j, rot=-s * ((38 if i == 6 else 18) if spit else 1.5 * wave(t)))
    return p


asset('rig', 8, zoom=2.15, tilt=10)(lambda: rig(False))
asset('rig_fever', 8, zoom=2.15, tilt=10)(lambda: rig(True))


@asset('chest', 8, zoom=2.35, tilt=16, yaw=16)
def chest(body=None, trim=None, face=False):
    g = grp('g', (0, 0, -.7)); lid = grp('lid', (0, .42, .02), g); W_ = body or wood('#a4572a'); T = trim or gold()
    box((0, 0, -.36), (.8, .5, .38), W_, g); box((0, 0, -.7), (.86, .56, .08), T, g); box((0, 0, -.02), (.86, .56, .07), T, g)
    ball((0, 0, 0), (.7, .42, .16), glow('#ffe680', 2), g)
    o = cyl((0, 0, .08), .5, 1.6, W_, lid, rot=(0, 90, 0)); o.scale = (.8, 1, 1)
    for x in (-.78, 0, .78): q = cyl((x, 0, .08), .55, .16, T, lid, rot=(0, 90, 0)); q.scale = (.8, 1, 1)
    for x in (-.78, .78): box((x, -.02, -.36), (.09, .55, .4), T, g)
    if face: eyes(lid, .3, .25, -.5, .17)
    box((0, -.56, -.05), (.17, .08, .2), T, g); ball((0, -.65, -.02), .06, mat('#2a1020'), g)
    return lambda i, t: (pose(g, sx=1 + .025 * wave(t), sz=1 - .03 * wave(t), rot=3 * wave(t, 2)), pose(lid, pitch=-10 - 9 * wave(t)))


@asset('chest_boss', 8, zoom=2.4, tilt=16, yaw=16)
def chestboss(): return chest(mat('#6a2fd8', .25, coat=1), gold(), True)


@asset('lucky_star', 8, zoom=2.2)
def lucky():
    g = grp('g'); plate(starpts(5, .98, .56), mat('#ffd52e', .22, coat=1, emit=.3), g, (0, 0, 0), .16, .12, smooth=False)
    E = eyes(g, .2, .06, -.32, .13); smile(g, -.14, -.34, .1, open_=True); cheeks(g, .36, -.06, -.3)
    def p(i, t):
        pose(g, rot=10 * wave(t), sx=1 + .05 * wave(t, 2), yaw=14 * wave(t, 1, .25))
        for e in E: pose(e, sz=.12 if i == 7 else 1)
    return p


@asset('goblin', 8, zoom=2.4, yaw=-22)
def goblin():
    o = grp('o', (0, 0, -.8)); b = grp('b', (0, 0, -.3), o); h = grp('h', (0, 0, .05), b); G = clay('#5fcf4a'); L = [grp('l', (s * .17, 0, -.5), o) for s in (-1, 1)]
    ball((0, 0, -.32), (.34, .3, .36), mat('#8a4a2a', .6), b); box((0, -.02, -.42), (.36, .31, .05), mat('#ffc62e', .3), b)
    ball((0, -.03, .3), (.52, .44, .42), G, h); ball((0, -.5, .2), (.1, .16, .1), clay('#49b53a'), h)
    for s in (-1, 1): plate([(0, -.1), (s * .5, .16), (0, .14)], G, h, (s * .42, 0, .32), .03, .04)
    E = eyes(h, .2, .38, -.38, .14, white='#fff7c0', mean=14); smile(h, .05, -.44, .16)
    for s in (-1, 1): cone((s * .1, -.47, .04), .03, .09, mat('#fff'), h, rot=(180, 0, 0))
    for l, s in zip(L, (-1, 1)): cap((s * .17, 0, -.55), (s * .17, 0, -.8), .09, G, l); ball((s * .17, -.1, -.86), (.13, .2, .09), mat('#7a3fd0', .4), l)
    sack = grp('s', (.35, .3, .1), b); ball((.42, .38, .05), (.42, .36, .44), mat('#c98a4b', .7), sack); torus((.36, .3, .46), .12, .05, mat('#ff4f8a'), sack, rot=(20, 0, 0)); [cutgem((.3 + .13 * k, .2, .58 + .04 * (k % 2)), .12, gem(c, .5), sack, rot=(30, 0, 0)) for k, c in enumerate(('#48e6ff', '#ff4f8a', '#ffe53b'))]
    cap((.2, -.1, -.15), (.36, .12, .3), .08, G, b); cap((-.28, -.05, -.18), (-.42, -.25, -.3), .08, G, b)
    return lambda i, t: (pose(b, dz=.05 * abs(wave(t)), rot=6 * wave(t)), pose(h, rot=-5 * wave(t)), pose(sack, dz=.05 * wave(t, 2), rot=6 * wave(t)), [pose(l, dz=.12 * max(0, k * wave(t)), pitch=32 * k * wave(t, 1, .25)) for l, k in zip(L, (1, -1))])


@asset('pinata', 8, zoom=2.95, yaw=-28)
def pinata():
    g = grp('g', (.1, 0, .9)); g['local'][2] -= .28; C_ = RB
    for k in range(7):
        ball((-.42 + .14 * k, 0, -.08), (.15, .34 - .03 * abs(k - 3), .34 - .02 * abs(k - 3)), mat(C_[k], .7), g)
    for k, (x, y) in enumerate([(-.4, -.18), (-.4, .18), (.38, -.18), (.38, .18)]):
        for j in range(3): cyl((x, y, -.42 - .15 * j), .12, .16, mat(C_[(k + j * 2) % 7], .7), g)
    for j in range(4): cyl((-.5 - .05 * j, 0, .18 + .13 * j), .2, .15, mat(C_[(j * 2 + 1) % 7], .7), g, rot=(0, -15, 0))
    ball((-.78, 0, .72), (.34, .23, .22), mat('#ff5cd6', .7), g); ball((-1.02, 0, .68), (.14, .19, .17), mat('#ffe53b', .7), g)
    for s in (-1, 1): plate([(-.07, 0), (0, .34), (.07, 0)], mat('#38c8ff', .7), g, (-.6, s * .1, .86), .03, .03); eye(g, -.76, .8, s * .2 - .02 if s < 0 else .1, .1)
    cap((.5, 0, .1), (.75, 0, -.2), .1, mat('#3dea6b', .7), g); cyl((0, 0, .7), .02, .9, mat('#ffffff'), g)
    return lambda i, t: pose(g, rot=9 * wave(t))


# special pegs
@asset('peg_tnt', 8, zoom=2.2, tilt=10)
def tnt():
    g = grp('g')
    for x, y in [(-.42, .1), (0, .2), (.42, .1), (-.22, -.2), (.22, -.2)]: cyl((x, y, -.12), .25, 1.2, mat('#ff3b3b', .3, coat=.8), g, bevel=.05); cyl((x, y, .5), .12, .06, mat('#ffe9c8'), g)
    box((0, -.02, -.1), (.72, .5, .16), mat('#ffe9c8', .6), g, bevel=.08); text3('TNT', mat('#e8203a', .4), g, (0, -.54, -.1), .36, .004)
    tube([(0, 0, .5), (.1, 0, .7), (.28, 0, .78)], .035, mat('#efe3c8'), g, smooth=True); sp = plate(starpts(6, .24, .09), glow('#ffd23b', 3), g, (.32, -.1, .82), .02, .02)
    def p(i, t): pose(g, sx=1 + .03 * wave(t, 2)); sp.scale = (1 + .35 * (i % 2),) * 3; sp.rotation_euler[1] = i * .8
    return p


@asset('peg_qblock', 8, zoom=2.3, tilt=12, yaw=0)
def qblock():
    g = grp('g'); box((0, 0, 0), .72, mat('#7a3dff', .25, coat=1), g, bevel=.14); [ball((sx * .6, -.74, sz * .6), .07, gold(), g) for sx in (-1, 1) for sz in (-1, 1)]
    for a in range(4): text3('?', mat('#ffe53b', .2, emit=.6), g, (.7 * sin(a * pi / 2), -.7 * cos(a * pi / 2), 0), 1.15, .04, rot=(0, 0, a * 90))
    return lambda i, t: pose(g, yaw=90 * t, dz=.06 * wave(t))


@asset('peg_checkpoint', 8, zoom=2.2, yaw=0)
def chk():
    g = grp('g'); cyl((-.45, 0, 0), .06, 1.8, steel(), g); ball((-.45, 0, .92), .11, gold(), g); cyl((-.45, 0, -.88), .35, .14, mat('#4a4468', .4), g)
    seg = []
    for k in range(6):
        q = grp('f', (-.4, 0, .4), g); box((-.28 + .2 * k, 0, .42), (.1, .035, .36), mat('#37e86b' if k % 2 else '#7dffa0', .4, emit=.2), q, bevel=.02); seg.append(q)
    return lambda i, t: [pose(q, dy=.1 * k / 3 * wave(t, 1, -k * .13), dz=.05 * k / 3 * wave(t, 1, -k * .13)) for k, q in enumerate(seg)]


@asset('peg_lava', 8, zoom=2.2)
def lavap():
    g = grp('g'); rock((0, 0, 0), .84, mat('#ff5a1f', .4, coat=.2, tex='lava'), g, 3, .1, 3, flat=False); ds = [(ball((x, -.3, .7), (r, r, r), glow('#ffb52e', 2), g), z) for x, r, z in ((-.35, .12, 0), (.2, .16, .4), (.5, .09, .7))]
    def p(i, t):
        pose(g, yaw=15 * wave(t))
        for o, ph in ds: o.location[2] = .55 + .5 * ((t + ph) % 1)
    return p


# critters that rain in the worlds
def simple(name, build, zoom=2.35, yaw=14, hop=.06):
    def f():
        o = grp('o', (0, 0, -.8)); E = build(o) or []
        def p(i, t):
            pose(o, dz=hop * abs(wave(t, 1)) * 2, sx=1 - .05 * wave(t, 2, .25), sz=1 + .06 * wave(t, 2, .25), rot=4 * wave(t))
            for e in E: pose(e, sz=.12 if i == 7 else 1)
        return p
    ASSETS[name] = (f, 8, dict(zoom=zoom, yaw=yaw))


simple('critter_rock', lambda g: (rock((0, 0, -.15), .7, stone('#a49ec0'), g, 12, .12), [ball((s * .32, -.25, -.78), (.2, .26, .12), stone('#7d7799'), g) for s in (-1, 1)], smile(g, -.32, -.72, .12), eyes(g, .24, 0, -.62, .18))[-1])
simple('critter_cubeslime', lambda g: (box((0, 0, -.15), .62, mat('#63e06a', .1, coat=1, trans=.3, emit=.1), g, bevel=.12), box((0, .1, -.2), .34, mat('#2fae4a', .3), g), smile(g, -.32, -.66, .14, open_=True), eyes(g, .26, .02, -.6, .16))[-1])


def bee(g):
    box((0, 0, -.1), (.5, .42, .42), mat('#ffd23b', .35), g, bevel=.1)
    for x in (-.02, .3): box((x, 0, -.1), (.09, .44, .44), mat('#2c1a3a', .4), g, bevel=.05)
    for s in (-1, 1): ball((.05, s * .25, .52), (.2, .3, .3), mat('#d8f6ff', .1, trans=.5, emit=.3), g, rot=(s * -35, 0, 0))
    box((.58, 0, -.1), (.1, .06, .06), mat('#2c1a3a'), g); return [eye(g, -.42, .02, y, .14) for y in (-.36,)] + [eye(g, -.1, .02, -.44, .14)]
simple('critter_cubebee', bee, yaw=-25)


def banana(g):
    tube([(-.35, 0, .85), (-.05, 0, .55), (.12, 0, 0), (.0, 0, -.5), (-.3, 0, -.8)], .3, mat('#ffdf3b', .35), g, smooth=True, radii=[.08, .26, .34, .28, .08]); ball((-.38, 0, .9), .09, mat('#7a4a22'), g)
    for s in (-1, 1): cap((.15 + s * .3, 0, 0), (.15 + s * .52, -.1, .2), .05, mat('#2a1a3a'), g)
    smile(g, -.12, -.34, .1, x=.1, open_=True); return [eye(g, .1 + s * .15, .14, -.3, .13) for s in (-1, 1)]
simple('critter_banana', banana)


def cup(g):
    cyl((0, 0, -.2), .42, 1.1, mat('#fff3e6', .3), g, r2=.55); cyl((0, 0, -.2), .52, .42, mat('#b5622e', .5), g, r2=.55); cyl((0, 0, .4), .6, .12, mat('#ff5c8a', .3), g); ball((0, 0, .5), (.45, .45, .22), mat('#fff6ee', .5), g); cyl((.15, 0, .8), .05, .7, mat('#38c8ff', .3), g, rot=(0, 14, 0))
    smile(g, -.3, -.56, .1); return eyes(g, .2, -.12, -.5, .14)
simple('critter_cup', cup)


def superstar(g): plate(starpts(5, .92, .52), mat('#ff5cd6', .2, coat=1, tex='rainbowx'), g, (0, 0, -.05), .14, .1); smile(g, -.2, -.3, .1, open_=True); return eyes(g, .19, 0, -.28, .13)
simple('critter_superstar', superstar)


def ufo(g):
    ball((0, 0, .1), (.42, .42, .42), mat('#a8f4ff', .05, trans=.6, coat=1, emit=.15), g); ball((0, .02, .12), (.22, .2, .26), clay('#7dff8a'), g); cyl((0, 0, -.1), .95, .3, mat('#c9c4ea', .25, .7), g, r2=.45, bevel=.08); cyl((0, 0, -.3), .5, .16, mat('#8a5cff', .3, .5), g, r2=.9)
    for k in range(8): a = 2 * pi * k / 8 + .2; ball((.8 * cos(a), .8 * sin(a), -.14), .08, glow(RB[k % 7], 2.5), g)
    return [eye(g, s * .1, .16, -.2, .07) for s in (-1, 1)]
simple('critter_ufo', ufo, yaw=0)
asset('ufo', 8, zoom=2.35)(ASSETS['critter_ufo'][0])


def buddy(g):
    box((0, 0, -.2), (.34, .22, .3), mat('#38a8ff', .35), g, bevel=.05); box((0, 0, .32), (.3, .28, .26), mat('#ffd9a8', .4), g, bevel=.1)
    for s in (-1, 1): box((s * .46, 0, -.2), (.12, .16, .3), mat('#ffd9a8', .4), g, bevel=.05); box((s * .17, 0, -.68), (.15, .2, .2), mat('#3dcf5c', .4), g, bevel=.05)
    cyl((0, 0, .62), .34, .16, mat('#ff5c5c', .3), g, r2=.28); smile(g, .2, -.3, .1); return eyes(g, .13, .36, -.27, .09)
simple('critter_buddy', buddy)


@asset('entity', 8, zoom=2.4)
def entity():
    b = grp('b', (0, 0, -.6)); M = mat('#15101f', .5); ball((0, 0, .45), (.34, .3, .38), M, b); tube([(0, 0, .2), (.05, 0, -.4), (0, 0, -.9)], .2, M, b, smooth=True, r2=.12)
    A = [grp('a', (s * .2, 0, 0), b) for s in (-1, 1)]
    for a, s in zip(A, (-1, 1)): tube([(s * .15, 0, .05), (s * .55, -.05, -.1), (s * .62, -.1, -.6)], .06, M, a, smooth=True); [cap((s * .62, -.1, -.6), (s * (.52 + .1 * k), -.14, -.8), .025, M, a) for k in range(3)]
    for s in (-1, 1): ball((s * .13, -.27, .5), (.08, .05, .1), glow('#fff6c0', 3.5), b)
    smile(b, .26, -.28, .15, glow('#fff6c0', 2))
    return lambda i, t: (pose(b, rot=4 * wave(t), sz=1 + .03 * wave(t, 2)), [pose(a, rot=s * 10 * wave(t, 1, .2)) for a, s in zip(A, (-1, 1))])


# eyes used by the code-driven ore faces (white ball + separate pupil)
@asset('eye_white', 1, zoom=2.1, tilt=0)
def ew(): ball((0, 0, 0), (.9, .5, .98), mat('#ffffff', .12, coat=1, emit=.25), grp('g'))
@asset('eye_pupil', 1, zoom=2.1, tilt=0)
def ep(): g = grp('g'); ball((0, 0, 0), (.9, .4, .95), mat('#1a0b2e', .08, coat=1), g); ball((-.3, -.45, .35), .28, glow('#ffffff', 2), g); ball((.3, -.42, -.35), .13, glow('#ffffff', 1.5), g)
@asset('eye_shut', 1, zoom=2.1, tilt=0)
def es(): tube([(-.7, 0, .2), (0, 0, -.25), (.7, 0, .2)], .16, mat('#22103a', .4), grp('g'), smooth=True)
