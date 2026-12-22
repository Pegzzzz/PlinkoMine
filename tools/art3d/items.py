from toy import *
from board import gear


def item(name, build, zoom=2.2, amp=20, tilt=6, yaw=0, tiltz=0, bob=.03, frames=8, spin=0):
    def f():
        o = grp('o'); g = grp('g', (0, 0, 0), o); fx = build(g)
        def p(i, t):
            pose(o, rot=tiltz, dz=bob * wave(t)); pose(g, yaw=yaw + (spin * t if spin else amp * wave(t, 1, .1)))
            S.lights['key'].location = (-3 + 3 * wave(t), -5, 5)
            if callable(fx): fx(t)
        return p
    ASSETS[name] = (f, frames, dict(zoom=zoom, tilt=tilt))


R5 = mat('#ff4f7a', .25, coat=1); PURP = mat('#8a4dff', .25, coat=1); WHT = mat('#ffffff', .25, coat=1, emit=.3); INK = mat('#2a1540', .3, coat=.5)
def arrow(s=1): return [(-.22 * s, -.7 * s), (.22 * s, -.7 * s), (.22 * s, .02 * s), (.6 * s, .02 * s), (0, .8 * s), (-.6 * s, .02 * s), (-.22 * s, .02 * s)]
CLOVER = lambda g, c='#36d95f', s=1, z=.12, y=0, x=0: ([plate(heartpts(.36 * s), mat(c, .25, coat=1), g, (x + .37 * s * cos(a), y, z + .37 * s * sin(a)), .06, .05, (0, 90 - math.degrees(a), 0)) for a in [pi / 4 + k * pi / 2 for k in range(4)]], tube([(x, y, z), (x + .06 * s, y, z - .5 * s), (x + .22 * s, y, z - .85 * s)], .05 * s, mat('#1fa844', .3), g, smooth=True))
def coin(g, r=.8, x=0, y=0, z=0): q = cyl((x, y, z), r, r * .26, gold(), g, rot=(90, 0, 0), bevel=r * .06); torus((x, y - r * .12, z), r * .82, r * .06, mat('#ffe27a', .2, .4, emit=.3), g); torus((x, y + r * .12, z), r * .82, r * .06, mat('#ffe27a', .2, .4, emit=.3), g); return q
def coinface(g, r=.8, x=0, y=0, z=0):
    coin(g, r, x, y, z)
    for s in (-1, 1): plate([(-.1 * r, -.42 * r), (.1 * r, -.42 * r), (.1 * r, .1 * r), (-.1 * r, .1 * r)], mat('#c86400', .4), g, (x, y + s * r * .14, z), .02, .02, (0, 45, 0)); plate(arcpts(.55 * r, 20, 160, 12, (0, -.1 * r)) + arcpts(.62 * r, 135, 45, 12, (0, -.32 * r)), mat('#c86400', .4), g, (x + .02, y + s * r * .14, z), .02, .02, (0, 45, 0))


# ================================================================= ICONS
item('icon_coin', lambda g: coinface(g, .92), spin=180, bob=0)
item('icon_gem', lambda g: cutgem((0, 0, .06), .95, gem('#ff4fd8', .5), g), spin=45, bob=0, tilt=14)
item('icon_ascend', lambda g: (plate(starpts(5, .95, .5), mat('#ffe36a', .2, .2, coat=1, emit=.45), g, depth=.14, bevel=.1), plate(starpts(5, .5, .26), glow('#fffbe0', 1.3), g, (0, -.2, 0), .02, .03)))


def gearplay(g):
    q = grp('q', (0, 0, 0), g); gear(.95, mat('#38b4ff', .25, .2, coat=1), q, (0, 0, 0), 8, .14, 0); plate([(-.26, -.4), (.46, 0), (-.26, .4)], WHT, g, (0, -.2, 0), .05, .05); return lambda t: pose(q, rot=45 * t)

item('icon_auto', gearplay)


def calendar(g): box((0, 0, -.05), (.78, .16, .72), WHT, g, bevel=.1); box((0, -.02, .5), (.8, .18, .22), R5, g, bevel=.1); [cyl((x, -.05, .74), .07, .3, steel(), g) for x in (-.4, .4)]; plate(starpts(5, .36, .18), gold(), g, (0, -.2, -.18), .03, .03)
item('icon_calendar', calendar)
item('icon_check', lambda g: plate([(-.85, .05), (-.55, .35), (-.22, .02), (.55, .75), (.85, .42), (-.22, -.62)], mat('#3dea6b', .22, coat=1, emit=.2), g, depth=.14, bevel=.09))
item('icon_clover', lambda g: CLOVER(g, s=1.15, z=.2))
item('icon_coinboost', lambda g: (coinface(g, .78, -.12, .1, -.12), plate(arrow(.62), mat('#3dea6b', .22, coat=1, emit=.3), g, (.5, -.28, .3), .06, .05)))
item('icon_gemboost', lambda g: (cutgem((-.15, .1, -.1), .8, gem('#ff4fd8', .5), g), plate(arrow(.62), mat('#3dea6b', .22, coat=1, emit=.3), g, (.5, -.7, .3), .06, .05)))
item('icon_luckboost', lambda g: (CLOVER(g, s=1, z=.12, x=-.15), plate(arrow(.62), mat('#ffd23b', .22, coat=1, emit=.3), g, (.5, -.3, .3), .06, .05)))


def giftbox(g, c='#ff4f8a', r='#ffe53b', s=.62):
    lid = grp('lid', (0, 0, .22), g); box((0, 0, -.32), (s, s, s * .8), mat(c, .25, coat=1), g, bevel=.06); box((0, 0, -.32), (.13, s + .02, s * .81), mat(r, .3, coat=.6), g, bevel=.02); box((0, 0, -.32), (s + .02, .13, s * .81), mat(r, .3, coat=.6), g, bevel=.02)
    box((0, 0, .28), (s + .08, s + .08, .13), mat(lite(c, .15), .25, coat=1), lid, bevel=.05); box((0, 0, .28), (.14, s + .1, .14), mat(r, .3), lid, bevel=.02); box((0, 0, .28), (s + .1, .14, .14), mat(r, .3), lid, bevel=.02); [torus((k * .22, 0, .56), .18, .075, mat(r, .3, coat=.6), lid, rot=(90, 0, k * 20)) for k in (-1, 1)]; ball((0, -.02, .48), .11, mat(r, .3), lid)
    return lambda t: pose(lid, dz=.07 * max(0, wave(t, 2)), rot=5 * wave(t))
item('icon_daily', lambda g: giftbox(g), yaw=24, amp=14, tilt=18)
item('icon_gift', lambda g: giftbox(g, '#3dcf6b', '#ffffff'), yaw=24, amp=14, tilt=18)
item('gift_box', lambda g: giftbox(g, '#ff3f5c', '#ffe9b0'), yaw=24, amp=14, tilt=18)


def book(g): box((0, 0, 0), (.68, .2, .86), mat('#3f7aff', .3, coat=.8), g, bevel=.07); box((.05, 0, 0), (.66, .15, .8), mat('#fff6e0', .7), g, bevel=.02); box((-.6, 0, 0), (.1, .21, .87), mat('#2a50c8', .3), g, bevel=.05); cutgem((.05, -.24, .12), .36, gem('#48e6ff', .6), g, rot=(20, 0, 0)); box((.05, -.22, -.5), (.34, .02, .05), gold(), g, bevel=.02)
item('icon_dex', book, yaw=-14)


def shovel(g): cap((0, 0, .75), (0, 0, -.1), .08, wood(), g); torus((0, 0, .82), .19, .065, R5, g); plate([(-.36, .1), (.36, .1), (.38, -.35), (0, -.95), (-.38, -.35)], steel(), g, (0, 0, -.02), .05, .06)
item('icon_dig', shovel, tiltz=32, zoom=2.1)
FLAME = [(-.12, -.85), (-.58, -.5), (-.55, .0), (-.34, .3), (-.28, .05), (-.05, .92), (.3, .35), (.36, .12), (.58, -.1), (.5, -.58), (.12, -.85)]


def fever(g): a = plate(FLAME, glow('#ff4f8a', .9), g, (0, .05, 0), .1, .08, smooth=True); b = plate([(x * .58, y * .58 - .28) for x, y in FLAME], glow('#ffd23b', 1.5), g, (0, -.16, 0), .05, .05, smooth=True); return lambda t: (setattr(a, 'scale', (1 + .05 * wave(t), 1 + .07 * wave(t, 2), 1)), setattr(b, 'scale', (1 - .06 * wave(t), 1 + .12 * wave(t, 2, .3), 1)))
item('icon_fever', fever)


def medal(g): plate([(-.45, .95), (-.1, .95), (.12, .2), (-.2, .2)], mat('#3f7aff', .5), g, (0, .05, 0), .03, .02); plate([(.45, .95), (.1, .95), (-.12, .2), (.2, .2)], R5, g, (0, 0, 0), .03, .02); coin(g, .56, 0, -.05, -.3); plate(starpts(5, .34, .17), mat('#fff6c0', .2, emit=.8), g, (0, -.16, -.3), .03, .03)
item('icon_firstclear', medal)
item('icon_gear', lambda g: (lambda q: (gear(.95, steel(), q, (0, 0, 0), 8, .16, .36), (lambda t: pose(q, rot=45 * t)))[1])(grp('q', (0, 0, 0), g)))


def target(g): [cyl((0, -.05 * k, 0), r, .2, mat(c, .3, coat=.8), g, rot=(90, 0, 0), bevel=.05) for k, (r, c) in enumerate(((.9, '#ff4f6a'), (.66, '#ffffff'), (.42, '#ff4f6a'), (.18, '#ffe53b')))]; cap((.05, -.3, .05), (.72, -.5, .72), .05, wood(), g); plate([(0, 0), (.22, .02), (.28, .26), (.02, .22)], mat('#38c8ff', .4), g, (.62, -.5, .6), .03, .03)
item('icon_goals', target)
item('icon_help', lambda g: (cyl((0, 0, 0), .92, .24, mat('#38b4ff', .25, coat=1), g, rot=(90, 0, 0), bevel=.08), text3('?', WHT, g, (0, -.16, 0), 1.35, .05)))


def lock(g): box((0, 0, -.28), (.62, .3, .52), gold(), g, bevel=.12); tube([(-.36, 0, .15), (-.36, 0, .5), (-.18, 0, .8), (.18, 0, .8), (.36, 0, .5), (.36, 0, .15)], .1, steel(), g, smooth=True); ball((0, -.3, -.2), (.13, .05, .13), INK, g); box((0, -.31, -.4), (.05, .03, .14), INK, g, bevel=.02)
item('icon_lock', lock)
item('icon_pass', lambda g: (plate([(-.92, -.5), (.92, -.5), (.92, -.17), (.78, 0), (.92, .17), (.92, .5), (-.92, .5), (-.92, .17), (-.78, 0), (-.92, -.17)], gold(), g, depth=.08, bevel=.06), plate(starpts(5, .34, .17), R5, g, (0, -.15, 0), .03, .03), [box((s * .55, -.15, 0), (.03, .02, .32), mat('#d98200'), g, bevel=.01) for s in (-1, 1)]), tiltz=-14, zoom=2.1)
item('icon_pets', lambda g: (ball((0, 0, -.28), (.55, .24, .46), mat('#ff8ac0', .25, coat=1, sss=.2), g), [ball((x, 0, z), (.21, .18, .26), mat('#ff8ac0', .25, coat=1, sss=.2), g, rot=(0, x * 30, 0)) for x, z in ((-.68, .12), (-.27, .52), (.27, .52), (.68, .12))]))
item('icon_play', lambda g: (cyl((0, 0, 0), .92, .24, mat('#3dcf5c', .25, coat=1), g, rot=(90, 0, 0), bevel=.08), plate([(-.28, -.45), (.52, 0), (-.28, .45)], WHT, g, (0, -.17, 0), .05, .05)))
item('icon_plus', lambda g: plate([(-.25, -.8), (.25, -.8), (.25, -.25), (.8, -.25), (.8, .25), (.25, .25), (.25, .8), (-.25, .8), (-.25, .25), (-.8, .25), (-.8, -.25), (-.25, -.25)], mat('#3dea6b', .22, coat=1, emit=.2), g, depth=.14, bevel=.09))


def scroll(g): box((0, 0, 0), (.58, .05, .68), mat('#fff0cc', .7), g, bevel=.03); [(cyl((0, -.02, z), .15, 1.4, mat('#ffdf9a', .5), g, rot=(0, 90, 0)), [ball((s * .74, -.02, z), .13, R5, g) for s in (-1, 1)]) for z in (.7, -.7)]; [(box((.1, -.07, z), (.34, .02, .05), mat('#a07a50'), g, bevel=.02), plate([(-.1, 0), (-.03, -.08), (.12, .1), (.03, .02)] if False else starpts(4, .1, .06), mat('#3dcf5c', emit=.3), g, (-.4, -.08, z), .01, .02)) for z in (.32, 0, -.32)]
item('icon_quest', scroll)


def rebirth(g):
    q = grp('q', (0, 0, 0), g)
    for k in range(2):
        a0 = 180 * k; P = arcpts(.88, a0 + 25, a0 + 150, 16) + arcpts(.52, a0 + 150, a0 + 25, 16); plate(P, PURP if k else mat('#ff5cd6', .25, coat=1), q, depth=.1, bevel=.06); a = math.radians(a0 + 160); plate([(-.34, -.12), (.34, -.12), (0, .4)], PURP if k else mat('#ff5cd6', .25, coat=1), q, (.7 * cos(a), 0, .7 * sin(a)), .1, .06, (0, -(a0 + 160), 0))
    return lambda t: pose(q, rot=-180 * t)
item('icon_rebirth', rebirth)
BOLT = [(-.12, .95), (.42, .95), (.1, .22), (.5, .22), (-.32, -.95), (-.06, -.12), (-.48, -.12)]
item('icon_skills', lambda g: plate(BOLT, mat('#ffe03b', .22, coat=1, emit=.5), g, depth=.14, bevel=.08))
item('icon_skip', lambda g: [plate([(-.3, -.6), (.4, 0), (-.3, .6)], mat('#38b4ff', .22, coat=1, emit=.2), g, (x, 0, 0), .12, .08) for x in (-.38, .3)] + [box((.8, 0, 0), (.1, .16, .6), mat('#38b4ff', .22, coat=1, emit=.2), g)])


def minwheel(g):
    q = grp('q', (0, 0, 0), g); n = 8
    for k in range(n): a0 = 360 * k / n; plate([(0, 0)] + arcpts(.82, a0 + 1, a0 + 360 / n - 1, 6), mat(['#ff4f6a', '#ffb52e', '#3dcf6b', '#38b4ff', '#8a5cff', '#ff5cd6', '#ffe53b', '#3df0e0'][k], .3, coat=.8), q, depth=.08, bevel=.01)
    torus((0, 0, 0), .86, .09, gold(), g); ball((0, -.12, 0), (.17, .1, .17), WHT, g); plate([(-.15, .15), (.15, .15), (0, -.2)], R5, g, (0, -.2, .86), .06, .04); return lambda t: pose(q, rot=90 * t)
item('icon_spin', minwheel, amp=10)


def shop(g):
    box((0, .1, -.38), (.72, .4, .42), mat('#fff0d8', .5), g, bevel=.05); box((.28, -.31, -.45), (.24, .03, .34), mat('#8a5cff', .3), g, bevel=.03); box((-.32, -.31, -.3), (.26, .03, .2), glow('#9af0ff', .8), g, bevel=.03)
    for k in range(5): x = -.72 + .36 * k; c = R5 if k % 2 == 0 else WHT; box((x, -.1, .36), (.18, .52, .2), c, g, rot=(-18, 0, 0), bevel=.05); ball((x, -.58, .1), (.18, .1, .16), c, g)
    box((0, .1, .7), (.4, .1, .14), gold(), g)
item('icon_store', shop, yaw=16, amp=12, tilt=12)
item('icon_trails', lambda g: ([tube([(-.95, .05 * k, -.72 + .24 * k), (-.35, .05 * k, -.42 + .2 * k), (.25, .05 * k, .22 + .1 * k)], .1, glow(RB[(0, 2, 3, 4)[k]], .8), g, smooth=True, r2=.12) for k in range(4)], plate(starpts(5, .55, .28), mat('#ffe53b', .2, coat=1, emit=.5), g, (.38, -.2, .38), .1, .07)))


def trophy(g): cyl((0, 0, .3), .3, .8, gold(), g, r2=.56, bevel=.06); [torus((s * .56, 0, .38), .25, .065, gold(), g) for s in (-1, 1)]; cyl((0, 0, -.32), .1, .4, gold(), g); cyl((0, 0, -.55), .35, .12, gold(), g); box((0, 0, -.76), (.44, .36, .15), mat('#6a3aa8', .3), g); plate(starpts(5, .24, .12), WHT, g, (0, -.5, .36), .03, .03)
item('icon_trophy', trophy)


def crown(g, m=None): P = [(-.78, -.5), (.78, -.5), (.92, .42), (.45, .02), (0, .72), (-.45, .02), (-.92, .42)]; plate(P, m or gold(), g, depth=.16, bevel=.08); [ball((x, -.05, z), .12, c, g) for x, z, c in ((-.92, .5, R5), (0, .82, mat('#38c8ff', .1, coat=1)), (.92, .5, R5))]; [cutgem((x, -.26, -.28), .15, gem(c, .6), g, rot=(60, 0, 0)) for x, c in ((-.42, '#38c8ff'), (0, '#ff4fd8'), (.42, '#38c8ff'))]
item('icon_vip', crown)
item('icon_x2', lambda g: (cyl((0, 0, 0), .92, .22, mat('#ff8a1f', .22, coat=1), g, rot=(90, 0, 0), bevel=.08), torus((0, -.12, 0), .8, .05, mat('#ffe27a', emit=.4), g), text3('x2', WHT, g, (0, -.16, 0), .98, .05)))


def flake(g, m=None, s=1):
    m = m or mat('#c8f4ff', .15, coat=1, emit=.45)
    for k in range(6):
        a = k * pi / 3; d = Vector((cos(a), 0, sin(a))) * s; cap(d * 0, d * .85, .07 * s, m, g)
        for r in (.42, .66):
            for b in (-1, 1): e = Vector((cos(a + b * .9), 0, sin(a + b * .9))) * s; cap(d * r, d * r + e * .26, .05 * s, m, g)
    ball((0, -.05, 0), .17 * s, m, g)
item('icon_flake', flake); item('snowflake', flake, spin=60)


def invite(g): [(ball((x, y, .35), .3, mat(c, .4), g), ball((x, y, -.35), (.45, .3, .42), mat(c2, .3, coat=.6), g)) for x, y, c, c2 in ((.3, .3, '#ffd0a0', '#38b4ff'), (-.25, -.1, '#ffd9b0', '#ff4f8a'))]; plate([(x * .45, z * .45) for x, z in [(-.25, -.8), (.25, -.8), (.25, -.25), (.8, -.25), (.8, .25), (.25, .25), (.25, .8), (-.25, .8), (-.25, .25), (-.8, .25), (-.8, -.25), (-.25, -.25)]], mat('#3dea6b', .22, coat=1, emit=.3), g, (.58, -.5, -.48), .06, .05)
item('icon_invite', invite)


def rocket(g):
    ball((0, 0, .15), (.36, .36, .72), WHT, g); cone((0, 0, .72), .29, .5, R5, g); ball((0, -.3, .25), (.17, .1, .17), glow('#48c8ff', 1), g); torus((0, -.33, .25), .18, .04, gold(), g); [plate([(0, .2), (s * .42, -.35), (s * .36, -.55), (0, -.3)][::s], R5, g, (s * .25, 0, -.12), .05, .04) for s in (-1, 1)]; fl = cone((0, 0, -.72), .2, .5, glow('#ffb52e', 2), g, rot=(180, 0, 0)); return lambda t: setattr(fl, 'scale', (1, 1, 1 + .35 * wave(t, 3)))
item('icon_overdrive', rocket, tiltz=32)


# ================================================================= SKILLS
item('skill_drill', lambda g: (box((0, 0, .5), (.36, .3, .3), mat('#ff8a1f', .3, coat=.8), g, bevel=.1), [cyl((0, 0, .12 - .2 * k), .42 - .09 * k, .18, steel() if k % 2 else mat('#8a94b8', .3, .6), g, r2=.44 - .09 * k) for k in range(5)], cap((-.36, 0, .6), (-.66, 0, .6), .07, INK, g), cap((.36, 0, .6), (.66, 0, .6), .07, INK, g)), spin=180)
item('skill_goldrush', lambda g: [coin(g, .42, x, y, z) for x, y, z in ((-.42, .1, -.42), (.42, .1, -.42), (0, -.1, -.5), (-.22, 0, .06), (.24, 0, .06), (0, 0, .56))])


def magnet(g): P = arcpts(.86, 180, 360, 22) + [(.86, .55), (.4, .55)] + arcpts(.4, 360, 180, 16) + [(-.4, .55), (-.86, .55)]; plate([(x, z * 1 + .1) for x, z in P], mat('#ff3b5c', .22, coat=1), g, depth=.18, bevel=.06); [box((s * .63, 0, .72), (.24, .24, .14), steel(), g, bevel=.04) for s in (-1, 1)]; zs = [plate([(x * .24, z * .24) for x, z in BOLT], glow('#7af3ff', 2.5), g, (s * .62, -.1, 1.02), .01, .01) for s in (-1, 1)]; return lambda t: [setattr(o, 'scale', (1, .7 + .5 * abs(wave(t, 1, k * .25)), 1)) for k, o in enumerate(zs)]
item('skill_magnet', magnet, zoom=2.35)
item('skill_meteor', lambda g: (rock((-.2, -.05, -.25), .52, mat('#ff5a1f', .4, tex='lava'), g, 3, .12, 3, flat=False), [tube([(-.2 + .25 * k, .1, -.1 + .1 * k), (.35 + .2 * k, .1, .5 + .05 * k), (.85, .1, .92 - .3 * k)], .3 - .07 * k, glow(('#ffb52e', '#ff7a1f', '#ff4a1f')[k], 1.3), g, smooth=True, r2=.03) for k in range(3)]))

@asset('skill_multiball', 8, zoom=2.3)
def skill_multiball():
    o = grp('o'); G = []
    for i, (a, m) in enumerate(((-38, metal('#b9bfca', .24)), (38, metal('#b9bfca', .24)), (0, gold()))):
        g = grp('g', (0, -.25 * i, -.55), o); y = -.25 * i; xs = [k / 16 * 2 - 1 for k in range(17)]; th = lambda x: .17 * (1 - abs(x) ** 1.5) ** .8 + .004; mid = lambda x: .5 - .3 * abs(x) ** 1.9
        cap((0, y, -.75), (0, y, .55), .07, wood('#6a4630'), g); blade([(.68 * x, mid(x) + th(x)) for x in xs], [(.65 * x, mid(x) - th(x)) for x in xs], m, g, .13, (0, y, 0)); box((0, y, .5), (.1, .15, .15), metal('#4a4e58', .3), g, bevel=.025); G.append((g, a))
    return lambda i, t: [pose(g, rot=a + (3 if a > 0 else -3 if a < 0 else 0) * wave(t), dz=.03 * wave(t) * (a == 0)) for g, a in G]


item('skill_punch', lambda g: (box((.05, 0, .1), (.52, .4, .46), mat('#ff3b4f', .22, coat=1), g, bevel=.2), [ball((-.36 + .27 * k, -.3, .38), (.16, .2, .2), mat('#ff5a6a', .22, coat=1), g) for k in range(4)], ball((-.5, -.2, .02), (.18, .26, .28), mat('#ff5a6a', .22, coat=1), g), cyl((.05, 0, -.58), .38, .42, WHT, g), torus((.05, 0, -.5), .39, .05, gold(), g, rot=(0, 0, 0))), tiltz=12)


def warp(g):
    r = [torus((0, .1 - .12 * k, 0), .9 - .22 * k, .1 - .012 * k, glow(('#8a4dff', '#ff4fd8', '#48e6ff', '#ffffff')[k], 1.2), g) for k in range(4)]; return lambda t: [setattr(o, 'scale', ((1 + .09 * wave(t, 1, k * .2)),) * 3) for k, o in enumerate(r)]
item('skill_warp', warp)


# ================================================================= CRATES + EGGS
def crate(name, body, trim, emblem, lid=None, glowc='#ffe680', extra=None):
    def b(g):
        L = grp('L', (0, .5, .36), g); M = body; T = trim; box((0, 0, -.28), (.72, .6, .56), M, g, bevel=.05); ball((0, 0, .3), (.6, .48, .12), glow(glowc, 2), g)
        for x in (-.7, .7): [box((x, y, -.28), (.09, .09, .6), T, g, bevel=.03) for y in (-.56, .56)]
        for z in (-.8, .2): box((0, -.57, z), (.74, .08, .08), T, g, bevel=.03); [box((x, 0, z), (.08, .6, .08), T, g, bevel=.03) for x in (-.7, .7)]
        box((0, 0, .42), (.8, .68, .1), lid or M, L, bevel=.05); [box((x, 0, .42), (.1, .7, .13), T, L, bevel=.03) for x in (-.68, .68)]; emblem(g)
        if extra: extra(g)
        return lambda t: pose(L, pitch=-9 * max(0, wave(t, 2)), dz=.05 * max(0, wave(t, 2)))
    item('crate_' + name, b, zoom=2.35, yaw=-20, amp=5, tilt=18)


E_ = lambda f: (lambda g: f(g, (0, -.68, -.28)))
crate('miner', wood('#b8733a'), mat('#7a7690', .35, .6), E_(lambda g, p: plate(arcpts(.4, 20, 160, 12, (0, -.1)) + arcpts(.46, 135, 45, 12, (0, -.28)), steel(), g, p, .03, .03) and cap((p[0], p[1], p[2] - .36), (p[0], p[1], p[2] + .25), .05, wood('#e0a060'), g)))
crate('golden', gold(), mat('#ff3f6e', .3, coat=.8), E_(lambda g, p: plate(starpts(5, .36, .18), WHT, g, p, .03, .04)))
crate('gem', mat('#b04dff', .2, coat=1), metal('#ffd0f8'), E_(lambda g, p: cutgem(p, .36, gem('#ff4fd8', .8), g, rot=(20, 0, 0))), glowc='#ff8ae8')
crate('void', mat('#1a0a35', .15, coat=1), glow('#a43fff', 1), E_(lambda g, p: (ball(p, (.22, .1, .22), mat('#050008', .05, coat=1), g), torus(p, .3, .045, glow('#ff3de0', 3), g))), glowc='#c23bff')
crate('stardust', mat('#3a4ad8', .1, coat=1, tex='galaxy'), gold(), E_(lambda g, p: plate(starpts(5, .38, .19), glow('#ffe36a', 1.4), g, p, .03, .03)), glowc='#fff0a0')
crate('backrooms', mat('#e8d47a', .8), wood('#8a6a30'), E_(lambda g, p: (box(p, (.36, .05, .2), mat('#1fa85a', .4, emit=.7), g), text3('EXIT', WHT, g, (p[0], p[1] - .07, p[2]), .27, .01))), glowc='#fff0a0')
crate('brainrot', twotone('spots', '#ff8ad0', '#ffe53b'), mat('#38c8ff', .3, coat=.8), E_(lambda g, p: (ball(p, (.32, .12, .28), mat('#ff9ad0', .3, sss=.2), g), [torus((p[0] + x, p[1] - .1, p[2] + z), .11, .035, mat('#e85aa8', .3), g) for x, z in ((-.13, .07), (.13, .07), (0, -.1))])), glowc='#ff9ae0')
crate('blocklands', mat('#a8703a', .6), mat('#7a4c24', .6), E_(lambda g, p: box(p, .2, gem('#48e6ff', .7), g, bevel=.03)), lid=mat('#5fcf4a', .6), glowc='#a0ffb0')
crate('pixel', mat('#4f7aff', .3), mat('#ffd23b', .3, emit=.2), E_(lambda g, p: [box((p[0] + (q - 3) * .1, p[1], p[2] + (2.5 - r) * .1), .05, mat('#ff3b5c', .3, emit=.4), g, bevel=.005) for r, row in enumerate(('.x...x.', 'xxx.xxx', 'xxxxxxx', '.xxxxx.', '..xxx..', '...x...')) for q, ch in enumerate(row) if ch == 'x']), glowc='#8ae8ff')
crate('orbit', metal('#d8e0f5'), mat('#5a4ae0', .3, coat=.8), E_(lambda g, p: (ball(p, .22, mat('#ff8a3b', .3), g), torus(p, .36, .04, mat('#ffe27a', emit=.6), g, rot=(70, 20, 0)))), glowc='#7dff8a')
crate('obby', mat('#ff4a3b', .22, coat=1), mat('#ffd23b', .22, coat=1), E_(lambda g, p: plate([(-.2, -.32), (-.12, -.32), (-.12, .0), (.3, .16), (-.12, .34), (-.2, .34)], mat('#3dea6b', emit=.4), g, p, .03, .02)), lid=mat('#38b4ff', .22, coat=1), extra=lambda g: None, glowc='#ffffff')
crate('frost', mat('#8ad8ff', .12, coat=1, emit=.1), WHT, E_(lambda g, p: flake(grp('fl', (0, 0, 0), g) and g, None, .001) or [cap(Vector(p), Vector(p) + Vector((cos(a), 0, sin(a))) * .34, .045, mat('#fff', emit=.7), g) for a in [k * pi / 3 for k in range(6)]]), glowc='#d8f8ff', extra=lambda g: [ball((x, -.5, .3), (.2, .16, .1), mat('#fff', .9), g) for x in (-.5, -.1, .45)])
crate('cosmic', mat('#ff5ccf', .1, coat=1, tex='galaxy'), glow('#48e6ff', .8), E_(lambda g, p: (ball(p, .2, glow('#fff', 1.2), g), torus(p, .34, .04, gold(), g, rot=(75, 25, 0)))), glowc='#ff9af0')


def mythic(g):  # MYTHIC CHEST: a dragon-guarded treasure chest
    f = ASSETS['chest'][0]; import board
    p = board.chest.__wrapped__ if False else None; lid = grp('lid', (0, .42, -.02), g); W_ = mat('#d81f4a', .18, coat=1); T = gold(); box((0, 0, -.4), (.8, .5, .38), W_, g); box((0, 0, -.74), (.86, .56, .08), T, g); box((0, 0, -.06), (.86, .56, .07), T, g); ball((0, 0, -.02), (.7, .42, .2), glow('#ffe680', 2.5), g)
    q = cyl((0, 0, .06), .5, 1.6, W_, lid, rot=(0, 90, 0)); q.scale = (.8, 1, 1)
    for x in (-.78, .78): k = cyl((x, 0, .06), .55, .16, T, lid, rot=(0, 90, 0)); k.scale = (.8, 1, 1); box((x, -.02, -.4), (.09, .55, .4), T, g)
    for s in (-1, 1): tube([(s * .5, 0, .42), (s * .72, 0, .66), (s * .62, 0, .95)], .1, T, lid, smooth=True, r2=.02); eye(lid, s * .27, .22, -.5, .16, white='#ffe95c', mean=16, iris='#ff3b2e', lidc=mat('#8a1030'))
    [cone((x, -.5, -.02), .05, .14, WHT, lid, rot=(180, 0, 0)) for x in (-.5, -.3, .3, .5)]; cutgem((0, -.6, -.36), .2, gem('#48e6ff', .8), g, rot=(20, 0, 0)); return lambda t: pose(lid, pitch=-14 - 9 * wave(t))
item('crate_vault', mythic, zoom=2.45, yaw=16, amp=5, tilt=14)


def egg(name, m, deco=None, zoom=2.2):
    def f():
        o = grp('o', (0, 0, -.85)); me = ball((0, 0, 0), 1, m, o, seg=48)
        for v in me.data.vertices: k = v.co.z; w = .7 * (1 - .16 * k - .05 * k * k); v.co = (v.co.x * w, v.co.y * w, k * .88 - .02)
        fx = deco(o) if deco else None
        def p(i, t): pose(o, rot=8 * wave(t) * (1 if i < 7 else .4), yaw=16 * wave(t, 1, .25), sx=1 + .02 * wave(t, 2), sz=1 - .03 * wave(t, 2)); S.lights['key'].location = (-3 + 2 * wave(t), -5, 5); fx and callable(fx) and fx(t)
        return p
    ASSETS['egg_' + name] = (f, 8, dict(zoom=zoom, tilt=4))


def eggpts(n, seed=1, r=.69):
    R = random.Random(seed)
    for k in range(n): a = R.uniform(-1.3, 1.3); z = R.uniform(-.6, .65); w = r * math.sqrt(max(0, 1 - (z / .9) ** 2)) * (1 - .12 * z); yield Vector((w * sin(a), -w * cos(a), z)), Vector((sin(a), -cos(a), z * .6))
egg('basic', stone('#cfc4b0'), lambda g: [rock(p, .12, stone('#a89a88'), g, i, .1, 1) for i, (p, d) in enumerate(eggpts(9, 3))] + [ball((.12, -.3, .84), (.2, .1, .06), mat('#6fd06a', .8), g)])
egg('spotted', mat('#fff6e6', .25, coat=.9), lambda g: [ball(p, (.17, .17, .17), mat(['#3dcf6b', '#ffb52e', '#ff5c8a'][i % 3], .25, coat=.9), g) for i, (p, d) in enumerate(eggpts(13, 5, .6))])
egg('gem', mat('#b04dff', .15, coat=1), lambda g: [crystal(p * .93, d, .3, .11, gem(['#ff4fd8', '#48e6ff'][i % 2], .7), g) for i, (p, d) in enumerate(eggpts(11, 9))])
egg('magma', mat('#ff5a1f', .4, coat=.3, tex='lava'), lambda g: [cone((x, 0, .8 - abs(x) * .3), .1, .36, glow('#ffb52e', 1.8), g, rot=(0, x * 70, 0)) for x in (-.24, 0, .24)])
egg('cosmic', mat('#7a5cff', .08, coat=1, tex='galaxy'), lambda g: torus((0, 0, -.05), .92, .05, gold(), g, rot=(72, 16, 0)))
egg('star', mat('#ffe36a', .2, .2, coat=1, emit=.25), lambda g: [plate(starpts(5, .17, .085), glow('#fff', 1.2), g, tuple(p * 1.03), .02, .02, (0, 0, math.degrees(math.atan2(d.x, -d.y)))) for p, d in eggpts(8, 14)])
egg('snow', mat('#bfeaff', .15, coat=1, emit=.08), lambda g: ([ball((.5 * cos(a), .5 * sin(a), .5 + .06 * sin(a * 3)), (.24, .24, .16), mat('#fff', .9), g) for a in [k * pi / 5 for k in range(10)]], ball((0, 0, .68), (.46, .46, .28), mat('#fff', .9), g), [[cap(p * 1.02, p * 1.02 + Vector((cos(a), 0, sin(a))) * .15, .025, mat('#fff', emit=.7), g) for a in [k * pi / 3 for k in range(6)]] for p in (Vector((-.28, -.64, -.1)), Vector((.3, -.62, -.38)), Vector((.2, -.66, .18)))]))


# ================================================================= NUGGET SKINS (1 frame, the game spins them)
def nug(name, b, **k): item('nug_' + name, b, frames=1, amp=0, bob=0, **{**dict(zoom=2.0), **k})
nug('goldbar', lambda g: box((0, 0, 0), (.85, .4, .36), gold(), g, bevel=.14), yaw=25, tilt=25)
nug('pizza', lambda g: (plate([(-.75, .5), (.75, .5), (0, -.85)], mat('#ffd05c', .35), g, depth=.06, bevel=.05), cap((-.72, 0, .58), (.72, 0, .58), .17, mat('#d98a3b', .5), g), [cyl((x, -.12, z), .16, .06, mat('#e83b2e', .35), g, rot=(90, 0, 0)) for x, z in ((-.3, .25), (.3, .2), (0, -.2))]))
nug('candy', lambda g: (ball((0, 0, 0), .5, twotone('stripes', '#ff4f8a', '#ffffff', rot=(0, .8, 0), scale=2.4), g), [plate([(s * .4, 0), (s * .92, .4), (s * .92, -.4)][::s], mat('#ff8ab8', .3), g, depth=.04, bevel=.04) for s in (-1, 1)]))
nug('cash', lambda g: (box((0, 0, 0), (.85, .3, .46), mat('#4fc46a', .6), g, bevel=.04), box((0, 0, 0), (.2, .32, .48), mat('#fff0c0', .6), g, bevel=.02), [ball((x, -.31, 0), (.14, .03, .2), mat('#c8ffd0'), g) for x in (-.5, .5)]), yaw=20, tilt=25)
nug('gummy', lambda g: (lambda j: (ball((0, 0, -.35), (.42, .36, .44), j, g), ball((0, 0, .3), .37, j, g), [ball((s * .28, 0, .62), .15, j, g) for s in (-1, 1)], [ball((s * .42, -.15, -.2), .17, j, g) for s in (-1, 1)], [ball((s * .24, -.12, -.72), .19, j, g) for s in (-1, 1)], [ball((s * .13, -.34, .36), .05, INK, g) for s in (-1, 1)]))(mat('#ff3b5c', .06, coat=1, trans=.3, emit=.35)))
nug('diamond', lambda g: cutgem((0, 0, .06), .92, gem('#7af0ff', .6), g), tilt=14)
nug('tinyduck', lambda g: (ball((.1, 0, -.35), (.62, .45, .42), mat('#ffdf3b', .3, coat=.8), g), ball((-.22, 0, .3), .4, mat('#ffdf3b', .3, coat=.8), g), ball((-.64, -.05, .22), (.2, .18, .08), mat('#ff8a1f'), g), ball((-.36, -.34, .4), .07, INK, g), cone((.68, 0, -.1), .16, .3, mat('#ffcf1a'), g, rot=(0, 50, 0))))
nug('galaxy', lambda g: ball((0, 0, 0), .85, mat('#ff5ccf', .06, coat=1, tex='galaxy'), g))
nug('almond', lambda g: (cyl((0, 0, -.12), .4, 1.2, mat('#48c8ff', .05, trans=.4, coat=1, emit=.35), g, bevel=.12), cyl((0, 0, .62), .2, .24, mat('#fff'), g), cyl((0, 0, -.1), .41, .4, mat('#8a4dff', .3), g), text3('?', WHT, g, (0, -.43, -.1), .5, .01)))
nug('bananino', lambda g: (tube([(-.6, 0, .55), (-.1, 0, -.2), (.7, 0, -.35)], .25, mat('#ffe03b', .3), g, smooth=True, radii=[.1, .32, .1]), [ball((x, -.32, z), .1, mat('#fff'), g) for x, z in ((-.2, .1), (.08, -.02))], [ball((x, -.4, z), .05, INK, g) for x, z in ((-.2, .1), (.08, -.02))]))
nug('heart', lambda g: plate(heartpts(.95), mat('#ff3b6a', .15, coat=1, emit=.15), g, depth=.14, bevel=.12))
nug('skull', lambda g: (ball((0, 0, .15), (.68, .6, .6), mat('#fff6e8', .4), g), box((0, -.1, -.45), (.36, .36, .25), mat('#fff6e8', .4), g, bevel=.08), [ball((s * .26, -.5, .08), (.18, .14, .2), INK, g) for s in (-1, 1)], plate([(-.08, -.08), (.08, -.08), (0, .08)], INK, g, (0, -.6, -.2), .01, .01), [box((x, -.47, -.5), (.02, .02, .14), INK, g, bevel=.005) for x in (-.14, 0, .14)]))
nug('fire', lambda g: (plate(FLAME, glow('#ff5a1f', 1), g, (0, .05, 0), .12, .08, smooth=True), plate([(x * .58, y * .58 - .28) for x, y in FLAME], glow('#ffe03b', 1.6), g, (0, -.18, 0), .05, .05, smooth=True)))
nug('bolt', lambda g: (ball((0, 0, 0), .82, mat('#3f6aff', .06, coat=1, emit=.3), g), plate([(x * .62, z * .62) for x, z in BOLT], glow('#fff27a', 2), g, (0, -.8, 0), .02, .02)))
nug('rainbow', lambda g: plate(starpts(5, .95, .5), mat('#ff5c8a', .15, coat=1, tex='rainbowx'), g, depth=.14, bevel=.1))
nug('void', lambda g: (ball((0, 0, 0), .5, mat('#040008', .05, coat=1), g), torus((0, 0, 0), .78, .1, glow('#ff5ce0', 2), g, rot=(65, 20, 0)), torus((0, 0, 0), .6, .05, glow('#ffd0ff', 3), g, rot=(65, 20, 0))))
nug('grass', lambda g: (box((0, 0, -.12), .55, mat('#9a6236', .7), g, bevel=.04), box((0, 0, .42), (.58, .58, .14), mat('#5fd04a', .6), g, bevel=.04), [box((x, -.56, .22), (.09, .04, .1), mat('#5fd04a', .6), g, bevel=.01) for x in (-.4, -.05, .32)]), yaw=40, tilt=28)
nug('pixelcoin', lambda g: [box(((q - 3.5) * .24, 0, (3.5 - r) * .24), (.12, .16, .12), gold() if ch == 'x' else mat('#ff9a00', .3, emit=.3), g, bevel=.01) for r, row in enumerate(('..xxxx..', '.xxxxxx.', 'xxxoooxx', 'xxoxxxxx', 'xxoxxxxx', 'xxxoooxx', '.xxxxxx.', '..xxxx..')) for q, ch in enumerate(row) if ch != '.'])
nug('planet', lambda g: (ball((0, 0, 0), .6, twotone('stripes', '#ff9a3b', '#ffd08a', rot=(0, 1.57, 0), scale=2.2), g), torus((0, 0, 0), .88, .07, mat('#8ae8ff', emit=.5), g, rot=(68, 18, 0))))


def brickn(g): box((0, 0, -.12), (.8, .44, .36), mat('#ff4a3b', .2, coat=1), g, bevel=.05); [cyl((x, y, .32), .15, .16, mat('#ff4a3b', .2, coat=1), g) for x in (-.5, 0, .5) for y in (-.2, .2)]
nug('brick', brickn, yaw=28, tilt=25)
nug('trophy', trophy); nug('snowball', lambda g: (ball((0, 0, 0), .84, mat('#f4fbff', .8, sss=.2), g), [ball((x, -.7, z), .12, mat('#fff', .9), g) for x, z in ((-.3, .3), (.35, -.1), (0, -.45))]))


# ================================================================= RELICS (weapons; upright here, tilted by tiltz)
def rel(name, b, zoom=2.4, tz=42, amp=22, **k): item('relic_' + name, b, zoom=zoom, tiltz=tz, amp=amp, tilt=0, **k)
def hilt(g, grip='#3a2a5a', guard=None, z=-.45, pommel=None, w=.3): cap((0, 0, z - .42), (0, 0, z), .085, mat(grip, .5), g); box((0, 0, z + .03), (w, .12, .07), guard or gold(), g); ball((0, 0, z - .47), .12, pommel or guard or gold(), g)
def blade(g, m, z=-.4, L=1.35, w=.14, curve=0, tip=.25, depth=.03):
    n = 8; l = [(-w + curve * (k / n) ** 2, z + (L - tip) * k / n) for k in range(n + 1)]; r = [(w + curve * (k / n) ** 2, z + (L - tip) * k / n) for k in range(n + 1)]; return plate(l + [(curve * 1.35 + (w if curve else 0), z + L)] + r[::-1], m, g, depth=depth, bevel=.035)
def kara(g, m, grip='#2a2440', ring=None):
    plate([(-.1, .0), (-.18, .4), (-.02, .8), (.42, 1.02), (.18, .7), (.14, .35), (.2, .0)], m, g, (0, 0, -.1), .035, .035, smooth=True); tube([(0, 0, -.1), (-.06, 0, -.4), (.06, 0, -.68)], .12, mat(grip, .4, coat=.5), g, smooth=True); torus((.12, 0, -.88), .15, .055, ring or steel(), g); [ball((-.03 + .02 * k, -.11, -.25 - .17 * k), .035, gold(), g) for k in range(3)]
def gun(g, body, trim, barrel=None, core=None, L=.75):
    box((0, 0, .1), (L * .72, .17, .2), body, g, bevel=.08); q = cyl((L * .95, 0, .14), .13, L * .7, barrel or trim, g, rot=(0, 90, 0)); torus((L * 1.25, 0, .14), .13, .045, trim, g, rot=(0, 90, 0)); box((-.32, 0, -.28), (.14, .13, .28), trim, g, rot=(0, 18, 0), bevel=.06); torus((-.02, 0, -.16), .12, .035, trim, g)
    if core: ball((-.05, -.12, .14), (.17, .12, .14), core, g)
def axe(g, m, handle=None, dbl=False, edge=None):
    cap((0, 0, -.92), (0, 0, .8), .08, handle or wood(), g)
    for s in ((-1, 1) if dbl else (1,)): plate([(s * .05, .7), (s * .5, .92), (s * .78, .5), (s * .74, .1), (s * .4, -.05), (s * .05, .2)][::s], m, g, (0, 0, 0), .06, .05, smooth=False)
    box((0, 0, .45), (.13, .13, .28), edge or gold(), g)
def hammer(g, m, handle=None, trim=None, s=1): cap((0, 0, -.92), (0, 0, .5), .085, handle or wood(), g); box((0, 0, .55), (.56 * s, .32 * s, .32 * s), m, g, bevel=.08); [box((x * .52 * s, 0, .55), (.08, .35 * s, .35 * s), trim or gold(), g, bevel=.04) for x in (-1, 1)]


rel('banana', lambda g: (tube([(-.1, 0, -.9), (.18, 0, -.2), (.1, 0, .45), (-.2, 0, .9)], .25, mat('#ffe03b', .3, coat=.6), g, smooth=True, radii=[.12, .28, .25, .07]), ball((-.22, 0, .94), .08, mat('#7a4a22'), g)))
rel('fish', lambda g: (ball((0, 0, .15), (.3, .2, .66), mat('#48b4ff', .2, coat=1), g), ball((0, -.05, .1), (.2, .18, .5), mat('#d8f4ff', .3), g), plate([(0, 0), (-.34, -.36), (0, -.24), (.34, -.36)], mat('#ff8a3b', .3), g, (0, 0, -.42), .03, .04), plate([(0, -.2), (.3, .05), (0, .3)], mat('#ff8a3b', .3), g, (.24, 0, .15), .02, .03), [ball((s * .14, -.16, .5), .1, mat('#fff'), g) for s in (-1, 1)], [ball((s * .14, -.25, .5), .055, INK, g) for s in (-1, 1)]))
rel('baguette', lambda g: (ball((0, 0, 0), (.27, .25, .98), mat('#e0a050', .5), g), [cap((-.13, -.21, z), (.13, -.24, z + .13), .05, mat('#ffe4b0', .7), g) for z in (-.6, -.3, 0, .3, .6)]))
rel('candy', lambda g: tube([(0, 0, -.95), (0, 0, .0), (0, 0, .55), (.25, 0, .88), (.52, 0, .72), (.52, 0, .5)], .14, twotone('stripes', '#ff3b5c', '#ffffff', rot=(0, .8, 0), scale=3.6), g, smooth=True))
rel('bone', lambda g: (cap((0, 0, -.6), (0, 0, .6), .15, mat('#fff6e0', .5), g), [ball((s * .18, 0, z), .22, mat('#fff6e0', .5), g) for s in (-1, 1) for z in (-.74, .74)]))
rel('cactus', lambda g: (cap((0, 0, -.8), (0, 0, .68), .25, mat('#3dbf5c', .4), g), tube([(0, 0, -.1), (.45, 0, -.05), (.48, 0, .35)], .14, mat('#3dbf5c', .4), g, smooth=True), tube([(0, 0, .1), (-.42, 0, .15), (-.45, 0, .5)], .13, mat('#3dbf5c', .4), g, smooth=True), [cone((x, -.24, z), .025, .12, mat('#fff'), g, rot=(90, 0, 0)) for x, z in ((-.1, .5), (.1, .3), (-.1, .05), (.1, -.25), (-.1, -.5))], ball((.05, -.02, .94), .15, mat('#ff5cb8', .3), g)))
rel('bolt', lambda g: (plate([(x * 1.05, z * .75 + .25) for x, z in BOLT], glow('#ffe03b', .8), g, depth=.1, bevel=.05), cap((0, 0, -.95), (0, 0, -.35), .08, INK, g), torus((0, 0, -.38), .14, .05, steel(), g, rot=(0, 0, 0))))
rel('crystal', lambda g: (crystal((0, 0, -.35), (0, 0, 1), 1.35, .24, gem('#c06bff', .6), g), [crystal((s * .1, 0, -.35), (s * .7, 0, 1), .6, .14, gem('#48e6ff', .6), g) for s in (-1, 1)], hilt(g, '#3a2a7a')))
rel('pizza', lambda g: (cap((0, 0, -.95), (0, 0, .3), .08, wood(), g), plate([(-.75, .75), (.75, .75), (0, -.35)], mat('#ffd05c', .35), g, (0, 0, .1), .06, .05), cap((-.72, 0, .9), (.72, 0, .9), .15, mat('#d98a3b', .5), g), [cyl((x, -.12, z), .14, .06, mat('#e83b2e', .35), g, rot=(90, 0, 0)) for x, z in ((-.28, .62), (.28, .58), (0, .22))]))
rel('fang', lambda g: (tube([(0, 0, -.4), (.08, 0, .2), (-.12, 0, .95)], .28, mat('#fff3d8', .25, coat=.8), g, smooth=True, r2=.02), hilt(g, '#8a1f2e', mat('#d8323f', .3, coat=.8), w=.34)))
rel('frost', lambda g: (axe(g, gem('#8ae8ff', .5), mat('#3a5a9a', .4), edge=steel()), [crystal((.55, 0, z), (1, 0, k), .35, .1, gem('#d8fbff', .7), g) for z, k in ((.7, .5), (.45, 0), (.2, -.5))]))
rel('drill', lambda g: (box((0, 0, -.35), (.26, .22, .3), mat('#ff8a1f', .3, coat=.8), g), cap((0, 0, -.9), (0, 0, -.6), .1, INK, g), [cyl((0, 0, .08 + .2 * k), .34 - .07 * k, .19, steel() if k % 2 else mat('#8a94b8', .3, .6), g, r2=.29 - .07 * k) for k in range(5)], ball((0, -.24, -.35), .09, glow('#3dffb0', 2), g)))
rel('galaxy', lambda g: (ball((0, 0, .38), (.52, .46, .46), mat('#ff5ccf', .1, coat=1, tex='galaxy'), g), [torus((x, -.36, z), .16, .06, mat('#c88aff', .2, emit=.3), g) for x, z in ((-.2, .5), (.2, .5), (0, .22))], cap((0, 0, -.95), (0, 0, -.1), .08, steel(), g), torus((0, 0, -.1), .2, .06, gold(), g, rot=(0, 0, 0))))
rel('phoenix', lambda g: (plate([(0, -.6), (-.3, -.1), (-.34, .4), (0, 1.0), (.34, .4), (.3, -.1)], glow('#ff7a1f', .8), g, depth=.04, bevel=.05, smooth=True), plate([(0, -.45), (-.16, 0), (-.17, .35), (0, .72), (.17, .35), (.16, 0)], glow('#ffd84a', 1.3), g, (0, -.08, 0), .02, .03, smooth=True), cap((0, -.1, -.95), (0, -.1, .75), .035, WHT, g)))
rel('duck', lambda g: (cap((0, 0, -.95), (0, 0, 0), .08, gold(), g), ball((0, 0, .1), (.46, .4, .32), mat('#ffdf3b', .25, coat=1), g), ball((0, -.05, .55), .34, mat('#ffdf3b', .25, coat=1), g), ball((0, -.4, .48), (.15, .15, .06), mat('#ff8a1f', .3), g), [ball((s * .13, -.34, .64), .06, INK, g) for s in (-1, 1)], plate([(-.24, 0), (-.28, .22), (-.1, .12), (0, .28), (.1, .12), (.28, .22), (.24, 0)], gold(), g, (0, 0, .84), .08, .03)))
rel('plunger', lambda g: (cap((0, 0, -.95), (0, 0, .4), .08, gold(), g), ball((0, 0, .5), (.42, .42, .3), gold(), g), cyl((0, 0, .68), .42, .24, gold(), g, r2=.56), torus((0, 0, .8), .55, .06, mat('#ffe27a', emit=.4), g, rot=(0, 0, 0))))
rel('toaster', lambda g: (cap((0, 0, -.95), (0, 0, -.1), .09, gold(), g), box((0, 0, .25), (.55, .32, .36), mat('#f0f4ff', .15, .4, coat=1, emit=.15), g, bevel=.14), [box((x, 0, .72), (.18, .09, .24), mat('#d98a3b', .6), g, bevel=.07) for x in (-.24, .24)], torus((0, 0, 1.0), .4, .035, glow('#ffe36a', 2), g, rot=(12, 0, 0)), [ball((s * .18, -.33, .3), .06, INK, g) for s in (-1, 1)], smile(g, .17, -.34, .09)))
rel('spoon', lambda g: (cap((0, 0, -.95), (0, 0, .2), .075, mat('#7a5cff', .1, coat=1, tex='galaxy'), g), ball((0, 0, .52), (.36, .16, .46), mat('#7a5cff', .08, coat=1, tex='galaxy'), g), ball((0, -.12, .54), (.24, .08, .32), glow('#c8b8ff', 1), g)))
rel('exitsign', lambda g: (cap((0, 0, -.95), (0, 0, .9), .07, steel(), g), box((.32, -.02, .5), (.52, .1, .32), mat('#1fb85c', .3, emit=.6), g, bevel=.05), text3('EXIT', WHT, g, (.32, -.14, .5), .4, .01)))
rel('lamp', lambda g: (cap((0, 0, -.95), (0, 0, .0), .08, mat('#b8a04a', .4), g), box((0, 0, .45), (.26, .14, .52), steel(), g, bevel=.05), [cap((x, -.16, .05), (x, -.16, .85), .06, glow('#fff6c0', 2.5), g) for x in (-.12, .12)]))
rel('sneaker', lambda g: (cap((-.2, 0, -.95), (-.2, 0, .0), .08, wood(), g), ball((-.2, 0, .3), (.34, .28, .4), mat('#38b4ff', .3, coat=.6), g), ball((.28, 0, .1), (.5, .28, .24), mat('#38b4ff', .3, coat=.6), g), box((.1, 0, -.12), (.66, .3, .1), WHT, g, bevel=.08), [cap((.0 + .13 * k, -.22, .34 - .07 * k), (.12 + .13 * k, -.24, .42 - .09 * k), .03, WHT, g) for k in range(3)], plate(starpts(5, .13, .06), mat('#ffe03b', emit=.4), g, (-.22, -.28, .22), .01, .02)))
rel('croc', lambda g: (cap((0, 0, -.95), (0, 0, .1), .09, wood(), g), box((0, .02, .35), (.3, .26, .26), clay('#4fb84a'), g, bevel=.12), box((.0, -.02, .78), (.2, .2, .4), clay('#4fb84a'), g, bevel=.1), [cone((s * .19, -.12, z), .035, .1, mat('#fff'), g, rot=(0, s * 90, 0)) for s in (-1, 1) for z in (.6, .78, .96)], [ball((s * .18, -.2, .42), .1, mat('#fff27a'), g) for s in (-1, 1)], [ball((s * .18, -.29, .42), .05, INK, g) for s in (-1, 1)], [cone((0, .24, z), .08, .16, clay('#2f8a3a'), g, rot=(-90, 0, 0)) for z in (.2, .4, .6)]))
rel('foamsword', lambda g: (blade(g, mat('#ff8a3b', .8), w=.17, depth=.08), hilt(g, '#2a6ad8', mat('#38b4ff', .7), w=.36)))
rel('waterblaster', lambda g: (gun(g, mat('#3dcf5c', .25, coat=1), mat('#ff8a1f', .25, coat=1)), ball((-.12, 0, .44), (.34, .2, .22), mat('#48c8ff', .05, trans=.4, coat=1, emit=.35), g)), tz=20, zoom=2.5)
rel('cutlass', lambda g: (blade(g, steel(), w=.15, curve=.28), hilt(g, '#6a2a1a'), torus((.12, 0, -.62), .22, .045, gold(), g)))
rel('dartgun', lambda g: (gun(g, mat('#3f7aff', .25, coat=1), mat('#ffd23b', .25, coat=1), core=mat('#ff8a1f', .3)), cap((.9, 0, .14), (1.08, 0, .14), .07, mat('#ff4f6a', .5), g), [cap((-.3 + .16 * k, -.05, .36), (-.3 + .16 * k, -.05, .5), .055, mat('#ff8a1f', .5), g) for k in range(4)]), tz=20, zoom=2.45)
rel('katana', lambda g: (blade(g, steel(), w=.08, curve=.16, L=1.42, tip=.16), hilt(g, '#d8323f', INK, w=.17)))
rel('laserpistol', lambda g: gun(g, WHT, mat('#ff3b5c', .25, coat=1), glow('#ff3b8a', 1.5), glow('#ff3b8a', 2.5)), tz=20, zoom=2.5)
rel('karambit', lambda g: kara(g, twotone('ygrad', '#ff4fd8', '#48c8ff')))
rel('saber', lambda g: (cap((0, 0, -.35), (0, 0, .92), .1, glow('#48e6ff', 2.2), g), cap((0, 0, -.35), (0, 0, .9), .13, mat('#48b4ff', alpha=.35, emit=.8), g), cyl((0, 0, -.65), .11, .6, steel(), g), [torus((0, 0, z), .12, .03, INK, g, rot=(0, 0, 0)) for z in (-.9, -.75, -.6)], box((0, -.12, -.45), (.05, .04, .08), glow('#ff3b5c', 2), g, bevel=.01)))
rel('handcannon', lambda g: (cyl((.35, 0, .12), .28, 1.0, gold(), g, rot=(0, 90, 0), r2=.34), torus((.84, 0, .12), .32, .08, mat('#ff3f6e', .3), g, rot=(0, 90, 0)), ball((-.2, 0, .12), .32, gold(), g), box((-.3, 0, -.32), (.14, .14, .28), wood('#7a3f26'), g, rot=(0, 18, 0), bevel=.06)), tz=20, zoom=2.5)
rel('scythe', lambda g: (cap((0, 0, -.95), (0, 0, .85), .07, mat('#3a4a8a', .4), g), plate([(-.05, .95), (.4, .98), (.85, .6), (.95, .1), (.68, .42), (.35, .62), (-.05, .66)], gem('#8ae8ff', .55), g, depth=.04, bevel=.04), ball((0, 0, .8), .14, gem('#d8fbff', .8), g)))
rel('dragonkatana', lambda g: (blade(g, glow('#ff5a1f', .9), w=.12, curve=.2, L=1.42), [cone((.16 + .2 * (k / 5) ** 2, 0, -.2 + .2 * k), .05, .16, mat('#ffd23b', emit=.4), g, rot=(0, 90, 0)) for k in range(5)], hilt(g, '#3a0a14', gold(), w=.24), [ball((s * .12, -.12, -.42), .06, glow('#3dff8a', 2), g) for s in (-1, 1)]))
rel('crystalknife', lambda g: kara(g, gem('#7af0ff', .65), '#3a6ac8', gem('#c8fbff', .5)))
rel('rainbowknife', lambda g: kara(g, mat('#ff5c8a', .12, .2, coat=1, tex='rainbowy'), '#ffffff', gold()))
rel('banhammer', lambda g: (hammer(g, mat('#e8203a', .22, coat=1), INK), text3('BAN', WHT, g, (0, -.34, .55), .4, .01)))
rel('blackhole', lambda g: (gun(g, mat('#1a0a35', .15, coat=1), glow('#a43fff', 1), mat('#2a1050')), ball((.98, 0, .14), .26, mat('#040008', .05, coat=1), g), torus((.98, 0, .14), .38, .05, glow('#ff5ce0', 3), g, rot=(70, 25, 0))), tz=20, zoom=2.6)
VX = lambda g, art, C1, s=.13: [box(((q - (len(row) - 1) / 2) * s, 0, ((len(art) - 1) / 2 - r) * s), (s * .5, .1, s * .5), C1[ch], g, bevel=.012) for r, row in enumerate(art) for q, ch in enumerate(row) if ch != '.']
rel('cubesword', lambda g: VX(g, ('..x..', '.xwx.', '.xwx.', '.xwx.', '.xwx.', '.xwx.', '.xwx.', '.xwx.', 'k.x.k', 'kkkkk', '..b..', '..b..', '..b..', '..k..'), {'x': mat('#38c8e8', .3), 'w': mat('#a8f8ff', .3, emit=.3), 'k': mat('#2a5a6a', .4), 'b': mat('#8a5630', .5)}, .135))
rel('tntlauncher', lambda g: (cyl((.15, 0, .12), .27, 1.3, mat('#6a8a4a', .4), g, rot=(0, 90, 0)), [torus((x, 0, .12), .28, .05, INK, g, rot=(0, 90, 0)) for x in (-.45, .75)], box((-.2, 0, -.3), (.13, .13, .28), wood(), g, bevel=.05), [cyl((.88, y, .12 + z), .1, .4, mat('#ff3b3b', .3), g, rot=(0, 90, 0)) for y, z in ((-.1, -.08), (.1, -.08), (0, .1))]), tz=20, zoom=2.45)
rel('pixelblaster', lambda g: VX(g, ('..rrrrrrrr..', '.rwwrrrrrryy', 'rrwwrkkkrryy', 'rrrrrrrrrr..', '..kk.k......', '..kkk.......', '.kkk........', '.kkk........'), {'r': mat('#ff4a5c', .3), 'w': mat('#fff', emit=.4), 'k': mat('#3a3560', .4), 'y': mat('#ffd23b', emit=.5)}, .165), tz=20)
rel('pixelsword', lambda g: VX(g, ('..x..', '.xwx.', '.xwx.', '.xwx.', '.xwx.', '.xwx.', '.xwx.', '.xwx.', 'g.x.g', 'ggrgg', '..b..', '..b..', '..b..', '..g..'), {'x': mat('#8a94c8', .3), 'w': mat('#f0f4ff', .3, emit=.3), 'g': gold(), 'r': mat('#ff3b5c', emit=.4), 'b': mat('#3f4ad8', .5)}, .135))
rel('raygun', lambda g: (gun(g, mat('#3dcf8a', .22, coat=1), mat('#ff4f8a', .22, coat=1), steel()), [torus((.45 + .16 * k, 0, .14), .22 - .035 * k, .04, glow('#7dff8a', 1.8), g, rot=(0, 90, 0)) for k in range(4)], plate([(-.1, 0), (0, .3), (.1, 0)], mat('#ff4f8a', .22), g, (-.25, 0, .3), .03, .03)), tz=20, zoom=2.5)
rel('astroaxe', lambda g: (axe(g, mat('#8ab4ff', .15, .3, coat=1, emit=.25), steel(), dbl=True, edge=WHT), ball((0, -.14, .45), .13, glow('#48e6ff', 2.5), g), torus((0, 0, .45), .56, .03, glow('#48e6ff', 2), g, rot=(74, 16, 0))))
rel('flag', lambda g: (cap((0, 0, -.95), (0, 0, .92), .06, steel(), g), ball((0, 0, .96), .1, gold(), g), plate([(.05, .85), (.5, .92), (.88, .75), (.86, .25), (.48, .38), (.05, .3)], mat('#3dea6b', .4, emit=.25), g, depth=.03, bevel=.03, smooth=False), plate(starpts(5, .16, .08), WHT, g, (.44, -.08, .6), .01, .02)))
rel('gravhammer', lambda g: (hammer(g, mat('#4a2f9a', .2, coat=1), steel(), glow('#c23bff', 1.5)), ball((0, -.3, .55), .15, glow('#ff8aff', 2), g), torus((0, 0, .55), .5, .035, glow('#c23bff', 2.5), g, rot=(74, 14, 0))))


def seasonpick(g): cap((0, 0, -.95), (0, 0, .5), .09, PURP, g); plate(arcpts(1.0, 158, 22, 16, (0, -.25)) + arcpts(1.15, 42, 138, 16, (0, -.68)), gold(), g, depth=.08, bevel=.05); plate(starpts(5, .3, .15), R5, g, (0, -.16, .6), .06, .05)
rel('pass_pick', seasonpick)
rel('pass_blade', lambda g: (blade(g, glow('#ff4f8a', 1), w=.13), plate([(-.42, 0), (-.5, .24), (-.18, .12), (0, .3), (.18, .12), (.5, .24), (.42, 0)], gold(), g, (0, -.02, -.5), .07, .04), cap((0, 0, -.92), (0, 0, -.5), .085, PURP, g), cutgem((0, -.16, -.42), .11, gem('#48e6ff', .8), g, rot=(60, 0, 0))))
rel('pass_karambit', lambda g: kara(g, gold(), '#8a1f4a', mat('#ff3f6e', .3)))
rel('snowlauncher', lambda g: (gun(g, mat('#7ac8f0', .22, coat=1), WHT), ball((-.1, 0, .5), .28, mat('#fff', .8), g), ball((1.0, 0, .14), .17, mat('#fff', .8), g)), tz=20, zoom=2.5)
rel('iciclepick', lambda g: (cap((0, 0, -.95), (0, 0, .5), .09, mat('#3a5a9a', .4), g), [crystal((0, 0, .5), (s, 0, -.25), .95, .19, gem('#8ae8ff', .55), g) for s in (-1, 1)], crystal((0, 0, .5), (0, 0, 1), .45, .16, gem('#d8fbff', .7), g)))
rel('gingerhammer', lambda g: (hammer(g, mat('#c47a3a', .6), twotone('stripes', '#ff3b5c', '#ffffff', rot=(0, .8, 0), scale=3.6), WHT), [ball((x, -.33, .55), .08, mat(c, .2), g) for x, c in ((-.25, '#3dcf5c'), (0, '#ff3b5c'), (.25, '#3dcf5c'))]))
rel('peppermint', lambda g: (blade(g, twotone('stripes', '#ff3b5c', '#ffffff', rot=(0, .8, 0), scale=3), w=.15), hilt(g, '#ffffff', mat('#3dcf6b', .25, coat=1), w=.34)))
rel('auroraaxe', lambda g: (axe(g, mat('#3dffb0', .15, coat=1, emit=.3, tex='rainbowy'), mat('#2a3a7a', .3), dbl=True, edge=WHT), plate(starpts(4, .2, .06), glow('#fff', 2), g, (0, -.16, .45), .02, .02)))
rel('northstar', lambda g: (cap((0, 0, -.95), (0, 0, .3), .075, mat('#3f5ad8', .3, coat=.8), g), torus((0, 0, .5), .4, .05, gold(), g), plate(starpts(4, .62, .17), glow('#fff6c0', 1.6), g, (0, -.05, .5), .06, .04), plate(starpts(4, .34, .1, 45), glow('#8ae8ff', 1.6), g, (0, 0, .5), .05, .03)))
