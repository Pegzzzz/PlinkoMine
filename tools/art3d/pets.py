from toy import *
from board import gear
F = 8  # frames 0-6 loop, 7 = blink


def pet(name, build, zoom=2.35, yaw=14, idle='bob', tilt=8):
    """build(P) fills parts: P.o whole, P.b body, P.h head, P.wag [(grp, amp, speed, phase, axis)]"""
    def f():
        class P: pass
        P.o = grp('o', (0, 0, -.85)); P.b = grp('b', (0, 0, -.7), P.o); P.h = grp('h', (0, 0, -.15), P.b); P.wag = []; P.eyes = []; P.fx = []
        build(P)

        def p(i, t):
            blink = i == 7; t = (i % 7) / 7
            if idle == 'float': pose(P.o, dz=.07 * wave(t), rot=3 * wave(t, 1, .25))
            elif idle == 'hop': pose(P.o, dz=.12 * max(0, wave(t)), sx=1 - .05 * wave(t), sz=1 + .07 * wave(t))
            else: pose(P.b, sx=1 + .025 * wave(t), sz=1 - .035 * wave(t))
            pose(P.h, dz=.025 * wave(t, 1, -.12), rot=3.5 * wave(t, 1, .1))
            for g, amp, k, ph, ax in P.wag: pose(g, **{ax: amp * wave(t, k, ph)})
            for e in P.eyes: pose(e, sz=.1 if blink else 1)
            for q in P.fx: q(t)
        return p
    ASSETS['pet_' + name] = (f, F, dict(zoom=zoom, yaw=yaw, tilt=tilt))


def chibi(P, c, c2=None, belly=None, ears=None, inner=None, muzzle=None, nose='#2a1838', iris=None, eyer=.15, eyez=.26, eyex=.27, feet=None, arms=True, head=(.6, .52, .52), body=(.4, .36, .4), cheek='#ff7aa8', mouth='smile', tail=None, collar=None, white='#ffffff', mean=0, hz=.16, pupil='#1a0b2e'):
    """the family body plan: animal proportions, seated: deep chest, haunches, front legs, tapering head"""
    c2 = c2 or c; M = c; b, h = P.b, P.h; bx, bz = body[0], body[2]
    ball((0, .12, -.5), (bx * 1.02, .42, bz * 1.12), M, b, rot=(-14, 0, 0)); ball((0, -.04, -.24), (bx * .8, .34, bz * .95), M, b)
    if belly: ball((0, -.2, -.32), (bx * .56, .24, bz * .8), belly, b)
    for s in (-1, 1):
        ball((s * bx * .86, .06, -.68), (.2, .3, .25), c2, b, rot=(0, s * -12, 0)); ball((s * (bx * .86 + .04), -.24, -.87), (.13, .24, .085), feet or c2, b)
        if arms:
            a = grp('a', (s * .24, -.2, -.3), b); cap((s * .25, -.2, -.34), (s * .2, -.32, -.78), .1, c2, a, r2=.075); ball((s * .2, -.38, -.86), (.1, .15, .075), feet or c2, a); P.wag.append((a, 3 * s, 1, .1, 'rot'))
    head = [q * .84 for q in head]; eyex *= .82; ball((0, .02, hz + .02), (head[0] * .94, head[1], head[2] * .92), M, h); y = -head[1] * .84
    for s in (-1, 1): ball((s * head[0] * .5, y * .62, hz - .12), (head[0] * .42, head[1] * .42, head[2] * .36), M, h)  # jaw
    if muzzle: ball((0, y - .02, hz - .15), (.19, .27, .14), muzzle, h); ball((0, y - .27, hz - .08), (.075, .055, .05), mat(nose, .1, coat=1), h)
    P.eyes = eyes(h, eyex, eyez - .16 + hz, y + .04, eyer, iris=iris, white=white, mean=mean, pupil=pupil)
    if cheek: cheeks(h, eyex + .17, eyez - .39 + hz, y + .1, cheek)
    my = y - .24 if muzzle else y - .03; mz = hz - (.23 if muzzle else .16)
    if mouth == 'open': smile(h, mz + .02, my, .09, open_=True)
    elif mouth: smile(h, mz, my, .08)
    if ears:
        kind, eh, ew, ex, ez, tilt = ears
        for s in (-1, 1):
            if kind == 'flop': e = grp('e', (s * ex, 0, ez), h); ball((s * (ex + .06), .02, ez - eh * .5), (ew, ew * .7, eh * .56), c2, e, rot=(0, s * -tilt, 0))
            else: e = ear(h, s * ex, ez, eh, ew, c2, inner, tilt=tilt, pointy=kind == 'tri')
            P.wag.append((e, 6 * s, 1, .2, 'rot'))
    if collar: torus((0, -.02, -.25), .34, .055, collar, b, rot=(8, 0, 0))
    if tail:
        t = grp('t', (.25, .3, -.6), b); tail(t); P.wag.append((t, 16, 1, 0, 'rot'))


def wings(P, m, m2=None, kind='bat', x=.42, z=0, y=.3, size=1, amp=22, k=1, parent=None):
    for s in (-1, 1):
        w = grp('w', (s * x * .6, y, z), parent or P.b)
        if kind == 'bat': O = [(0, .1), (.35, .5), (.75, .45), (.68, .12), (.5, .2), (.42, -.08), (.24, .06), (.05, -.2)]
        elif kind == 'feather': O = [(0, .15), (.35, .5), (.8, .62), (.72, .4), (.78, .22), (.6, .14), (.6, -.04), (.4, -.06), (.05, -.2)]
        else: O = [(0, 0), (.2, .55), (.62, .72), (.8, .4), (.5, .05), (.62, -.25), (.4, -.5), (.1, -.35)]
        plate([(s * a * size, b * size) for a, b in O][::s], m, w, (s * x * .6, y, z), .03, .04, smooth=kind != 'bat')
        if m2: plate([(s * a * size * .62 + s * .06, b * size * .62) for a, b in O][::s], m2, w, (s * x * .6, y - .07, z + .03), .01, .02, smooth=kind != 'bat')
        P.wag.append((w, s * amp, k, 0, 'rot'))


def tailtube(c, pts, r=.09, r2=None, tip=None):
    def f(g):
        tube(pts, r, c, g, smooth=True, r2=r2)
        if tip: ball(pts[-1], tip[0], tip[1], g)
    return f


curl = [(.25, .3, -.6), (.55, .32, -.5), (.68, .3, -.2), (.6, .3, .05)]
def orbit(P, objs, R=.95, z=0, k=1):
    """small things circling the pet"""
    n = len(objs)
    def q(t):
        for i, o in enumerate(objs): a = 2 * pi * (t * k + i / n); o.location = (R * cos(a), R * .5 * sin(a), z + .12 * sin(a * 2))
    P.fx.append(q)


# ----------------------------------------------------------------- RARITY 1-2
def _(P):
    s = stone('#aaa3c6'); chibi(P, s, stone('#7f78a0'), clay('#ece6ff'), ('flop', .62, .15, .54, .42, 12), muzzle=clay('#f2ecff'), collar=mat('#ff3f6e'), tail=tailtube(stone('#7f78a0'), [(.25, .3, -.6), (.5, .3, -.42), (.58, .3, -.2)], .08))
    crystal((0, 0, .62), (0, -.1, 1), .34, .11, gem('#48e6ff'), P.h); crystal((-.12, 0, .6), (-.5, 0, 1), .22, .08, gem('#b06bff'), P.h)
pet('pebblepup', _)


def _(P):
    c = clay('#8d74b8'); chibi(P, c, clay('#6d5698'), clay('#d8c8f0'), ('tri', .5, .2, .38, .52, 20), clay('#ff9ec4'), arms=False, body=(.3, .28, .32), mouth='open'); wings(P, clay('#6d5698'), clay('#a68ad0'), 'bat', .4, -.35, size=1.05, amp=26)
    for s in (-1, 1): cone((s * .06, -.5, -.02), .025, .07, mat('#fff'), P.h, rot=(180, 0, 0))
pet('dustbat', _, idle='float')


def _(P):
    c = clay('#fff8ee'); chibi(P, c, c, clay('#ffffff'), ('round', .72, .14, .22, .56, 10), clay('#8be07e'), nose='#ff7aa8', muzzle=clay('#ffffff'), cheek='#8be07e')
    for k in range(4): a = k * pi / 2 + pi / 4; ball((.34 + .1 * cos(a), -.32, .58 + .1 * sin(a)), (.1, .05, .1), mat('#36c95a', .35), P.h)
    ball((.5, .3, -.55), .15, c, P.b)
pet('cloverbun', _)


def _(P):
    c = clay('#ff9d3b'); chibi(P, c, c, clay('#fff0da'), ('tri', .42, .22, .36, .56, 14), clay('#ff8aa8'), muzzle=clay('#fff0da'), nose='#ff5c8a', tail=tailtube(c, curl, .08), iris='#3dcf5c')
    for x in (-.16, 0, .16): cap((x, -.36, .62), (x * .8, -.47, .48), .035, clay('#c9621a'), P.h)
    plate([(-.62, .1), (.62, .1), (.48, -.4), (-.48, -.4)], wood('#a4663a'), P.b, (0, -.36, -.52), .08, .05); [cyl((s * .34, -.5, -.92), .12, .08, mat('#5a5478', .3, .5), P.b, rot=(90, 0, 0)) for s in (-1, 1)]
pet('cartcat', _)


def _(P):
    s = stone('#c4614a'); rock((0, 0, -.25), .62, s, P.b, 5, .1); P.eyes = []
    for k in (-1, 1): cap((k * .22, -.2, .15), (k * .25, -.25, .5), .06, s, P.h); P.eyes.append(eye(P.h, k * .25, .6, -.28, .17))
    smile(P.b, -.28, -.6, .13); cheeks(P.b, .34, -.22, -.52)
    for k in (-1, 1):
        for j in range(3): cap((k * .45, 0, -.45), (k * (.72 - .08 * j), -.25 + .22 * j, -.86), .055, s, P.b)
        a = grp('a', (k * .5, -.2, -.1), P.b); cap((k * .5, -.2, -.15), (k * .78, -.3, .1), .07, s, a); ball((k * .82, -.32, .3), (.19, .13, .22), clay('#ff7a5c'), a); plate([(-.05, 0), (0, .24), (.07, 0)], mat('#2a1020'), a, (k * .82, -.42, .33), .02, .01); P.wag.append((a, 12 * k, 1, 0, 'rot'))
    crystal((.1, .1, .25), (.2, .2, 1), .34, .12, gem('#ffb52e'), P.b)
pet('rockcrab', _, yaw=0)


def _(P):
    c = clay('#ffdf3b'); chibi(P, c, mat('#ff9a2e', .35), clay('#fff3a8'), None, mouth=None, arms=False)
    ball((0, -.52, .0), (.2, .2, .07), mat('#ff8a1f', .3), P.h); ball((0, -.5, -.05), (.15, .15, .05), mat('#e86a10', .3), P.h); tube([(0, 0, .66), (.05, 0, .82), (.16, 0, .84)], .05, c, P.h, smooth=True)
    wings(P, clay('#ffcf1a'), None, 'feather', .5, -.45, .05, .5, 14)
    box((0, -.05, .74), (.26, .24, .1), mat('#2fa84a', .4), P.h, bevel=.05); cyl((0, -.05, .64), .42, .05, mat('#2fa84a', .4), P.h)
pet('duckling', _)


# ----------------------------------------------------------------- RARITY 3-4
def _(P):
    c = clay('#7a5a48'); chibi(P, c, clay('#ffb39c'), clay('#b8917a'), None, muzzle=clay('#ffb39c'), nose='#ff5c7a', eyer=.12, eyex=.25)
    q = grp('d', (0, 0, .62), P.h); cyl((0, 0, .6), .42, .14, mat('#ffc62e', .3), q)
    for k in range(4): cyl((0, 0, .72 + .1 * k), .3 - .07 * k, .1, steel() if k % 2 else mat('#9aa3c4', .3, .6), q, r2=.25 - .07 * k)
    P.fx.append(lambda t: pose(q, yaw=90 * t)); [torus((s * .27, -.42, .27), .17, .035, steel(), P.h) for s in (-1, 1)]
pet('drillmole', _)


def _(P):
    c = mat('#4a2230', .4, tex='lava'); chibi(P, c, clay('#ff7a3c'), None, ('tri', .3, .17, .36, .54, 30), clay('#ffb52e'), cheek='#ffb52e', iris='#ffb52e', tail=tailtube(clay('#ff7a3c'), [(.2, .35, -.5), (.42, .38, -.4), (.36, .38, -.25), (.5, .38, -.2)], .05))
    ball((0, -.5, .0), (.2, .13, .15), clay('#ff9a5c'), P.h); [ball((s * .07, -.63, 0), (.035, .02, .05), mat('#4a1020'), P.h) for s in (-1, 1)]
    fl = plate([(-.16, 0), (-.2, .2), (-.06, .16), (0, .42), (.1, .18), (.2, .24), (.16, 0)], glow('#ffb52e', 2), P.h, (0, 0, .62), .05, .03); P.fx.append(lambda t: setattr(fl, 'scale', (1, 1, 1 + .25 * wave(t, 2))) if False else None)
pet('magmapig', _)


def _(P):
    c = clay('#b06bff'); chibi(P, c, c, clay('#f3e4ff'), ('tri', .52, .22, .36, .52, 16), clay('#ff8ae8'), muzzle=clay('#f8ecff'), iris='#ff5cd6')
    t = grp('t', (.3, .3, -.6), P.b); [crystal((.35 + .06 * k, .35, -.62 + .02 * k), (.35 + .28 * k, .1, 1 - .2 * k), .95 - .13 * k, .17, gem(['#ff6fe0', '#b98aff', '#7ad8ff'][k]), t) for k in range(3)]; P.wag.append((t, 8, 1, 0, 'rot'))
    cutgem((0, -.5, .5), .12, gem('#ff6fe0', .8), P.h, rot=(60, 0, 0))
pet('gemfox', _)


def _(P):
    c = clay('#5aa0e8'); chibi(P, c, mat('#ffb52e', .4), clay('#d8f0ff'), None, arms=False, eyer=.23, eyex=.25, iris='#ffc62e', mouth=None, cheek=None, body=(.42, .36, .42))
    cone((0, -.58, .12), .07, .18, mat('#ff9a2e', .3), P.h, rot=(150, 0, 0)); [crystal((s * .36, 0, .54), (s * .5, -.1, 1), .42, .12, gem('#7af3ff', .6), P.h) for s in (-1, 1)]; crystal((0, 0, .62), (0, 0, 1), .26, .1, gem('#c8fbff', .6), P.h); wings(P, clay('#3b7ac8'), clay('#8ac8ff'), 'feather', .5, -.4, .05, .7, 16)
pet('crystalowl', _)


def _(P):
    c = clay('#4a5aa8'); chibi(P, c, clay('#33407e'), None, ('flop', .3, .1, .6, .28, 60), muzzle=clay('#c8d0ff'), nose='#22183a')
    for s in (-1, 1): tube([(s * .5, 0, .42), (s * .78, -.05, .5), (s * .84, -.1, .82)], .1, mat('#ffe95c', .3, emit=.6), P.h, smooth=True, r2=.02)
    for k in range(5): ball((-.28 + .14 * k, -.28, .6 - .05 * abs(k - 2)), (.13, .16, .17), clay('#7a8af0'), P.h)
    plate([(-.05, .3), (.14, .3), (.03, .06), (.15, .06), (-.12, -.32), (-.03, -.03), (-.15, -.03)], glow('#ffe93b', 1.8), P.b, (0, -.38, -.5), .03, .015)
    bz = [plate([(-.05, .22), (.1, .22), (.02, .04), (.11, .04), (-.09, -.24), (-.02, -.02), (-.11, -.02)], glow('#fff27a', 3), P.o, (0, 0, 0), .01, .01) for _ in range(2)]; orbit(P, bz, .92, .1)
pet('thunderyak', _)


def _(P):
    c = clay('#ffc02e'); chibi(P, c, clay('#ffe0a0'), clay('#fff3d0'), ('round', .26, .15, .4, .5, 30), clay('#ff9ab0'), muzzle=clay('#fff3d0'), nose='#ff5c7a', body=(.46, .4, .4), head=(.64, .54, .5)); ball((0, -.5, -.42), (.2, .1, .2), gold(), P.b); text3('$', mat('#a4600a'), P.b, (0, -.6, -.42), .28, .01) if False else plate(starpts(5, .11, .055), mat('#fff6c0', .2, emit=.6), P.b, (0, -.6, -.42), .01, .01)
    plate([(-.26, 0), (-.3, .26), (-.14, .14), (0, .32), (.14, .14), (.3, .26), (.26, 0)], gold(), P.h, (0, -.05, .62), .12, .03)
pet('goldhamster', _)


# ----------------------------------------------------------------- RARITY 5-6
def _(P):
    c = clay('#2ee6c8'); chibi(P, c, clay('#1fb8b0'), clay('#ffe06a'), None, iris='#ff3fa8', muzzle=clay('#7af5e0'), nose='#12525a', tail=tailtube(c, curl, .12, .04, (.09, glow('#ff4fd0', 2))))
    for s in (-1, 1): cone((s * .3, .05, .74), .09, .34, glow('#ff5cd6', 1.2), P.h, rot=(0, s * 22, 0))
    for k in range(3): plate([(-.1, 0), (0, .2), (.1, 0)], glow('#ff5cd6', 1.2), P.h, (0, -.1 + .18 * k, .66 - .03 * k), .02, .02)
    wings(P, clay('#1fb8b0'), glow('#ff7ae0', .8), 'bat', .5, -.35, .3, .95, 20)
pet('neondragon', _)


def _(P):
    c = clay('#e4f6ff'); chibi(P, c, clay('#bfe4fa'), clay('#ffffff'), ('round', .3, .17, .42, .5, 34), clay('#7ac8ff'), muzzle=clay('#ffffff'), nose='#2a4a7a', iris='#38a8ff', body=(.48, .4, .42)); torus((0, -.02, -.24), .38, .09, mat('#ff4f6a', .6), P.b, rot=(8, 0, 0)); box((.2, -.42, -.42), (.09, .04, .2), mat('#ff4f6a', .6), P.b, bevel=.03)
    for x, z, L in ((-.2, .64, .3), (0, .68, .42), (.2, .64, .3)): crystal((x, 0, z - .06), (x, 0, 1), L, .1, gem('#8ae8ff', .6), P.h)
pet('frostbear', _)


def _(P):
    ball((0, 0, .2), (.66, .6, .5), mat('#ff8ae8', .08, coat=1, trans=.35, emit=.35), P.h); ball((0, .05, .16), (.4, .36, .34), glow('#ffe0fa', .8), P.h); torus((0, 0, .0), .6, .08, mat('#ffb0f0', .2, emit=.4), P.h, rot=(0, 0, 0)); P.eyes = eyes(P.h, .24, .16, -.56, .16); smile(P.h, .0, -.62, .08); cheeks(P.h, .42, .04, -.5)
    for k in range(6):
        x = -.45 + .18 * k; g = grp('t', (x, 0, -.05), P.b); tube([(x, 0, -.05), (x + .07, 0, -.35), (x - .06, 0, -.6), (x + .04, 0, -.88)], .07, mat(['#b98aff', '#7ad8ff'][k % 2], .2, emit=.4), g, smooth=True, r2=.03); P.wag.append((g, 9, 1, k * .16, 'rot'))
    st = [plate(starpts(5, .15, .07), glow('#fff27a', 1.6), P.o, (0, 0, 0), .02, .02) for _ in range(3)]; orbit(P, st, .92, .1)
pet('starjelly', _, idle='float', yaw=0)


def _(P):
    c = mat('#1d1f3a', .3, coat=1); chibi(P, c, glow('#3dff8a', .8), None, ('tri', .46, .22, .36, .54, 14), glow('#ff3fd0', 1), iris='#3dff8a', cheek='#3dff8a', tail=tailtube(glow('#3dff8a', 1), [(.25, .3, -.6), (.5, .3, -.6), (.5, .3, -.3), (.72, .3, -.3), (.72, .3, 0)], .06))
    bx = [(box((x, y, z), s, glow(k, 1.3), P.h, bevel=.01), i) for i, (x, y, z, s, k) in enumerate([(-.6, -.1, .3, (.12, .1, .04), '#ff3fd0'), (.62, -.1, .1, (.14, .1, .04), '#3dffea'), (.5, -.2, .5, (.1, .08, .03), '#3dff8a'), (-.52, -.2, -.05, (.09, .08, .03), '#3dffea')])]
    P.fx.append(lambda t: [setattr(o.location, 'x', o.location.x) or setattr(o, 'scale', (1 + .7 * abs(wave(t, 2, i * .3)), 1, 1)) for o, i in bx])
pet('glitchcat', _)


def _(P):
    c = mat('#4a1f8a', .15, coat=1, tex='galaxy'); ball((0, 0, .22), (.56, .5, .62), c, P.h); P.eyes = eyes(P.h, .24, .06, -.47, .19, iris='#ff3fd0'); smile(P.h, -.16, -.5, .08); [plate([(0, .1), (s * .4, .3), (s * .3, -.1), (0, -.15)][::s], mat('#8a3fe8', .3), P.h, (s * .35, .1, .55), .03, .04) for s in (-1, 1)]
    for k in range(6):
        x = -.42 + .168 * k; g = grp('t', (x * .8, 0, -.3), P.b); tube([(x * .8, 0, -.25), (x * 1.2, -.1, -.55), (x * 1.9, -.15, -.78), (x * 2.0, -.15, -.55)], .1, mat('#7a3fe0', .2, coat=1), g, smooth=True, r2=.04); P.wag.append((g, 8, 1, k * .15, 'rot'))
pet('voidsquid', _, idle='float', yaw=0)


def _(P):
    c = clay('#b08a6a'); chibi(P, c, clay('#8a6648'), clay('#e8d0b0'), None, muzzle=clay('#f0dcc0'), body=(.42, .36, .4), eyer=.15); [ball((s * .29, -.36, .24), (.19, .12, .14), clay('#7a5638'), P.h, rot=(0, s * 20, 0)) for s in (-1, 1)]
    for s in (-1, 1): box((s * .27, -.52, .27), (.2, .04, .13), mat('#ff3fd0', .08, coat=1, emit=.6), P.h, bevel=.05)
    box((0, -.52, .3), (.1, .03, .03), gold(), P.h); d = grp('d', (0, 0, .92), P.o)
    b = ball((0, 0, .95), .24, steel(), d, seg=12); b.data.polygons.foreach_set('use_smooth', [False] * len(b.data.polygons)); [ball((.2 * cos(k), -.2 * abs(sin(k)) - .06, .95 + .14 * sin(k * 2.3)), .045, glow(RB[k % 7], 2.5), d) for k in range(7)]; P.fx.append(lambda t: pose(d, yaw=60 * t))
pet('discosloth', _, zoom=2.5)


# ----------------------------------------------------------------- RARITY 7-8
def _(P):
    c = mat('#2f4ad8', .12, coat=1, tex='galaxy'); ball((-.05, 0, -.05), (.78, .56, .54), c, P.b); ball((-.1, -.12, -.24), (.66, .5, .36), clay('#e4ecff'), P.b); P.eyes = [eye(P.b, -.42, .02, -.5, .15), eye(P.b, .12, .02, -.56, .15)]; smile(P.b, -.2, -.6, .12, x=-.15); cheeks(P.b, .0, -.1, -.6) if False else None
    t = grp('t', (.6, 0, .05), P.b); tube([(.55, 0, .0), (.8, 0, .15), (.9, 0, .38)], .16, c, t, smooth=True, r2=.07); [plate([(0, 0), (s * .14, .22), (s * .36, .24), (s * .22, .02)][::s], mat('#5a7aff', .3), t, (.9, 0, .4), .03, .04) for s in (-1, 1)]; P.wag.append((t, 12, 1, 0, 'rot'))
    f = grp('f', (.1, -.5, -.25), P.b); ball((.2, -.55, -.42), (.24, .08, .12), mat('#5a7aff', .3), f, rot=(0, 35, 0)); P.wag.append((f, 16, 1, .2, 'rot'))
    for k in range(3): ball((-.15 + .13 * (k - 1), 0, .7 + .1 * (k == 1)), .08 + .03 * (k == 1), glow('#a8f0ff', 1.2), P.b)
    st = [plate(starpts(4, .13, .04), glow('#fff6c0', 3), P.o, (0, 0, 0), .01, .01) for _ in range(3)]; orbit(P, st, .95, .15)
pet('cosmicwhale', _, idle='float', yaw=0)


def _(P):
    c = clay('#ffb52e'); m = grp('m', (0, .15, .16), P.h)
    for k in range(14): a = 2 * pi * k / 14; cone((.72 * cos(a), .18, .16 + .68 * sin(a)), .17, .42, glow('#ff7a1f' if k % 2 else '#ffd23b', 1.1), m, rot=(0, 90 - math.degrees(a), 0))
    P.fx.append(lambda t: pose(m, rot=(360 / 7) * t)); chibi(P, c, clay('#ff9a1f'), clay('#fff0c0'), ('round', .2, .13, .4, .52, 30), muzzle=clay('#fff0c0'), nose='#a4400a', iris='#ff5c1f', tail=tailtube(c, curl, .06, .06, (.13, glow('#ff8a1f', 1.5))))
pet('sunlion', _, zoom=2.45)


def _(P):
    c = clay('#ffffff'); chibi(P, c, c, clay('#fff6fc'), ('round', .72, .14, .24, .56, 14), clay('#ffb8dc'), muzzle=c, nose='#ff7ab0', iris='#7ab8ff'); wings(P, mat('#ffffff', .4, emit=.3), mat('#ffe6a8', .4, emit=.3), 'feather', .5, -.35, .3, .95, 18)
    h = grp('halo', (0, 0, 1.05), P.o); torus((0, 0, 1.02), .32, .05, glow('#ffe36a', 1.8), h, rot=(12, 0, 0)); P.wag.append((h, .05, 1, 0, 'dz'))
pet('angelbunny', _, zoom=2.6)


def _(P):
    c = clay('#ff9ad8'); chibi(P, c, clay('#ff7ac8'), clay('#ffe0f4'), None, mouth='open', head=(.68, .5, .46), iris='#7a5cff', eyex=.34, tail=tailtube(c, curl, .12, .03))
    for s in (-1, 1):
        for k in range(3): g = grp('g', (s * .6, 0, .3 - .16 * k), P.h); tube([(s * .6, .05, .3 - .15 * k), (s * .8, .05, .5 - .25 * k), (s * .98, .05, .56 - .3 * k)], .075, mat(RB[(k * 2 + (s > 0)) % 7], .25, emit=.5), g, smooth=True, r2=.04); P.wag.append((g, 10 * s, 1, k * .15, 'rot'))
    q = grp('inf', (0, 0, .85), P.o); [torus((s * .14, -.05, .88), .13, .035, glow('#ffe36a', 2), q) for s in (-1, 1)]; P.wag.append((q, .05, 1, 0, 'dz'))
pet('infinitaxolotl', _, zoom=2.5)


def _(P):
    c = mat('#ff5c3b', .3, tex='rainbowz'); chibi(P, c, gold(), clay('#fff0c0'), None, mouth=None, arms=False, iris='#ff8a1f', body=(.4, .36, .42)); cone((0, -.58, .1), .08, .22, gold(), P.h, rot=(140, 0, 0))
    for k in range(3): x = -.16 + .16 * k; plate([(-.08, 0), (0, .42 + .1 * (k == 1)), (.08, 0)], glow(RB[k * 2], 1.2), P.h, (x, 0, .62), .02, .03, (0, 24 * (k - 1), 0))
    wings(P, mat('#ff8a1f', .3, emit=.3, tex='rainbowx'), None, 'feather', .5, -.35, .25, 1.1, 24)
    for k in range(3): g = grp('t', (0, .35, -.7), P.b); tube([(0, .35, -.65), (-.3 + .3 * k, .4, -.88), (-.55 + .55 * k, .4, -.98)], .08, glow(RB[k * 2 + 1], 1), g, smooth=True, r2=.03)
pet('prismphoenix', _, zoom=2.6, idle='float')


def _(P):
    c = clay('#ffffff'); chibi(P, c, clay('#ffd0ec'), None, ('tri', .3, .14, .4, .5, 20), clay('#ffb0dc'), muzzle=clay('#ffe0f2'), nose='#ff7ab0', iris='#8a5cff'); cone((0, -.2, .86), .1, .5, mat('#ffd52e', .2, .5, emit=.6), P.h, rot=(16, 0, 0)); [torus((0, -.17 - .03 * k, .74 + .12 * k), .085 - .022 * k, .018, mat('#fff', emit=.6), P.h, rot=(16, 0, 0)) for k in range(3)]
    for k in range(6): a = math.radians(75 - k * 26); ball((.44 + .2 * cos(a), .12, .22 + .5 * sin(a)), (.19, .16, .19), mat(RB[k], .4, emit=.25), P.h)
    t = grp('t', (.3, .3, -.6), P.b); [tube([(.3, .3, -.6), (.6, .32, -.35 - .1 * k), (.82, .32, -.7 + .02 * k)], .07, mat(RB[k * 2], .4, emit=.25), t, smooth=True, r2=.03) for k in range(4) if k < 4]; P.wag.append((t, 12, 1, 0, 'rot'))
pet('rainbowcorn', _, zoom=2.5)


# ----------------------------------------------------------------- CRATE / PASS EXCLUSIVES
def _(P):
    M = lambda c: mat(c, .4, coat=.3); c = M('#d99a5a'); d = M('#8a5630')
    box((0, .05, -.52), (.34, .34, .28), c, P.b, bevel=.05); [box((s * .2, y, -.86), (.11, .11, .12), d, P.b, bevel=.03) for s in (-1, 1) for y in (-.2, .28)]; box((0, 0, .16), (.5, .42, .42), c, P.h, bevel=.06); box((0, -.46, .0), (.24, .14, .15), M('#fff0da'), P.h, bevel=.04); box((0, -.62, .08), (.09, .04, .06), mat('#2a1838'), P.h, bevel=.02)
    [box((s * .56, 0, .2), (.09, .18, .26), d, P.h, bevel=.03) for s in (-1, 1)]; P.eyes = []
    for s in (-1, 1): e = grp('e', (s * .26, -.43, .28), P.h); box((s * .26, -.43, .28), (.13, .03, .13), mat('#fff', .2, emit=.2), e, bevel=.01); box((s * .22, -.47, .26), (.075, .02, .09), mat('#1a0b2e', .1), e, bevel=.01); P.eyes.append(e)
    t = grp('t', (0, .4, -.4), P.b); box((.3, .42, -.25), (.07, .07, .24), c, t, rot=(0, 30, 0), bevel=.02); P.wag.append((t, 18, 1, 0, 'rot')); box((0, .05, -.27), (.36, .36, .05), M('#3dcf5c'), P.b, bevel=.02)
pet('blockpup', _)


def _(P):
    G = 11; art = ["x.........x", "xx.......xx", "xxx.xxx.xxx", "xxxxxxxxxxx", "xxxwbxwbxxx", "x.xwbxwbx.x", "..xxxxxxx..", "...xwxwx...", "....xxx...."]
    s = .165; C1 = {'x': mat('#8a3fe8', .35), 'w': mat('#fff', .2, emit=.4), 'b': mat('#1a0b2e', .1)}; L = grp('L', (-.3, 0, 0), P.b); R = grp('R', (.3, 0, 0), P.b)
    for r, row in enumerate(art):
        for q, ch in enumerate(row):
            if ch != '.': x = (q - 5) * s; box((x, 0, .6 - r * s), (s * .49, .12, s * .49), C1[ch], L if q < 2 else R if q > 8 else P.h, bevel=.015)
    P.wag += [(L, 16, 1, 0, 'rot'), (R, -16, 1, 0, 'rot')]
pet('pixelbat', _, idle='float', yaw=20)


def _(P):
    c = clay('#e8dc9a'); ball((0, 0, -.35), (.24, .24, .48), mat('#d8c878', .7), P.b); ball((0, -.02, .28), (.42, .36, .36), c, P.h); P.eyes = eyes(P.h, .19, .3, -.3, .17, pupil='#3a2a0a', iris='#ffb52e'); smile(P.h, .1, -.38, .06); ball((0, -.1, -.02), (.34, .3, .14), mat('#fff6d0', .9), P.b); wings(P, clay('#e0cf7a'), clay('#fff0a8'), 'moth', .5, -.2, .1, 1.05, 20)
    [tube([(s * .12, 0, .6), (s * .2, 0, .8), (s * .38, 0, .88)], .035, c, P.h, smooth=True) for s in (-1, 1)]; [ball((s * .38, 0, .9), .07, glow('#fff3a0', 2.5), P.h) for s in (-1, 1)]
pet('liminalmoth', _, idle='float', yaw=0, zoom=2.45)


def _(P):
    c = clay('#ffcf6a'); chibi(P, c, clay('#ffb03b'), clay('#fff0c8'), None, mouth='open', eyer=.18, iris='#ff5c3b', tail=tailtube(c, curl, .1, .05))
    for k in range(9): a = -1.3 + .32 * k; r = .4; tube([(r * sin(a) * .7, -.1, .6), (r * sin(a) * 1.3, -.12, .72 + .05 * (k % 2)), (r * sin(a) * 1.7, -.15, .45 - .06 * (k % 3))], .055, mat('#ffe9a0', .3), P.h, smooth=True)
    ball((.12, -.1, .8), .14, mat('#ff4a3b', .3), P.h); ball((-.16, -.08, .78), .12, mat('#8a4a2a', .5), P.h); plate([(-.12, 0), (0, .1), (.12, 0), (0, -.07)], mat('#3dcf5c', .4), P.h, (.1, -.1, .95), .02, .02)
pet('noodlenewt', _)


def _(P):
    c = clay('#f0e6da'); chibi(P, c, mat('#e8ecff', .3), mat('#ff8a3b', .4), ('flop', .4, .12, .46, .34, 12), muzzle=clay('#fff'), body=(.42, .38, .4), feet=mat('#ff8a3b', .4), tail=tailtube(c, [(.25, .3, -.6), (.5, .3, -.42), (.58, .3, -.2)], .07)); ball((0, .05, -.5), (.44, .37, .41), mat('#e8ecff', .3), P.b)
    torus((0, 0, .16), .76, .028, mat('#bfe6f5', .1, coat=1, emit=.35), P.h, rot=(90, 0, 0)); tube([(.62 * cos(a), -.12, .16 + .62 * sin(a)) for a in (.45, .7, .95, 1.2)], .035, mat('#f2fcff', .1, emit=.8), P.h, smooth=True); torus((0, 0, -.32), .5, .09, mat('#ff8a3b', .3), P.b, rot=(4, 0, 0)); [plate([(-.1, .12), (.1, .12), (0, -.2)], mat('#38c8ff', emit=.6), P.b, (0, -.42, -.55), .02, .02)]
pet('astropup', _, zoom=2.5, idle='float')


def _(P):
    box((0, 0, -.2), .58, mat('#ff4a5c', .2, coat=1), P.b, bevel=.12); [ball((x, -.52, z), .1, mat('#ff7a88', .2), P.b) for x, z in ((-.38, -.62), (.38, -.62))]
    for x in (-.28, .28):
        for y in (-.25, .25): cyl((x, y, .4), .17, .14, mat('#ff4a5c', .2, coat=1), P.b, bevel=.03)
    P.eyes = eyes(P.b, .24, -.05, -.58, .18, mean=12); smile(P.b, -.36, -.6, .15, open_=True); [ball((s * .24, -.1, -.86), (.2, .25, .1), mat('#38c8ff', .3), P.o) for s in (-1, 1)]
pet('jumpycube', _, idle='hop')


def _(P):
    c = mat('#2a2640', .35, coat=.6); chibi(P, c, mat('#ffb52e', .4), clay('#5a5480'), None, arms=False, mouth=None, iris='#ffc62e'); cone((0, -.62, .1), .13, .34, mat('#ffb52e', .3), P.h, rot=(115, 0, 0)); wings(P, c, clay('#4a4470'), 'feather', .5, -.4, .05, .7, 16)
    ball((0, .02, .5), (.56, .5, .3), mat('#ffc62e', .25, coat=1), P.h); cyl((0, -.08, .46), .66, .06, mat('#ffb01e', .3), P.h); ball((0, -.5, .64), (.12, .08, .12), glow('#fff8d0', 3), P.h)
pet('minecrow', _)


def _(P):
    c = clay('#3dd88a'); chibi(P, c, clay('#2bb06e'), clay('#e0ffd8'), None, mouth='open', eyer=.21, eyex=.36, eyez=.4, iris='#ffb52e', head=(.64, .5, .44), tail=tailtube(c, [(.25, .3, -.65), (.6, .3, -.7), (.8, .3, -.45), (.62, .3, -.28), (.55, .3, -.45)], .1, .03))
    for k, (x, y, z) in enumerate([(0, 0, .58), (-.2, .1, .54), (.2, .1, .54)]): crystal((x, y, z), (x, .1, 1), .28, .1, gem(['#ff5cd6', '#38c8ff', '#ffe53b'][k], .6), P.h)
pet('gemgecko', _)


def _(P):
    c = gold(); chibi(P, c, clay('#ffd9b0'), mat('#fff0a8', .3), None, muzzle=clay('#ffc8b0'), nose='#ff5c7a', eyer=.12, eyex=.25); cyl((0, 0, .72), .3, .34, mat('#2a1840', .3, coat=1), P.h); cyl((0, 0, .57), .48, .05, mat('#2a1840', .3, coat=1), P.h); cyl((0, 0, .62), .31, .1, mat('#ff3f6e'), P.h); torus((.27, -.45, .26), .17, .03, steel(), P.h)
    co = [cyl((0, 0, 0), .14, .05, gold(), P.o, rot=(80, 0, 0)) for _ in range(3)]; orbit(P, co, .92, -.05)
pet('midasmole', _)


def _(P):
    ball((0, 0, .05), (.52, .46, .52), mat('#2a0a5a', .1, coat=1, emit=.2, emitc='#7a2fff'), P.h); fl = grp('f', (0, 0, .4), P.h)
    for k in range(5): x = -.32 + .16 * k; cone((x, .02, .6 + .12 * (2 - abs(k - 2))), .17, .55, glow('#a43fff' if k % 2 else '#ff4fe0', 1.3), fl, rot=(0, x * 60, 0))
    P.wag.append((fl, 7, 1, 0, 'rot')); P.eyes = eyes(P.h, .2, .1, -.42, .16, white='#fff0ff', iris='#ff3fe0', emit=.8); smile(P.h, -.12, -.46, .1); orb = [ball((0, 0, 0), .09, glow('#d06bff', 2), P.o) for _ in range(4)]; orbit(P, orb, .85, -.3)
    tube([(0, 0, -.35), (.12, 0, -.6), (-.05, 0, -.85)], .22, glow('#7a2fff', .8), P.b, smooth=True, r2=.03)
pet('voidwisp', _, idle='float', yaw=0)


def _(P):
    c = clay('#5a4ad8'); chibi(P, c, clay('#3f32a8'), mat('#ffe06a', .3, emit=.3), None, iris='#ffe06a', muzzle=clay('#8a7af5'), nose='#22184a', tail=tailtube(c, curl, .12, .05)); [plate(starpts(5, .16, .08), glow('#ffe36a', 1.6), P.b, (.62, .3, .12), .04, .02)]
    for s in (-1, 1): tube([(s * .28, .05, .6), (s * .42, .05, .8), (s * .38, 0, .98)], .09, glow('#ffe36a', 1), P.h, smooth=True, r2=.02)
    wings(P, mat('#8a5cff', .1, coat=1, tex='galaxy'), None, 'bat', .5, -.3, .3, 1.1, 20); st = [plate(starpts(4, .13, .04), glow('#fff6c0', 3), P.o, (0, 0, 0), .01, .01) for _ in range(3)]; orbit(P, st, 1.0, .2)
pet('stardrake', _, zoom=2.55)


def _(P):
    c = mat('#dff4ff', .8, coat=0, sss=.2); chibi(P, c, c, None, None, arms=True, body=(.5, .42, .42), head=(.6, .5, .5), iris='#38a8ff', mouth='open'); ball((0, -.18, .14), (.44, .28, .36), clay('#7ab8f0'), P.h); [cone((s * .5, 0, .56), .1, .34, mat('#fff3d0', .3), P.h, rot=(0, s * 30, 0)) for s in (-1, 1)]
    [ball((.62 * cos(a), .02, .16 + .52 * sin(a)), .15, c, P.h) for a in [k * pi / 5 for k in range(-1, 7)]]; [cone((s * .07, -.58, .06), .025, .07, mat('#fff'), P.h, rot=(180, 0, 0)) for s in (-1, 1)]
pet('frostyeti', _)


def _(P):
    c = clay('#6fcf3b'); chibi(P, c, clay('#52a828'), clay('#f0ffc8'), None, mouth=None, head=(.7, .52, .42), eyex=.32, eyez=.56, eyer=.2, iris='#ffb52e', body=(.48, .4, .38)); tube([(-.34, -.42, .06), (0, -.55, -.02), (.34, -.42, .06)], .03, mat('#1f5a1a'), P.h, smooth=True); g = grp('k', (.1, -.5, -.1), P.h)
    plate([(-.3, -.16), (.3, -.16), (.3, -.05), (.25, 0), (.3, .05), (.3, .16), (-.3, .16), (-.3, .05), (-.25, 0), (-.3, -.05)], mat('#ffc62e', .3, emit=.2), P.b, (0, -.52, -.5), .03, .02, (0, -12, 0)); plate(starpts(5, .1, .05), mat('#ff3f6e', emit=.4), P.b, (0, -.6, -.5), .01, .01)
pet('tickettoad', _)


def _(P):
    c = clay('#f0953b'); chibi(P, c, c, clay('#fff6ea'), ('tri', .46, .24, .38, .52, 18), clay('#ffd0b0'), muzzle=clay('#fff6ea'), mouth='open', feet=clay('#fff6ea')); ball((0, -.36, .34), (.1, .2, .22), clay('#fff6ea'), P.h); torus((0, -.05, -.24), .34, .05, mat('#3f6aff'), P.b, rot=(14, 0, 0)); cyl((0, -.44, -.48), .17, .06, gold(), P.b, rot=(84, 0, 0)); plate(starpts(5, .1, .05), mat('#fff6c0', emit=.7), P.b, (0, -.5, -.48), .01, .01)
    box((0, -.02, .54), (.44, .42, .05), mat('#ff3f6e', .5), P.h, bevel=.04)
pet('champcorgi', _)


def _(P):
    c = clay('#fff0d0'); chibi(P, c, mat('#ffb52e', .4), clay('#ffe0a0'), ('tri', .38, .14, .36, .54, 20), iris='#38c8ff', mouth=None, tail=tailtube(clay('#d98a3b'), curl, .06, .06, (.12, clay('#8a4a1f')))); ball((0, .05, -.52), (.42, .36, .4), clay('#d98a3b'), P.b); cone((0, -.56, .1), .13, .3, gold(), P.h, rot=(125, 0, 0)); wings(P, mat('#38c8ff', .3, tex='rainbowx'), None, 'feather', .5, -.3, .3, 1.1, 20)
    plate([(-.24, 0), (-.28, .24), (-.12, .13), (0, .3), (.12, .13), (.28, .24), (.24, 0)], gold(), P.h, (0, -.05, .64), .1, .03)
pet('seasongriffin', _, zoom=2.6)


# ----------------------------------------------------------------- WINTER
def _(P):
    c = clay('#f4f8ff'); ball((0, .1, -.42), (.58, .6, .44), c, P.b); ball((0, -.02, .1), (.54, .5, .48), c, P.h); P.eyes = eyes(P.h, .25, .18, -.42, .19); cheeks(P.h, .42, -.02, -.38); ball((0, -.46, .0), (.22, .14, .13), clay('#fff'), P.h); ball((0, -.6, .06), (.08, .05, .05), mat('#2a3a5a', .1, coat=1), P.h); smile(P.h, -.06, -.6, .07)
    for s in (-1, 1): g = grp('f', (s * .5, -.2, -.6), P.b); ball((s * .66, -.3, -.74), (.28, .18, .08), clay('#cfe0f8'), g, rot=(0, s * 15, 0)); P.wag.append((g, 12 * s, 1, 0, 'rot')); [cap((s * .2, -.56, .0 - .05 * k), (s * .46, -.54, .04 - .09 * k), .012, mat('#8a9ac0'), P.h) for k in range(2)]
    ball((0, 0, .52), (.36, .34, .22), mat('#ff4f6a', .7), P.h); torus((0, 0, .46), .37, .08, mat('#fff', .9), P.h, rot=(0, 0, 0)); ball((0, 0, .76), .11, mat('#fff', .9), P.h)
pet('snowseal', _)


def _(P):
    c = clay('#b8b4c8'); chibi(P, c, mat('#ff4f6a', .7), clay('#f4f0ff'), ('round', .44, .26, .44, .48, 40), clay('#ff9ec0'), muzzle=clay('#f4f0ff'), nose='#ff5c8a', tail=tailtube(clay('#ff9ec0'), curl, .035)); torus((0, -.02, -.24), .36, .08, mat('#3dcf8a', .7), P.b, rot=(8, 0, 0))
pet('mittenmouse', _)


def _(P):
    c = clay('#8a5a3b'); chibi(P, c, clay('#6a4028'), clay('#f0d8b8'), ('round', .16, .11, .46, .44, 40), muzzle=clay('#f8e6cc'), tail=tailtube(c, [(.25, .3, -.7), (.6, .3, -.75), (.88, .3, -.6)], .13, .05)); cyl((0, -.5, -.5), .19, .3, mat('#ff4f6a', .3, coat=1), P.b); torus((.22, -.5, -.5), .09, .03, mat('#ff4f6a', .3), P.b); cyl((0, -.5, -.35), .15, .04, mat('#5a2e18', .3), P.b); [box((x, -.5, -.31), .055, mat('#fff'), P.b, bevel=.02) for x in (-.06, .07)]
    ST = [ball((0, -.5, 0), .05, mat('#fff', .9, emit=.4), P.b) for _ in range(2)]; P.fx.append(lambda t: [setattr(o, 'location', (.05 * sin(6 * (t + k * .5)), -.5, -.25 + .3 * ((t + k * .5) % 1))) or setattr(o, 'scale', (.05 * (1 - (t + k * .5) % 1) + .015,) * 3) for k, o in enumerate(ST)])
pet('cocoaotter', _)


def _(P):
    c = clay('#4a6a8a'); chibi(P, c, clay('#33506e'), clay('#a8d0e8'), ('flop', .26, .1, .52, .4, 70), muzzle=clay('#c8e4f4'), iris='#3dffb0')
    for s in (-1, 1):
        plate([(s * a, b) for a, b in [(0, -.05), (.25, .0), (.3, .3), (.4, .08), (.5, .4), (.58, .15), (.72, .42), (.7, .05), (.45, -.18), (0, -.16)]][::s], mat('#3dffb0', .3, emit=.5, tex='rainbowx'), P.h, (s * .26, .05, .62), .04, .04, smooth=False)
    torus((0, -.02, -.24), .36, .07, mat('#b06bff', .6), P.b, rot=(8, 0, 0))
pet('auroramoose', _, zoom=2.55)


def _(P):
    c = clay('#3a3560'); chibi(P, c, mat('#ff9a2e', .4), clay('#fff'), None, arms=False, mouth=None, body=(.46, .4, .42)); ball((0, -.2, .1), (.46, .21, .36), clay('#fff'), P.h); cone((0, -.6, .06), .08, .18, mat('#ff9a2e', .3), P.h, rot=(110, 0, 0)); [(lambda g, s: (ball((s * .48, 0, -.45), (.1, .2, .3), c, g, rot=(0, s * -24, 0)), P.wag.append((g, 18 * s, 1, 0, 'rot'))))(grp('w', (s * .4, 0, -.25), P.b), s) for s in (-1, 1)]
    cone((0, 0, .86), .26, .55, twotone('stripes', '#ff3fa8', '#ffe53b', rot=(0, 1.2, 0), scale=3), P.h, rot=(0, -8, 0)); ball((-.04, 0, 1.14), .09, mat('#38c8ff', .8), P.h); cf = [box((0, 0, 0), (.06, .015, .04), glow(RB[k], .8), P.o, bevel=.01) for k in range(7)]
    P.fx.append(lambda t: [setattr(o, 'location', (-.9 + .3 * k, -.3 + .2 * (k % 3), .95 - 1.6 * ((t + k * .37) % 1))) or setattr(o, 'rotation_euler', (6 * t + k, 5 * t, k)) for k, o in enumerate(cf)])
pet('confettipenguin', _, zoom=2.6)
