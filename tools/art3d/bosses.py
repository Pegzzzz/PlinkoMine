from toy import *
from board import gear
from pets import orbit
N = 16  # 0-6 idle, 7 blink, 8-9 hurt, 10-15 attack


def boss(name, build, zoom=2.75, yaw=0, floaty=False, tilt=6):
    def f():
        class P: pass
        P.o = grp('o', (0, 0, -1.05)); P.b = grp('b', (0, 0, -.6), P.o); P.h = grp('h', (0, -.05, .2), P.b); P.arms = []; P.eyes = []; P.wag = []; P.fx = []
        P.calm = grp('calm', (0, -.6, .2), P.h); P.roar = grp('roar', (0, -.6, .2), P.h)
        build(P)
        AT = {10: (.06, 60, 1.05), 11: (.14, 120, 1.1), 12: (-.08, 20, .9), 13: (-.12, -12, .84), 14: (-.05, 8, .95), 15: (0, 16, 1)}

        def p(i, t):
            tt = (i % 7) / 7 if i < 8 else i / 7
            atk, hurt = i >= 10, i in (8, 9)
            if atk: dz, arm, sz = AT[i]
            elif hurt: dz, arm, sz = (-.03, 40, .88) if i == 8 else (0, 25, 1.05)
            else: dz, arm, sz = 0, 7 * wave(tt), 1 - .02 * wave(tt)
            pose(P.o, dz=(.06 * wave(tt) if floaty and i < 8 else 0) + (dz if atk else 0) * .6)
            pose(P.b, sx=1 + (1 - sz) * .7, sz=sz, rot=(9 if i == 8 else -4 if i == 9 else 0))
            pose(P.h, dz=.025 * wave(tt, 1, -.12) + dz * .4, rot=(-12 if i == 8 else 6 if i == 9 else 2.5 * wave(tt, 1, .1)))
            for g, s in P.arms: pose(g, rot=-s * arm, dz=.03 * wave(tt, 1, .2) if i < 8 else 0)
            for g, amp, k, ph, ax in P.wag: pose(g, **{ax: amp * wave(tt, k, ph)})
            for e in P.eyes: pose(e, sz=.1 if i in (7, 8) else 1.12 if atk else 1)
            pose(P.calm, sx=.01 if (atk or hurt) else 1); pose(P.roar, sx=(1.25 if i in (12, 13) else 1) if (atk or hurt) else .01)
            for q in P.fx: q(tt, i)
        return p
    ASSETS['boss_' + name] = (f, N, dict(zoom=zoom * 1.06, yaw=yaw, tilt=tilt, res=360, samples=8))


def face(P, x=.24, z=.42, y=-.55, r=.15, mean=16, mz=.12, my=None, mw=.17, teeth=True, lidc=None, **k):
    P.eyes = eyes(P.h, x, z, y, r, mean=mean, lidc=lidc, **k); my = my or y - .06
    box((0, my, mz), (mw, .03, .02), mat('#0b090c', .6), P.calm, bevel=.008); ball((0, my, mz), (mw * 1.15, .07, mw * .85), mat('#160608', .5), P.roar)
    if teeth: [cone((s * mw * q, my - .05, mz + mw * .5), .03, .13, mat('#d8ccb0', .4), P.roar, rot=(180, 0, 0), tip=.004) for s in (-1, 1) for q in (.35, .8)]


def arm(P, fn, x=.62, z=.0, y=0):
    for s in (-1, 1):
        g = grp('a', (s * x, y, z), P.b); fn(g, s); P.arms.append((g, s))


def legs(P, m, x=.3, z=-.85, r=(.24, .3, .2), y=-.05, kind='ball'):
    for s in (-1, 1): (ball if kind == 'ball' else rock if kind == 'rock' else box)((s * x, y, z), r, m, P.o)


TOOTH = lambda: mat('#d8ccb0', .4)()
CLAW = lambda: mat('#1c1a1e', .3, coat=1)()


def hulk(P, m, d, kind='rock', eye_='#ffb02e', legs_=True, k=1.0, claw=CLAW, horns=None, maw='#ff5a1a', head=True, jaw=True, seed=0, back=None):
    """the brute frame every boss is built on. m = plates, d = joints and shadowed parts, k = bulk"""
    n = [seed]

    def part(loc, r, mm, g, rot=(0, 0, 0)):
        n[0] += 1; r = tuple(q * k for q in r)
        if kind == 'rock': return rock(loc, tuple(q * 1.12 for q in r), mm, g, n[0], .2, 2, rot)
        if kind == 'box': return box(loc, tuple(q * .82 for q in r), mm, g, rot, bevel=.03)
        me = _bm_ico(); o = _obj_(me, loc, rot, r); return _fin_(o, mm, g)
    b = P.b
    part((0, .05, -.52), (.34, .27, .24), d, b); part((0, -.02, -.3), (.36, .29, .22), d, b)
    for q in range(2): [part((s * .12, -.24, -.24 - .17 * q), (.12, .08, .085), m, b) for s in (-1, 1)]
    part((0, .06, .04), (.56, .36, .34), m, b); [part((s * .23, -.22, .03), (.25, .17, .2), m, b, (0, s * 8, 0)) for s in (-1, 1)]; [part((s * .3, .06, .32), (.27, .24, .16), d, b, (0, s * 26, 0)) for s in (-1, 1)]
    if head:
        h = P.h; part((0, -.16, .46), (.25, .26, .25), m, h); part((0, -.34, .57), (.23, .1, .065), d, h, (12, 0, 0)); [part((s * .16, -.3, .37), (.1, .12, .1), m, h) for s in (-1, 1)]
        P.eyes = eyes(h, .115, .49, -.4, .085, mean=20, iris=eye_)
        if jaw:
            for g_, dz in ((P.calm, 0), (P.roar, -.1)): part((0, -.3, .24 + dz), (.19, .19, .085), d, g_); [cone((x, -.47, .32 + dz), .026, .11 + .04 * (abs(x) > .1), TOOTH, g_, tip=.003, seg=8) for x in (-.13, -.045, .045, .13)]
            ball((0, -.33, .27), (.13, .1, .09), glow(maw, 3), P.roar); [cone((x, -.46, .33), .022, .1, TOOTH, P.roar, rot=(180, 0, 0), tip=.003, seg=8) for x in (-.09, 0, .09)]
        if horns: [tube([(s * .17, -.12, .62), (s * .36, -.14, .76), (s * .4, -.24, .98)], .08, horns, h, smooth=True, radii=[.085, .06, .008]) for s in (-1, 1)]

    def A(g, s):
        part((s * .68, .02, .2), (.27, .27, .25), m, g, (0, s * 20, 0)); part((s * .77, -.02, -.06), (.15, .16, .22), d, g); part((s * .82, -.12, -.36), (.2, .21, .28), m, g, (0, s * -6, 0)); part((s * .8, -.2, -.68), (.19, .19, .15), d, g)
        for j in range(4): part((s * (.8 + .1 * (j - 1.5)), -.34, -.76), (.05, .08, .09), m, g); cone((s * (.8 + .1 * (j - 1.5)), -.38, -.9), .032, .15, claw, g, rot=(168, 0, 0), tip=.003, seg=8)
        if back: back(g, s)
    arm(P, A, .6, .16)
    if legs_:
        for s in (-1, 1):
            part((s * .27, 0, -.72), (.2, .22, .22), m, P.o, (0, s * -10, 0)); part((s * .31, -.1, -.97), (.19, .27, .1), d, P.o); [cone((s * .31 + .11 * j, -.4, -1.0), .036, .16, claw, P.o, rot=(98, 0, 0), tip=.003, seg=8) for j in (-1, 0, 1)]
    else:
        for i in range(9): a = i * .7; cone((.26 * sin(a * 2.1), .06 * cos(a), -.82 - .06 * (i % 3)), .12, .5, d, b, rot=(180, 14 * sin(a), 0), tip=.004, seg=6)
    return part


def _bm_ico():
    me = toybm(lambda bm, B: B.ops.create_icosphere(bm, subdivisions=3, radius=1))
    for v in me.vertices: v.co *= 1 + .1 * noise.noise(v.co * 1.7)
    return me
import toy
toybm, _obj_, _fin_ = toy._bm, toy._obj, lambda o, m, g: toy._fin(o, m, g, smooth=False)
def spk(m, L=.5, r=.1, n=3): return lambda g, s: [crystal((s * (.56 + .13 * j), .08, .36 - .04 * j), (s * (.25 + .3 * j), .15, 1), L * (1 - .22 * abs(j - 1)), r, m, g, 6, .5) for j in range(n)]
def veins(m, g, seed=1, n=5):
    """glowing fractures spreading from the heart"""
    rr = random.Random(seed)
    for i in range(n):
        a = 2 * pi * i / n + rr.uniform(-.3, .3); P_ = [(.05 * cos(a), -.41, .02 + .04 * sin(a))]
        for j in range(3): a += rr.uniform(-.35, .35); x, y, z = P_[-1]; P_.append((x + .12 * cos(a), min(-.24, y + .035 * j), z + .09 * sin(a)))
        tube(P_, .016, m, g, radii=[.02, .015, .01, .004])


# 1 BOULDER BOB
def _(P):
    mo = mat('#4c6b34', .95, coat=0); hulk(P, stone('#8f8b92'), stone('#5e5b64'), back=lambda g, s: [rock((s * (.58 + .12 * j), -.04, .43 - .06 * j), (.15, .17, .06), mo, g, 60 + j, .3) for j in range(3)]); [rock((x, -.12, .68), (.13, .15, .05), mo, P.h, 70 + int(9 * x), .3) for x in (-.12, .1)]
boss('2', _)


# 2 GLOOMY GUS: thunderhead wraith
def _(P):
    z = glow('#8fd0ff', 6); hulk(P, stone('#4c5a7a'), stone('#2c3650'), eye_='#9fd8ff', maw='#6fb8ff', legs_=False, seed=20, back=lambda g, s: tube([(s * .66, -.26, .3), (s * .74, -.3, .12), (s * .68, -.28, .05), (s * .8, -.33, -.3)], .018, z, g)); veins(z, P.b, 3, 6)
    dr = [ball((0, 0, 0), .05, glow('#a8d8ff', 2), P.o) for _ in range(9)]; P.fx.append(lambda t, i: [setattr(o, 'location', (-.9 + .225 * q, -.3, .2 - 1.0 * ((t + q * .37) % 1))) or setattr(o, 'scale', (.016, .016, .1)) for q, o in enumerate(dr)])
boss('gloomy', _, floaty=True)


# 3 KING CUBEBEARD
def _(P):
    st = stone('#84828a'); part = hulk(P, st, stone('#55545c'), 'box', '#ffd23b', seed=30, jaw=False)
    for r in range(4):
        for q in range(4 - r): box(((q - (3 - r) / 2) * .13, -.46 - .02 * r, .33 - .13 * r), (.06, .06, .06), stone(['#8a4a2c', '#a05a34', '#6e3a22'][(q + r) % 3]), P.h, bevel=.012)
    for q in range(4): box((-.21 + .14 * q, -.16, .78 + .05 * (q % 2)), (.055, .24, .12), gold(), P.h, bevel=.012)
    box((0, -.16, .7), (.27, .27, .05), gold(), P.h, bevel=.012); [box((x, -.44, .7), .03, glow('#ff2a3a', 4), P.h, bevel=.006) for x in (-.16, 0, .16)]
boss('blocklands', _, yaw=10)


# 4 CHILLY GARY: glacier brute
def _(P):
    ic = gem('#8fd4ff', .8); hulk(P, mat('#cfe6f4', .3, coat=.9, tex='stone'), stone('#5d87a8'), eye_='#4ad0ff', maw='#5ad8ff', claw=ic, horns=ic, seed=40, back=spk(ic, .62, .11)); [crystal((x, -.42, -.02), (x * 1.4, -.2, -1), .3, .05, ic, P.b) for x in (-.26, -.1, .08, .25)]
boss('3', _)


# 5 SHINY STEVE: living geode
def _(P):
    a, c = gem('#a24dff', .9), gem('#4fdcff', .9); hulk(P, stone('#5c5070'), stone('#39324a'), eye_='#ff8af0', maw='#c85cff', claw=a, seed=50, back=spk(a, .7, .13)); [crystal((x, -.3, z), (x * 2, -1, z + .3), L, .1, (a, c)[i % 2], P.b) for i, (x, z, L) in enumerate(((0, .02, .3), (-.2, .1, .24), (.18, -.08, .26), (.24, .14, .2), (-.14, -.12, .2)))]; [crystal((x, -.05, .62), (x * 2.4, .1, 1), L, .075, c, P.h) for x, L in ((-.14, .3), (0, .42), (.14, .3))]
boss('4', _)


# 6 FLICKER FRANK: the lamp that walks
def _(P):
    c = clay('#8f7f46'); d = clay('#5c5030'); hulk(P, c, d, 'flesh', head=False, k=.8, seed=60); L_ = grp('l', (0, -.1, .4), P.h)
    tube([(0, 0, .25), (.02, -.1, .4)], .09, d, P.h); cyl((0, -.12, .62), .46, .46, mat('#d8c27a', .7, emit=.35, emitc='#ffd070'), P.h, r2=.26, bevel=.02); [torus((0, -.12, z), R, .025, metal('#7a6030'), P.h, rot=(0, 0, 0)) for z, R in ((.39, .465), (.85, .27))]; ball((0, -.12, .36), .14, glow('#fff0b0', 7), P.h)
    P.eyes = eyes(P.h, .15, .6, -.5, .085, mean=20, iris='#fff2b0'); [box((x, -.55, .47), (.025, .02, .04), mat('#141008'), P.calm, bevel=.004) for x in (-.15, -.05, .05, .15)]; ball((0, -.54, .47), (.17, .05, .09), mat('#141008'), P.roar)
boss('backrooms', _)


# 7 MAGMA MIKE
def _(P):
    L_ = mat('#ff5a1f', .7, coat=0, tex='lava'); ob = mat('#16121a', .2, coat=1); hulk(P, stone('#3c3236'), L_, eye_='#ffd23b', maw='#ff7a1a', claw=glow('#ff6a1a', 3), horns=ob, seed=70, back=spk(ob, .55, .12)); veins(glow('#ff7a1a', 7), P.b, 5, 8)
    fl = grp('fl', (0, 0, .62), P.h); [plate([(-.12, 0), (-.15, .2), (-.04, .13), (0, .44), (.07, .16), (.15, .24), (.12, 0)], glow(c, 3), fl, (x, y, .62), .02, .01, (0, x * 60, 0), scale=q) for x, y, q, c in ((0, 0, 1, '#ffb02b'), (-.14, .05, .8, '#ff6a1a'), (.14, .05, .8, '#ff6a1a'))]
    P.fx.append(lambda t, i: pose(fl, sx=1 + .06 * wave(t, 2), sz=1 + .22 * wave(t, 3) + (.4 if i in (11, 12, 13) else 0)))
boss('5', _)


# 8 SPORE-LORD: rotwood giant
def _(P):
    bk = wood('#5a4634'); cp = mat('#8c2f34', .45, coat=.4); hulk(P, bk, wood('#3a2c22'), 'rock', '#b4ff5a', maw='#8cff5a', claw=wood('#2a1f18'), seed=80, back=lambda g, s: [ball((s * (.62 + .1 * j), -.02 - .1 * j, .42 - .13 * j), (.24 - .04 * j, .2, .055), mat('#b08a5a', .7), g, rot=(0, s * 14, 0)) for j in range(3)])
    ball((0, -.1, .72), (.56, .5, .27), cp, P.h); ball((0, -.1, .62), (.5, .45, .07), mat('#c8b494', .8), P.h); [ball((.56 * sin(a) * cos(b) * .96, -.1 - .5 * cos(a) * cos(b) * .96, .72 + .27 * sin(b) * .96), (r, r * .5, r * .7), mat('#e0d4bc', .8), P.h) for a, b, r in ((-.75, .4, .09), (.1, .75, .11), (.8, .35, .08), (-.1, .25, .05), (.4, .6, .05), (-.4, .8, .06))]
    sp = [ball((0, 0, 0), .03, glow('#a8ff6a', 5), P.o) for _ in range(8)]; orbit(P, sp, .98, 0); q = P.fx.pop(); P.fx.append(lambda t, i: q(t))
boss('6', _)



# 9 THE PIXEL TYRANT: voxel dragon king
def _(P):
    r_ = mat('#8c2420', .5); hulk(P, r_, mat('#4a1e58', .5), 'box', '#ffd23b', claw=TOOTH, seed=180, jaw=False, back=lambda g, s: [box((s * (.6 + .1 * j), .02, .42 + .07 * (1 - abs(j - 1))), (.045, .12, .09), mat('#c08a22', .4), g, bevel=.008) for j in range(3)])
    for j in range(5): box((-.2 + .1 * j, -.46, .3), (.04, .03, .035 + .012 * (j % 2)), TOOTH, P.h, bevel=.006)
    box((0, -.36, .22), (.23, .14, .06), r_, P.h, bevel=.012); [box((-.24 + .12 * q, -.16, .76 + .05 * (q % 2)), (.05, .22, .11), gold(), P.h, bevel=.01) for q in range(5)]; [box((s * (.62 + .13 * j), .26, .3 - .1 * j + .1), (.06, .03, .26 - .06 * j), mat('#4a1e58', .5), P.b, bevel=.008) for s in (-1, 1) for j in range(4)]
    fb = [box((0, 0, 0), .09, glow(['#ffd23b', '#ff8a1f', '#ff4a1f'][q % 3], 3), P.o, bevel=.01) for q in range(5)]; P.fx.append(lambda t, i: [setattr(o, 'location', (.12 * wave(t, 2, q * .2), -.8, .3 - .18 * q)) or setattr(o, 'scale', ((1 - .12 * q if i > 10 else .001),) * 3) for q, o in enumerate(fb)])
boss('pixel', _, yaw=10)


# 10 MUMMY ROCK
def _(P):
    bn, sd = mat('#c9b88c', .95, coat=0), stone('#9c8458'); wr = lambda g, s: [torus((s * (.76 + .015 * j), -.03 - .035 * j, .02 - .13 * j), .2, .035, bn, g, rot=(70, s * (12 - 8 * (j % 2)), 0)).__setattr__('scale', (1, 1, 1.6)) for j in range(5)]
    hulk(P, sd, stone('#6a5636'), eye_='#5affc0', maw='#3adf9a', seed=90, back=wr); [torus((0, .02, z), .5 - .1 * (z < -.2), .045, bn, P.b, rot=(86 * 0 + 6 * (-1) ** j, 9 * (-1) ** j, 0)) for j, z in enumerate((-.5, -.38, -.24, -.1, .06))]
    plate([(-.36, -.3), (-.32, .16), (0, .32), (.32, .16), (.36, -.3), (.24, -.3), (.22, .06), (-.22, .06), (-.24, -.3)], metal('#28406e', .3), P.h, (0, -.12, .58), .16, .03); [box((s * .3, -.3, .34 + .11 * j), (.055, .02, .02), gold(), P.h, bevel=.004) for s in (-1, 1) for j in range(4)]; cone((0, -.38, .82), .05, .2, gold(), P.h)
boss('7', _)


# 11 KING KABOOM: walking powder keg
def _(P):
    ir = metal('#4a4d58', .3); hulk(P, ir, metal('#2a2c34', .45), 'flesh', '#ff6a2a', k=1.04, maw='#ff7a1a', seed=100, back=lambda g, s: (ball((s * .68, .0, .3), .27, mat('#15151a', .15, coat=1), g), tube([(s * .68, 0, .55), (s * .72, 0, .66), (s * .84, 0, .7)], .025, mat('#b89a68'), g, smooth=True), ball((s * .86, 0, .71), .05, glow('#ffd23b', 8), g)))
    ball((0, -.34, .02), .17, glow('#ff6a1a', 6), P.b); torus((0, -.36, .02), .2, .04, metal('#8a2a22', .3), P.b); [box((0, -.5, .02 + .09 * j), (.17, .015, .014), ir, P.b, bevel=.004) for j in (-1, 0, 1)]
    plate([(-.24, 0), (-.3, .24), (-.12, .12), (0, .32), (.12, .12), (.3, .24), (.24, 0)], gold(), P.h, (0, -.2, .68), .1, .02)
boss('8', _)


# 12 CHEF SHARKUCCINO: shark brute, coffee cup on its head
def _(P):
    c, w = clay('#3f6680'), clay('#b9c4c8'); hulk(P, c, w, 'flesh', head=False, claw=TOOTH, seed=110, back=lambda g, s: plate([(0, 0), (.3, .32), (.18, -.12)], c, g, (s * .86, .02, -.3), .03, .02, (0, 0, 0 if s > 0 else 180)))
    tube([(0, 0, .42), (0, -.4, .46), (0, -.86, .5)], .3, c, P.h, smooth=True, radii=[.33, .27, .04]); ball((0, -.36, .3), (.2, .3, .09), mat('#3a0a10', .4), P.h); P.eyes = eyes(P.h, .23, .56, -.36, .075, mean=18, iris='#ffe06a'); [cone((x, -.62 + abs(x) * 1.1, .31), .028, .13, TOOTH, P.h, rot=(180, 0, 0), tip=.003, seg=6) for x in (-.21, -.15, -.09, -.03, .03, .09, .15, .21)]; [box((s * .29, -.06 + .07 * j, .36), (.012, .012, .08), mat('#14222c'), P.h, bevel=.004) for s in (-1, 1) for j in range(3)]
    plate([(-.2, 0), (.1, .42), (.18, 0)], c, P.b, (0, .34, .3), .04, .03, (0, 0, 90)); q = grp('cup', (0, 0, .72), P.h); cyl((0, .0, .86), .19, .3, mat('#e6dfd2', .3, coat=1), q, r2=.25); ball((0, .0, .99), (.22, .22, .05), mat('#5a3420', .3), q); torus((.28, .0, .87), .08, .025, mat('#e6dfd2', .3), q)
boss('brainrot', _, yaw=-26)


# 13 NOTHING NED: void wraith
def _(P):
    v = mat('#0e0a16', .3, coat=.9, tex='stone'); g_ = glow('#b04bff', 6); hulk(P, v, mat('#07050c', .4), 'rock', '#ff4ae0', False, claw=glow('#a43fff', 3), horns=v, maw='#c04bff', seed=130, back=spk(v, .7, .1)); veins(g_, P.b, 9, 8); torus((0, .1, .1), .98, .022, glow('#b04bff', 4), P.b, rot=(78, 16, 0))
boss('9', _, floaty=True)


# 14 GALAXY GUS: star titan
def _(P):
    gx = mat('#8a4ad8', .12, coat=1, tex='galaxy'); hulk(P, gx, metal('#2a2448', .25), 'rock', '#7ae8ff', maw='#ff6ad0', claw=gold(), seed=140, back=lambda g, s: torus((s * .68, .02, .2), .34, .03, gold(), g, rot=(70, s * 24, 0))); ball((0, -.36, .04), .13, glow('#ff9ae8', 6), P.b); torus((0, -.38, .04), .17, .03, gold(), P.b)
    r = grp('r', (0, 0, .5), P.h); torus((0, -.1, .56), .44, .025, gold(), r, rot=(66, 14, 0)); P.wag.append((r, 8, 1, 0, 'rot')); st = [ball((0, 0, 0), .035, glow('#fff0c0', 6), P.o) for _ in range(6)]; orbit(P, st, 1.0, .1); q = P.fx.pop(); P.fx.append(lambda t, i: q(t))
boss('10', _, floaty=True)


# 15 COMMANDER ZORP: armoured alien
def _(P):
    ar, sk = metal('#5a6476', .28), clay('#5c8a4a'); hulk(P, ar, metal('#2c313c', .4), 'flesh', head=False, seed=150, back=lambda g, s: (box((s * .7, -.02, .34), (.25, .24, .06), metal('#8c3030', .3), g, (0, s * 22, 0), .03), box((s * .82, -.34, -.34), (.07, .03, .16), glow('#4ad8ff', 4), g, bevel=.01)))
    ball((0, -.14, .56), (.3, .3, .36), sk, P.h); ball((0, -.26, .36), (.17, .2, .13), sk, P.h); torus((0, -.06, .26), .3, .06, ar, P.h, rot=(0, 0, 0)); [ball((s * .14, -.38, .52), (.11, .07, .075), mat('#07080c', .05, coat=1), P.h, rot=(0, s * 24, 0)) for s in (-1, 1)]; P.eyes = eyes(P.h, .14, .52, -.44, .06, mean=24, iris='#ff5ad0')
    [tube([(s * .16, -.1, .84), (s * .26, .1, 1.0), (s * .4, .2, .98)], .05, sk, P.h, smooth=True, radii=[.06, .045, .015]) for s in (-1, 1)]; box((0, -.44, .3), (.07, .02, .01), mat('#0b090c'), P.calm, bevel=.003); ball((0, -.42, .29), (.09, .05, .07), mat('#1a0608'), P.roar); ball((0, -.36, .04), .09, glow('#4ad8ff', 6), P.b)
boss('orbit', _, yaw=-6)


# 16 GUMMY GOLIATH: hard candy brute
def _(P):
    j = lambda c: mat(c, .05, coat=1, emit=.2, sss=.1); m = j('#b8245e'); [0 for _ in ()]; hulk(P, m, j('#6e1238'), 'rock', '#ffe06a', claw=j('#f4e6ea'), maw='#ff8ac0', horns=twotone('stripes', '#c8202c', '#f0e6e0', scale=7), seed=160, back=spk(gem('#ff9ac8', 1), .55, .12))
    rr = random.Random(4); [box((rr.uniform(-.4, .4), -.42, rr.uniform(-.1, .24)), (.035, .012, .012), mat(c, .4), P.b, rot=(0, rr.uniform(0, 90), 0), bevel=.004) for c in RB * 2]
boss('11', _)


# 17 BEEP-BOOP 3000: mining mech
def _(P):
    st, yl = metal('#7d8592', .3), metal('#c08a22', .35); o_ = glow('#ff3a2a', 7); hulk(P, yl, metal('#33373f', .4), 'box', head=False, claw=steel(), seed=170, back=lambda g, s: ([cyl((s * (.6 + .1 * j), .12, .5), .035, .24, metal('#2a2c33', .4), g) for j in range(3)], cyl((s * .82, -.12, -.36), .24, .06, st, g, rot=(0, 0, 0))))
    box((0, -.16, .48), (.27, .24, .2), st, P.h, bevel=.03); box((0, -.4, .5), (.23, .02, .06), mat('#0a0a0c', .1, coat=1), P.h, bevel=.01); box((0, -.34, .7), (.29, .1, .03), yl, P.h, (10, 0, 0), .01); P.eyes = []
    for s in (-1, 1): e = grp('e', (s * .1, -.43, .5), P.h); ball((s * .1, -.43, .5), (.055, .02, .035), o_, e); P.eyes.append(e); cyl((s * .3, -.12, .48), .09, .08, yl, P.h, rot=(0, 90, 0))
    [box((x, -.41, .36), (.018, .015, .04), mat('#101014'), P.h, bevel=.004) for x in (-.15, -.09, -.03, .03, .09, .15)]; box((0, -.42, .36), (.17, .02, .045), o_, P.roar, bevel=.01); ge = [gear(.2, steel(), P.b, (s * .2, -.4, .04), 10, .035) for s in (-1, 1)]; P.fx.append(lambda t, i: [setattr(o, 'rotation_euler', (pi / 2, 0, 0)) or o.rotation_euler.rotate_axis('Z', t * 2 * pi / 10 * q) for o, q in zip(ge, (1, -1))]); [ball((s * .2, -.44, .04), .06, glow('#ffb52e', 5), P.b) for s in (-1, 1)]
boss('12', _)


# 18 THE OBBY OVERLORD
def _(P):
    M = lambda c: mat(c, .35, coat=.6); hulk(P, M('#2f5f8c'), M('#8c2a24'), 'box', '#ffe06a', maw='#ff6a1a', claw=M('#c89a2a'), seed=185)
    def studs(g, x, y, z, w, d, c, n=2): box((x, y, z), (w, d, .05), M(c), g, bevel=.012); [cyl((x + w * (2 * (i + .5) / n - 1), y + d * (j - .5), z + .075), .055, .05, M(c), g, bevel=.012) for i in range(n) for j in range(2)]
    [studs(P.arms[i][0], s * .68, .02, .42, .23, .22, '#c89a2a') for i, s in enumerate((-1, 1))]; studs(P.h, 0, -.16, .7, .23, .23, '#8c2a24'); [box((s * .23, -.4, .02), (.17, .03, .13), M(c), P.b, bevel=.012) for s, c in ((-1, '#3a7a44'), (1, '#b86a24'))]
    box((0, .0, -1.1), (.85, .42, .04), mat('#ff5a1f', .6, tex='lava'), P.o)
boss('obby', _, yaw=8)


# 19 SNOOZE KING: the nightmare under the hood
def _(P):
    cl = clay('#3a3260'); hulk(P, cl, clay('#221d3c'), 'flesh', '#ffe49a', False, claw=mat('#b8b0d8', .3), maw='#8a7aff', seed=190, jaw=False, back=lambda g, s: [cone((s * (.74 + .07 * j), .02, -.2 - .06 * j), .09, .5, cl, g, rot=(180, s * -10, 0), tip=.004, seg=6) for j in range(3)])
    hd = grp('c', (0, 0, .5), P.h); tube([(0, .02, .5), (.02, .06, .78), (.2, .12, 1.02), (.42, .02, .94)], .3, cl, hd, smooth=True, radii=[.42, .3, .13, .03]); ball((0, -.26, .48), (.28, .16, .3), mat('#050409', .8), hd); ball((.44, 0, .92), .06, glow('#ffe49a', 5), hd); P.wag.append((hd, 4, 1, 0, 'rot')); P.eyes = eyes(P.h, .11, .5, -.44, .085, mean=20, iris='#ffe49a')
    m_ = plate([(.2 * cos(a), .2 * sin(a)) for a in [math.radians(60 + 24 * q) for q in range(11)]] + [(.05 + .15 * cos(a), .15 * sin(a)) for a in [math.radians(290 - 20 * q) for q in range(11)]], glow('#ffe49a', 3), P.b, (0, -.42, .02), .015, .006)
boss('13', _, floaty=True)


# 20 ERR0R GOLEM
def _(P):
    k_ = metal('#25332c', .3); gl = glow('#3dff7a', 5); mg = glow('#ff3fd0', 4); hulk(P, k_, mat('#0a0f0c', .4), 'box', '#ff3b5c', maw='#3dff7a', claw=gl, seed=200, jaw=False); rr = random.Random(8); pcs = []
    for q in range(16): w = rr.uniform(.06, .2); z = rr.uniform(-.5, .75); x = rr.uniform(-.5, .5); o = box((x, -.42, z), (w, .02, rr.choice((.014, .03))), (gl, gl, mg, glow('#3df0ff', 4))[q % 4], P.b if z < .25 else P.h, bevel=.003); pcs.append((o, o.location.x, rr.random()))
    [box((x, y, z), (q, q, q), k_, P.b, bevel=.006) for x, y, z, q in ((-.55, 0, .62, .07), (-.7, .1, .8, .05), (.62, 0, .66, .08), (.84, .1, .82, .045), (.5, .05, .86, .035))]
    P.fx.append(lambda t, i: [setattr(o.location, 'x', x + (.22 if (i > 9 or i == 8) else .1) * (r - .5) * (((int(t * 7) * 7 + int(r * 97)) % 3) - 1)) for o, x, r in pcs])
boss('14', _)


# 21 THE LAST ROCK
def _(P):
    d = mat('#1c1922', .3, coat=.8, tex='stone'); gd = glow('#ffb83a', 7); part = hulk(P, d, mat('#0d0b10', .3, coat=1), 'rock', '#ffe08a', maw='#ffb02e', claw=gold(), horns=d, seed=210, k=1.03, back=lambda g, s: (spk(gem('#ffcf6a', 2), .6, .1)(g, s), torus((s * .8, -.1, -.14), .19, .03, gold(), g, rot=(16, s * 14, 0)))); veins(gd, P.b, 12, 9)
    ball((0, -.36, .04), .11, gd, P.b); torus((0, -.38, .04), .15, .03, gold(), P.b); [crystal((x, -.02, .66), (x * 1.6, .1, 1), L, .06, gem(c, 2), P.h) for x, L, c in ((0, .42, '#ffffff'), (-.13, .32, '#ff7a5a'), (.13, .32, '#5ad8ff'))]
    hl = grp('hl', (0, .3, .3), P.o); [plate([(-.04, .9), (0, 1.12), (.04, .9)], gold(), hl, (0, .4, .1), .015, .01, (0, a, 0)) for a in range(-105, 106, 21)]; torus((0, .4, .1), .88, .025, gd, hl); P.wag.append((hl, 5, 1, 0, 'rot'))
boss('15', _, zoom=2.95)
ASSETS['golem'] = (ASSETS['boss_2'][0], 8, dict(zoom=2.75, tilt=6))
