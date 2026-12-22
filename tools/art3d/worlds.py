"""21 zone dioramas, 16 x 8 units, rendered as 3 parallax layers: far (opaque), mid, near.
python worlds.py <zone[,zone]|all> [worker/of] [scale]"""
import sys, os, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from toy import *
from board import gear
import items
LAY = {}; CURL = ['mid']; DEPTH = dict(far=9, mid=3, near=-3)


def L(n): CURL[0] = n
def tagall(known):
    for o in bpy.data.objects:
        if o.name not in known: known.add(o.name); LAY[o.name] = CURL[0]


class Z:
    """one zone: sky (top, bottom), haze, light colours and a build function"""
    all = {}
def zone(key, sky, haze, key_c='#fff0dc', key_p=1.0, amb=('#3a1c6e', '#ffffff'), amb_s=.6, rims=('#35e6ff', '#ff3fd0'), lights=()):
    def d(f): Z.all[key] = dict(sky=sky, haze=haze, kc=key_c, kp=key_p, amb=amb, amb_s=amb_s, rims=rims, f=f, lights=list(lights)); return f
    return d


R = random.Random(1)
def at(x, z, dy=0): return (x, DEPTH[CURL[0]] + dy, z)
def hz(c, t=None):  # haze a colour by the current layer
    t = {'far': .55, 'mid': .12, 'near': 0}[CURL[0]] if t is None else t
    return mix(c, CUR_H[0], t) if not (CURL[0] == 'near') else mix(c, '#0c0620', .35)
CUR_H = ['#000000']


def boulder(x, z, r, c, seed=None, flat=1, m=None, dy=0, rough=.12): return rock(at(x, z, dy), (r * flat, r * .7, r), m or stone(hz(c)), None, seed if seed is not None else R.randrange(999), rough, 2, bevel=.04)
def ridge(z, c, r=(.6, 1.1), step=.8, x0=-8.6, x1=8.6, amp=.4, m=None, valley=0, flat=1.2):
    x = x0
    while x < x1:
        q = R.uniform(*r); boulder(x, z - q * .35 + amp * sin(x * .9) + valley * (abs(x) / 8) ** 2, q, c, flat=flat, m=m, dy=R.uniform(-.4, .4)); x += step * q * 1.25
def roof(z, c, r=(.6, 1.1), step=.8, m=None, valley=0): 
    x = -8.6
    while x < 8.6:
        q = R.uniform(*r); boulder(x, z + q * .35 - valley * (abs(x) / 8) ** 2, q, c, flat=1.2, m=m); x += step * q * 1.25
def walls(c, inset=0, r=(.8, 1.4), m=None):
    for s in (-1, 1):
        z = -4.4
        while z < 4.6: q = R.uniform(*r); boulder(s * (8.3 - inset + R.uniform(-.3, .3)), z, q, c, m=m); z += q * 1.05
def spikes(z, c, n=26, up=False, Lr=(.4, 1.5), m=None, r=.2, gap=0):
    for k in range(n):
        x = -8 + 16 * k / (n - 1) + R.uniform(-.2, .2)
        if abs(x) < gap: continue
        L_ = R.uniform(*Lr); q = r * R.uniform(.7, 1.4); cone(at(x, z + (L_ / 2 if up else -L_ / 2)), q, L_, m or stone(hz(c)), None, rot=(0 if up else 180, 0, 0), tip=.02, seg=7)
def cluster(x, z, s, cols, n=5, up=1, e=.6):
    for k in range(n):
        a = (k - (n - 1) / 2) * .38 + R.uniform(-.1, .1); crystal(at(x + a * s * .5, z, R.uniform(-.2, .2)), (sin(a), -.15, cos(a) * up), s * R.uniform(.7, 1.25), s * .19, gem(cols[k % len(cols)], e), None)
def puff(x, z, s, c, m=None, dy=0):
    m = m or mat(c, .8, coat=0, sss=.1)
    for a, b, r in ((-.9, -.1, .5), (-.4, .15, .65), (.25, .25, .7), (.85, -.05, .5), (0, -.15, .7), (1.25, -.2, .3), (-1.3, -.2, .3)): ball(at(x + a * s, z + b * s, dy), (r * s, r * s * .7, r * s * .85), m, seg=24)
def shroom(x, z, s, cap_, stem='#fff0dc', spots=True, e=.15, lean=0):
    tube([at(x, z), at(x + lean * .5 * s, z + .6 * s), at(x + lean * s, z + 1.2 * s)], .2 * s, mat(hz(stem), .6), None, smooth=True, radii=[.26 * s, .17 * s, .15 * s]); X, Zz = x + lean * s, z + 1.25 * s
    ball(at(X, Zz), (.85 * s, .7 * s, .5 * s), mat(hz(cap_), .3, coat=.8, emit=e), None); ball(at(X, Zz - .16 * s, .06 * s), (.74 * s, .6 * s, .16 * s), mat(hz(lite(cap_, .6)), .6, emit=.35), None)
    if spots: [ball(at(X + .85 * s * a, Zz + .5 * s * b, -.7 * s * math.sqrt(max(.02, 1 - a * a - b * b))), (.12 * s, .05, .1 * s), mat('#fff', .4, emit=.5), None, seg=16) for a, b in ((-.5, .35), (.05, .65), (.5, .3), (-.1, .2))]
def pine(x, z, s, c, snow=None):
    cyl(at(x, z + .2 * s), .1 * s, .5 * s, mat(hz('#7a4a2a')), None)
    for k in range(3): cone(at(x, z + (.65 + .5 * k) * s), (.62 - .15 * k) * s, .75 * s, mat(hz(c), .6), None); snow and cone(at(x, z + (.8 + .5 * k) * s, -.01), (.42 - .1 * k) * s, .5 * s, mat(snow, .8), None)
def vox(x, z, s, c, dy=0, bevel=.03): return box(at(x, z, dy), s, mat(hz(c), .6, coat=.1), None, bevel=bevel)
def eyes2(x, z, r, dy=-1, **k): return [eye(None, x + s * r * 1.4, z, at(0, 0, dy)[1], r, **k) for s in (-1, 1)]
def disc(x, z, r, c, e=1.2, dy=1): cyl(at(x, z, dy), r, .05, glow(c, e), None, rot=(90, 0, 0), seg=64)
def lamp(x, z, s=1, c='#ffc85a'): cyl(at(x, z), .16 * s, .34 * s, glow(c, 3), None); cyl(at(x, z + .22 * s), .22 * s, .08 * s, mat('#3a3050', .4, .5), None); cyl(at(x, z - .2 * s), .2 * s, .07 * s, mat('#3a3050', .4, .5), None); torus(at(x, z + .34 * s), .12 * s, .03 * s, mat('#3a3050', .4, .5), None); [cap(at(x + k * .17 * s, z - .18 * s), at(x + k * .17 * s, z + .2 * s), .02 * s, mat('#3a3050', .4, .5)) for k in (-1, 1)]
def bigface(x, z, r, dy, **k): eyes2(x, z, r, dy, **k)


@zone('zone_1', ('#6a4ab8', '#2a1458'), '#5a3aa0', lights=[(-3.3, 1.35, '#ffc85a'), (3.3, 1.35, '#ffc85a'), (-6.2, .3, '#ffc85a'), (6.2, .3, '#ffc85a')])
def _():
    c = '#7a5cb0'; L('far'); disc(0, .1, 1.5, '#ffd89a', .9); disc(0, .1, 2.2, '#b98ae0', .35, 1.6); ridge(-2.6, c, (.7, 1.3), valley=1.6); roof(3.4, c, valley=1.8); [cluster(x, -2.2, .8, ['#48e6ff', '#b06bff'], 4) for x in (-3.4, 3.2)]
    for s in (1.9,): [box(at(k * s, -.3), (.13, .1, 1.9), wood('#7a5a78'), None, bevel=.03) for k in (-1, 1)]; box(at(0, 1.6), (2.2, .1, .15), wood('#7a5a78'), None, bevel=.03)
    L('mid'); W = wood('#a8683a'); ridge(-3.5, c, (.5, .9)); roof(4.1, c, (.5, .9)); walls('#6a4ea0', 0)
    for x in (-3.9, 3.9): box(at(x, -.4), (.2, .18, 3.3), W, None, bevel=.05); [box(at(x + k * .62, 2.35), (.11, .12, .75), W, None, rot=(0, -k * 45, 0), bevel=.03) for k in (-1, 1)]
    box(at(0, 3.0, -.1), (8.4, .2, .22), W, None, bevel=.05); [lamp(x, z, 1.3) for x, z in ((-3.3, 1.35), (3.3, 1.35), (-6.2, .3), (6.2, .3))]; [cap(at(x, 1.7), at(x, 2.9), .02, mat('#2a2040')) for x in (-3.3, 3.3)]
    [box(at(x, -3.3 - .02 * k, -.6 - .3 * k), (1.1 + .2 * k, .1, .06), W, None, bevel=.02) for k in range(4) for x in (0,)]; cluster(-5.4, -2.9, 1.1, ['#48e6ff', '#7af3ff', '#b06bff']); cluster(5.6, -2.9, 1.2, ['#ff6fe0', '#b06bff']); cluster(2.9, -3.2, .6, ['#48e6ff']); [box(at(-6.3 + .0 * k, -2.6 + .45 * k, -.3), (.42, .05, .05), W, None) for k in range(7)]; [box(at(-6.3 + s * .42, -1.2, -.3), (.05, .05, 1.8), W, None) for s in (-1, 1)]
    L('near'); ridge(-4.2, '#4a2f80', (.5, .8), valley=.9); roof(4.6, '#4a2f80', (.5, .8), valley=.8)


@zone('zone_2', ('#3f6ab0', '#142048'), '#3a5a9a', '#cfe0ff', .9, lights=[(-5, -1.7, '#48c8ff'), (5.2, -1.5, '#48c8ff'), (2.6, -2.4, '#8a9aff')])
def _():
    c = '#4a68a8'; L('far'); [puff(x, 2.6 + .4 * sin(x), 1.3, '#6a88c8') for x in (-6, -3, 0, 3, 6)]; ridge(-2.4, c, (.9, 1.5), valley=1.2); spikes(1.9, c, 14, Lr=(.4, 1.1)); [cyl(at(R.uniform(-8, 8), R.uniform(-2.2, 2.4)), .012, .7, glow('#a8d8ff', .8), None, rot=(0, 8, 0)) for _ in range(60)]
    L('mid'); [puff(x, 3.7, 1.0, '#5a78b8') for x in (-7, -4.6, -2.3, 0, 2.3, 4.6, 7)]; ridge(-3.6, c, (.5, .9)); walls('#3f5a98'); [shroom(x, z, s, '#38a8ff', '#d8ecff', e=.7) for x, z, s in ((-5, -3.1, 1.1), (-4.1, -3.2, .6), (5.2, -3.1, 1.3), (4.1, -3.2, .7), (2.6, -3.3, .5), (-2.7, -3.4, .45))]
    [ball(at(x, -3.55, -.9), (w, .5, .1), mat('#6ac8ff', .03, coat=1, emit=.3), None) for x, w in ((-.8, 1.3), (1.6, .7))]; [cyl(at(x, R.uniform(-2.5, 2.8), -.5), .018, .5, glow('#bfe4ff', 1.2), None, rot=(0, 8, 0)) for x in [R.uniform(-7.5, 7.5) for _ in range(46)]]
    L('near'); ridge(-4.3, '#20386e', (.5, .8), valley=.8); [puff(x, 4.35, .8, '#2f4680') for x in (-7.5, -5.4, 5.4, 7.5)]


@zone('world_blocklands', ('#4fb4ff', '#c8f0ff'), '#a8e0ff', '#fff4dc', 1.5, ('#7ac850', '#ffffff'), .9)
def _():
    s = .5
    def tree(x, z, k=1): [vox(x, z + .4 * k * j, .2 * k, '#8a5630') for j in range(4)]; [vox(x + a * .42 * k, z + 1.9 * k + b * .42 * k, .22 * k, '#3dbf4a' if (a + b) % 2 else '#5fd84f', c_ * .2) for a in range(-2, 3) for b in range(-1, 3) for c_ in (0,) if abs(a) + max(0, b) < 4]
    L('far'); disc(4.6, 2.6, .75, '#fff3b0', 1.5); [[vox(x + .45 * k, z + .2 * (k % 3 == 1), (.24, .3, .16), '#ffffff') for k in range(5)] for x, z in ((-6.5, 2.7), (-1.6, 3.1), (1.6, 2.2), (6, 1.5))]; [vox(-8 + s * k, -4 + .5 * (2.6 + 1.3 * sin(k * .45) + .5 * sin(k * 1.3)) // .5 * .5 , (s / 2, .4, 2.0), '#7ad86a') for k in range(33)]
    L('mid')
    for k in range(33):
        x = -8 + s * k; h = round((1.1 + 1.3 * (abs(x) / 8) ** 2 * 3 + .4 * sin(k * .9)) / s) 
        for j in range(h + 1): vox(x, -4 + s * j, s / 2, ('#5fd04a' if j == h else '#a8703a' if j > h - 2 else '#8a86a0') if R.random() > .06 or j == h else R.choice(['#48e6ff', '#ffd23b', '#ff4f6a']))
    tree(-5, -1.2, 1.1); tree(5.6, -1.0, 1.2); tree(3.2, -2.2, .7); tree(-2.9, -2.4, .7); [vox(x, z, .11, c) for x, z, c in ((-1.4, -2.7, '#ff4f6a'), (.9, -2.6, '#ffe03b'), (2.1, -2.4, '#ff8ad0'))]
    L('near'); [vox(-8 + .7 * k, -4.4 + .35 * (abs(k - 11.5) > 6) + .35 * (abs(k - 11.5) > 9), .36, '#4fbf3f') for k in range(24)]


@zone('zone_3', ('#5ac8ff', '#1a4a98'), '#7ac8f0', '#e8f8ff', 1.1, ('#2a5aa8', '#ffffff'), .8, lights=[(-5.3, -2.2, '#8af0ff'), (5.3, -2.1, '#8af0ff')])
def _():
    ice = gem('#8ae0ff', .3); sn = mat('#f4fbff', .8, sss=.1); L('far'); [cone(at(x, -1.5), 1.9, h, mat(hz('#5a9ad8'), .6), None, seg=6) for x, h in ((-6, 4.4), (-3, 3.4), (.5, 4), (3.6, 3.2), (6.6, 4.8))]; [cone(at(x, -1.5 + h * .36, -.05), .56, h * .3, sn, None, seg=6) for x, h in ((-6, 4.4), (-3, 3.4), (.5, 4), (3.6, 3.2), (6.6, 4.8))]; disc(-3.5, 2.8, .5, '#ffffff', 1.2)
    for k in range(4): tube([at(-9, 1.6 + .5 * k), at(-3, 2.6 + .4 * k), at(2, 1.8 + .5 * k), at(9, 3 + .4 * k)], .13, glow(['#3dffb0', '#48e6ff', '#8a7aff', '#ff8ae8'][k], .6), None, smooth=True)
    L('mid'); [ball(at(x, -3.9, R.uniform(-.3, .3)), (1.5, .9, .8 + .5 * (abs(x) / 8) ** 2), sn, None) for x in range(-9, 10, 1)]; spikes(4.2, '#fff', 30, Lr=(.5, 1.7), m=ice, r=.2, gap=0); [cluster(x, -3.2, s, ['#7ae8ff', '#b8f4ff', '#5ab8ff']) for x, s in ((-5.3, 1.5), (5.3, 1.6), (-3.3, .6), (3.2, .7))]; [pine(x, -3.2, s, '#2f8a7a', '#ffffff') for x, s in ((-6.9, 1.5), (-4.2, .9), (6.9, 1.6), (4.1, 1.0))]
    ball(at(.0, -3.3, .4), (1.0, .9, .85), mat('#d8f0ff', .5), None); ball(at(0, -3.5, -.45), (.42, .3, .55), mat('#2a5a9a', .8), None); [box(at(x, -2.9 + z, -.42 + abs(x) * .25), (.17, .02, .015), mat('#8ac0e8'), None) for x, z in ((-.2, .3), (.25, .3))]
    L('near'); [ball(at(x, -4.6), (1.3, .7, .75 + .7 * (abs(x) / 8) ** 2), mat('#b8d8f4', .8), None) for x in range(-9, 10)]


@zone('zone_4', ('#8a3ad8', '#2a0a68'), '#7a3ac8', '#ffe8ff', 1, lights=[(-5, -2, '#ff7ae8'), (5, -1.8, '#48e6ff'), (-2.8, -2.7, '#48e6ff'), (2.9, -2.6, '#ff7ae8'), (0, 3, '#c88aff')])
def _():
    c = '#5a2a9a'; P = ['#ff7ae8', '#48e6ff', '#b06bff', '#ffd86a']; L('far'); disc(0, .2, 1.9, '#ff9af0', .5); ridge(-2.6, c, (.7, 1.2), valley=1.6); roof(3.2, c, (.7, 1.2), valley=1.6); [cluster(x, z, 1.1, [P[k % 3]], 5, u, .5) for k, (x, z, u) in enumerate(((-3.6, -2.2, 1), (-1.2, -2.5, 1), (1.4, -2.5, 1), (3.8, -2.2, 1), (-2.6, 2.9, -1), (0, 3.1, -1), (2.6, 2.9, -1)))]
    L('mid'); ridge(-3.7, c, (.5, .9)); roof(4.2, c, (.5, .9)); walls(c); [cluster(x, z, s, [P[k % 4], P[(k + 1) % 4]], 6, u) for k, (x, z, s, u) in enumerate(((-5.2, -3.1, 1.9, 1), (5.2, -3.1, 2.0, 1), (-2.8, -3.4, .8, 1), (2.9, -3.4, .9, 1), (-6.9, -.5, 1.2, 1), (6.9, -.3, 1.2, 1), (-4.4, 3.7, 1.4, -1), (4.6, 3.7, 1.4, -1), (0, 3.9, 1.0, -1)))]; [ball(at(x, -3.6, -.8), (1, .4, .07), mat('#c88aff', .02, coat=1, emit=.3), None) for x in (-.6, 1.1)]
    L('near'); ridge(-4.3, '#33105e', (.5, .8), valley=.8); [cluster(x, -4.1, 1.0, ['#8a4dff'], 5) for x in (-7.4, 7.4)]


@zone('world_backrooms', ('#e8d47a', '#b89a3a'), '#e8d88a', '#fff6c8', 1.0, ('#7a6420', '#fff8d0'), .75, ('#fff0a0', '#ffe06a'), lights=[(-4.4, 3.35, '#fff6c0'), (0, 3.35, '#fff6c0'), (4.4, 3.35, '#fff6c0')])
def _():
    wp = twotone('stripes', '#dcc664', '#d2ba54', rot=(0, 0, 0), scale=6); cp = mat('#a08a3e', .95, coat=0); ce = mat('#efe6b8', .8)
    L('far'); box(at(0, 0, .5), (9, .1, 4.4), twotone('stripes', '#d4be66', '#ccb458', rot=(0, 0, 0), scale=8), None); [box(at(x, -.4, .2), (.9, .2, 2.3), mat(c, .9), None, bevel=.01) for x, c in ((-4.5, '#7a6830'), (0, '#5a4c22'), (4.5, '#7a6830'))]; box(at(0, -.2, -.05), (.5, .1, 2.0), mat('#8a7838', .9), None); box(at(0, 2.6, -.2), (.5, .1, .16), mat('#1fa85a', emit=1), None); text3('EXIT', mat('#fff', emit=1), None, at(0, 2.6, -.34), .3, .01); [box(at(x, 3.4, -.2), (.8, .2, .06), glow('#fff8d0', 2.5), None) for x in (-6, -3, 0, 3, 6)]
    L('mid'); box(at(0, -4.0), (9, 2.6, .5), cp, None, bevel=.01); box(at(0, 3.95), (9, 2.6, .35), ce, None, bevel=.01); [box(at(x, 3.58, -1), (.9, 1, .05), glow('#fff8d0', 3), None) for x in (-4.4, 0, 4.4)]; [box(at(-8 + 1.45 * k, 3.6, -2.4), (.02, .05, .03), mat('#b8a868'), None) for k in range(12)]
    for x in (-6.3, -3.9, 3.9, 6.3): box(at(x, -.1, .3 * (abs(x) > 5)), (.55 if abs(x) < 5 else .9, .6, 3.6), wp, None, bevel=.02); box(at(x, -3.25, .3 * (abs(x) > 5) - .05), ((.55 if abs(x) < 5 else .9) + .05, .64, .16), mat('#8a7430', .7), None, bevel=.02)
    box(at(2.5, -2.9, -.6), (.42, .35, .45), wood('#8a6428'), None); box(at(2.5, -2.2, -.6), (.3, .2, .24), mat('#4a4430', .5), None); box(at(2.5, -2.2, -.82), (.23, .02, .17), glow('#c8f8ff', 1), None); box(at(-2.6, -3.1, -.7), (.35, .3, .06), mat('#6a4a8a'), None); [cap(at(-2.6 + a, -3.5, -.7 + b), at(-2.6 + a, -3.1, -.7 + b), .03, steel()) for a in (-.3, .3) for b in (-.2, .2)]; box(at(-2.6, -2.7, -.45), (.35, .05, .35), mat('#6a4a8a'), None)
    L('near'); [box(at(s * 7.9, 0), (.75, .5, 4.4), mat('#8a7a3a', .9), None, bevel=.02) for s in (-1, 1)]; box(at(0, -4.35), (9, .5, .2), mat('#6a5a28', .9), None)


@zone('zone_5', ('#ff6a2a', '#4a0a1a'), '#c83a1a', '#ffd0a0', 1.1, ('#ff4a12', '#ffb080'), .55, ('#ffb52e', '#ff3b2e'), lights=[(-2.9, -.5, '#ff8a1f'), (3.1, .2, '#ff8a1f'), (0, -3.4, '#ff6a1f'), (-6.4, -2.8, '#ff6a1f'), (6.3, -2.8, '#ff6a1f')])
def _():
    c = '#6a2a3a'; lv = glow('#ff8a1f', 1.6); lvm = mat('#ff5a1f', .4, tex='lava'); L('far'); cone(at(0, -.6), 3.6, 4.2, mat(hz('#5a1a28'), .8), None, tip=.7, seg=9); ball(at(0, 1.5, -.3), (.72, .5, .14), glow('#ffd86a', 2), None); [tube([at(x0, 1.45, -.75), at(x1, .2, -1.8), at(x2, -1.5, -3.2)], .12, lv, None, smooth=True) for x0, x1, x2 in ((-.3, -.7, -.5), (.35, .8, 1.5))]; [puff(x, z, s, '#8a2a2a') for x, z, s in ((-.6, 2.6, .7), (.7, 3.2, .9), (-4, 3, .9), (4.6, 2.8, .8))]; ridge(-2.7, c, (.7, 1.2), valley=1.4)
    L('mid'); box(at(0, -3.95, -.5), (9, 1.4, .3), lvm, None); ridge(-3.75, c, (.5, .9), x1=-1.5); ridge(-3.75, c, (.5, .9), x0=1.6); walls('#5a2230'); roof(4.3, c, (.5, .9)); spikes(3.9, c, 22, Lr=(.3, 1.3))
    for x, z in ((-2.9, .2), (3.1, .9)): boulder(x, z + .4, .6, c, 3); [tube([at(x + d, z + .2, -.5), at(x + d * 1.2, z - 1.6, -.5), at(x + d, -3.7, -.5)], .13, glow(k, 1.6), None, smooth=True) for d, k in ((-.14, '#ff6a1f'), (.0, '#ffc23b'), (.14, '#ff8a1f'))]
    [boulder(x, z, r, c, m=lvm) for x, z, r in ((-5.4, -2.7, .7), (5.6, -2.7, .8), (0, -3.6, .35))]; [ball(at(x, -3.55, -1.5), .16, glow('#ffd86a', 2), None) for x in (-.8, .5, 1.1)]
    L('near'); ridge(-4.35, '#35101c', (.5, .8), valley=.9); roof(4.7, '#35101c', (.5, .8), valley=.6)


@zone('zone_6', ('#1fc88a', '#0a4a4a'), '#2aa880', '#e8fff0', .95, lights=[(-5, -.6, '#ff6fae'), (5, 0, '#8a7aff'), (-2.8, -2.3, '#3dffb0'), (3, -2.2, '#ffb52e')])
def _():
    L('far'); disc(1.5, 2.2, .7, '#d8ffc0', 1); [shroom(x, -3.2, s, c, '#c8f0d8', e=.3) for x, s, c in ((-6, 2.9, '#3fa8c8'), (-3, 2.2, '#5a8ad8'), (0, 2.7, '#3fc8a0'), (3.2, 2.3, '#5a8ad8'), (6.2, 3.0, '#3fa8c8'))]; ridge(-2.9, '#2a9a78', (.6, 1.1))
    L('mid'); [ball(at(x, -4.0, R.uniform(-.3, .3)), (1.2, .8, .6 + .5 * (abs(x) / 8) ** 2), mat('#3dbf6a', .8), None) for x in range(-9, 10)]; [shroom(x, z, s, c, e=.35, lean=l) for x, z, s, c, l in ((-5, -3.3, 2.1, '#ff5c9a', .1), (5, -3.3, 2.4, '#8a6aff', -.1), (-6.9, -3.2, 1.2, '#ffb52e', -.1), (6.9, -3.2, 1.2, '#ff5c5c', .1), (-2.8, -3.5, .8, '#38e8b8', 0), (3, -3.5, .9, '#ffb52e', 0), (-3.6, -3.5, .5, '#ff8ad0', 0), (1.9, -3.6, .45, '#ff5c9a', 0), (-1.7, -3.6, .4, '#8a6aff', 0))]; [tube([at(x, 4.4), at(x + .2 * sin(x), 3.2), at(x + .1, 4 - l)], .04, mat('#3dcf6a'), None, smooth=True) and ball(at(x + .1, 4 - l), .12, glow('#b8ff7a', 2), None) for x, l in ((-7, 2), (-4, 1.5), (-1.5, .9), (1.8, 1.0), (4.2, 1.6), (7, 2.1))]
    L('near'); [shroom(x, -4.6, s, c, '#8ab0a0', e=0) for x, s, c in ((-7.3, 1.1, '#8a2a5a'), (7.4, 1.2, '#4a3a9a'))]; [ball(at(x, -4.7), (1.1, .6, .6 + .4 * (abs(x) / 8)), mat('#17604a', .8), None) for x in range(-9, 10)]


@zone('world_pixel', ('#4a7aff', '#a8d0ff'), '#8ab4ff', '#fff4dc', 1.4, ('#5a8a4a', '#ffffff'), .85)
def _():
    def castle(x, z, s, c, r_):
        for q, h in ((-2, 5), (-1, 3), (0, 6), (1, 3), (2, 5)):
            for j in range(h): vox(x + q * s, z + j * s, s / 2, c if (q + j) % 2 else lite(c, .12))
            for j in range(3): vox(x + q * s, z + (h + .75 * j * .9) * s, (s * (.5 - .15 * j), s * .5, s * .35), r_)
        vox(x, z + .3 * s, (s * .4, s * .3, s * .7), '#4a2f6a', -s * .4); [vox(x + q * s, z + 3 * s, (s * .15, .05, s * .25), '#ffe06a', -s * .5) for q in (-2, 0, 2)]
    L('far'); [[vox(x + .4 * k, z + (.4 if k in (1, 2) else 0), .2, '#ffffff') for k in (1, 2)] + [vox(x + .4 * k, z, .2, '#ffffff') for k in (1, 2)] + [vox(x + .4 * k, z, .2, '#ffffff') for k in (-1, 0, 3, 4)] for x, z in ((-6.6, 2.6), (3.5, 3), (-.9, 3.2))]; castle(0, -2.2, .55, '#a8b4e8', '#ff8a9a'); [vox(-8 + .5 * k, -4, (.25, .3, .9 + .5 * ((k * 7) % 5) / 2), '#6ac87a') for k in range(33)]
    L('mid'); [[vox(-8 + .55 * k, -4 + .55 * j, .275, ('#5fd84f' if j == h else '#c8783a' if (k + j) % 2 else '#b0642c')) for j in range(h + 1)] for k in range(30) for h in [1 + (abs(k - 14.5) > 7) + (abs(k - 14.5) > 10)]]; castle(-5.6, -2.1, .42, '#c8c0e8', '#ff4f6a'); castle(5.6, -2.1, .42, '#c8c0e8', '#38b4ff')
    for x, c in ((-2.9, '#ff5cd6'), (2.9, '#48e6ff')): [vox(x, -3.05 + .3 * j, (.16, .16, .15), '#6a5aa8' if j % 2 else '#8a7ac8') for j in range(4)]; vox(x, -1.65, .3, '#ffd23b'); box(at(x, -1.65, -.12), .24, glow(c, 1.3), None, bevel=.02)
    [(vox(x, z, .26, '#ffd23b'), vox(x, z, (.1, .28, .1), '#fff', -.05)) for x, z in ((-1.2, 2.9), (-.6, 2.9), (0, 2.9), (.6, 2.9), (1.2, 2.9), (-6.8, 1.9), (6.8, 1.9))]
    L('near'); [vox(-8 + .7 * k, -4.45 + .35 * (abs(k - 11.5) > 7), .36, '#3fae3a') for k in range(24)]


@zone('zone_7', ('#ffb84a', '#ffe8a8'), '#f0c878', '#fff0c8', 1.35, ('#a86a20', '#fff0c8'), .7, ('#ffe06a', '#ff8a3b'), lights=[(-3.7, -1.1, '#ffb52e'), (3.7, -1.1, '#ffb52e')])
def _():
    sa = '#e8b868'; L('far'); disc(-2.6, 2.3, .8, '#fffbe0', 1.6); [cone(at(x, -1.7 + h / 2 - 1), h * 1.02, h, mat(hz('#d89a48', .35), .9), None, rot=(0, 0, 38), seg=4) for x, h in ((-5.4, 3.2), (4.8, 4.0), (1.2, 2.4))]; [ball(at(x, -3.4), (2.6, .5, 1.2), mat(hz(sa), .95), None) for x in (-7, -3.5, 0, 3.5, 7)]
    L('mid'); [ball(at(x, -4.2, R.uniform(-.3, .3)), (1.8, .9, .75), mat('#e0a850', .95), None) for x in range(-9, 10, 1)]
    def pil(x, h, r=.42, brk=False): [cyl(at(x, -3.3 + .55 * j), r, .53, stone('#d8a860'), None, bevel=.06) for j in range(h)]; box(at(x, -3.5), (r * 1.4, r * 1.3, .18), stone('#c89850'), None); brk or box(at(x, -3.2 + .55 * h), (r * 1.45, r * 1.3, .17), stone('#c89850'), None)
    pil(-3.9, 8); pil(3.9, 11); pil(-6.6, 5, brk=True); pil(6.6, 11); box(at(5.3, 3.0), (2.2, .5, .25), stone('#d8a860'), None)
    # grandpa stone heads with big moustaches
    for x, s in ((-5.3, 1), (5.3, 1)): box(at(x, -2.4, -.5), (.62, .5, .85), stone('#c08a48'), None, bevel=.16); box(at(x, -1.85, -1.05), (.6, .1, .1), stone('#a87038'), None, bevel=.05); box(at(x, -2.25, -1.1), (.12, .14, .3), stone('#b07a40'), None, bevel=.06); [ball(at(x + k * .26, -2.05, -.98), (.13, .06, .1), glow('#ffe06a', 1.2), None) for k in (-1, 1)]; [ball(at(x + k * .27, -2.6, -1.08), (.32, .12, .14), mat('#fff0d8', .8), None, rot=(0, k * 18, 0)) for k in (-1, 1)]
    [cyl(at(x, -1.5, -.5), .05, .6, wood(), None) and ball(at(x, -1.1, -.5), (.12, .12, .2), glow('#ffb52e', 3), None) for x in (-3.7, 3.7)]; [boulder(x, -3.6, r, '#c89850') for x, r in ((-1.8, .3), (1.5, .25), (2.4, .35))]; [tube([at(x, -3.6), at(x, -2.7)], .16, mat('#4fae5a', .6), None) and tube([at(x, -3.2), at(x + .35, -3.15), at(x + .36, -2.8)], .1, mat('#4fae5a', .6), None, smooth=True) for x in (-2.6, 2.7)]
    L('near'); [ball(at(x, -4.8), (1.6, .6, .8 + .4 * (abs(x) / 8)), mat('#a8743a', .95), None) for x in range(-9, 10)]


@zone('zone_8', ('#ff9a2e', '#7a1a0a'), '#e86a1a', '#ffe0b0', 1.1, ('#ff6a12', '#ffd0a0'), .6, ('#ffe06a', '#ff4a1f'), lights=[(0, .4, '#ffd86a'), (-5.4, -1.6, '#ff8a1f'), (5.4, -1.6, '#ff8a1f')])
def _():
    st = mat('#8a4a3a', .4, .4); L('far'); ball(at(0, .3), 1.7, glow('#ffe08a', 1.6), None); ball(at(0, .3, .4), 2.15, glow('#ff9a2e', .8), None); [torus(at(0, .3, -.5), r, .13, mat(hz('#6a2a2a', .25), .4, .5), None, rot=(a, b, 0)) for r, a, b in ((2.6, 90, 0), (3.1, 78, 14), (3.6, 70, -20))]; [box(at(s * 5.5, 0), (.5, .2, 4), mat(hz('#7a2a20', .3), .6), None) for s in (-1, 1)]; ridge(-3.0, '#8a3020', (.6, 1.1))
    L('mid'); ridge(-3.8, '#6a2a2a', (.5, .8)); 
    for s in (-1, 1):
        tube([at(s * 8, 2.6), at(s * 5.2, 2.6), at(s * 4.6, 2.2), at(s * 4.6, -3.6)], .3, st, None); [torus(at(s * 4.6, z), .34, .09, gold(), None, rot=(0, 0, 0)) for z in (1.4, -.6, -2.6)]; cyl(at(s * 6.4, -2.1), .75, 2.6, mat('#a85a3a', .35, .4), None); ball(at(s * 6.4, -.8), .75, mat('#a85a3a', .35, .4), None); [cyl(at(s * 6.4, z, -.7), .22, .1, glow('#ffc23b', 2.2), None, rot=(90, 0, 0)) for z in (-1.4, -2.3)]; gear(.75, gold(), None, at(s * 3.1, 3.5, .2), 9, .1); gear(.55, st, None, at(s * 2.0, 3.8, .3), 8, .1); gear(.8, mat('#c8783a', .3, .5), None, at(s * 7.3, .9, -.2), 10, .12)
    box(at(0, 4.2), (9, .6, .3), st, None); [cyl(at(x, 3.92, -.5), .09, .08, gold(), None, rot=(0, 0, 0)) for x in range(-8, 9)]; box(at(0, -3.75, -.6), (3.4, .5, .12), st, None); [box(at(x, -3.55, -1), (.12, .05, .05), glow('#ffd23b', 2), None) for x in (-2.4, -1.2, 0, 1.2, 2.4)]
    L('near'); [tube([at(s * 8.4, -3.2), at(s * 6.8, -3.7), at(s * 6.4, -4.8)], .35, mat('#4a1c1c', .4, .4), None, smooth=True) for s in (-1, 1)]; ridge(-4.6, '#3a1414', (.5, .7), valley=.4)


@zone('world_brainrot', ('#38b4ff', '#ffd8f0'), '#a8dcff', '#fff4e0', 1.5, ('#38b8d8', '#ffffff'), .9)
def _():
    L('far'); disc(3.4, 2.4, .85, '#fff0a0', 1.4); [puff(x, z, s, '#ffffff') for x, z, s in ((-5.6, 2.6, .7), (-1, 3.1, .55), (6.4, 1.6, .6))]; box(at(0, -2.6), (9, .3, 1.6), mat('#38c8e8', .1, coat=1, emit=.15), None); [ball(at(x, -1.0, -.4), (.9, .1, .1), mat('#fff', emit=.4), None) for x in (-6, -3.4, -.4, 2.6, 5.8)]; [cone(at(x, -.6, -.2), .3, .5, mat('#7a94b8'), None) for x in (-2, 1.6)]; torus(at(-4.4, .4), .9, .36, mat('#ffb8e0', .3), None); torus(at(-4.4, .43, -.1), .9, .33, mat('#ff6fb8', .25, coat=1), None)
    L('mid'); [ball(at(x, -4.1, R.uniform(-.3, .3)), (1.7, .9, .7 + .3 * (abs(x) / 8) ** 2), mat('#ffe0a0', .95), None) for x in range(-9, 10)]
    def palm(x, h, l): P = [at(x + l * (k / 5) ** 2, -3.5 + h * k / 5) for k in range(6)]; tube(P, .16, wood('#b0783e'), None, smooth=True, r2=.11); tx, ty, tz = P[-1]; [plate([(0, .06), (.7, .22), (1.35, -.35), (.65, -.05), (0, -.08)], mat('#3dcf6a', .4), None, (tx, ty - .1 * sin(a), tz), .02, .03, (0, 0, a * 57.3)) for a in [k * pi / 4 for k in range(8)]]; [ball((tx + .15 * k, ty - .2, tz - .1), .13, mat('#8a5630', .5), None) for k in (-1, 0, 1)]
    palm(-6.4, 4.6, .9); palm(-4.2, 3.4, -.5); palm(6.5, 4.8, -.9)
    X = 4.3; cyl(at(X, -2.5), .62, 1.5, mat('#fff6ea', .3), None, r2=.85); cyl(at(X, -2.5), .74, .6, mat('#c8743a', .5), None, r2=.83); cyl(at(X, -1.7), .92, .16, mat('#ff5c8a', .3), None); ball(at(X, -1.6), (.7, .6, .3), mat('#fff', .7), None); cyl(at(X + .25, -1.2), .07, 1.1, mat('#38c8ff'), None, rot=(0, 14, 0)); eyes2(X, -2.2, .17, -.75); smile(None, -2.55, at(0, 0, -.8)[1], .15, x=X, open_=True)
    [ (cone(at(x, z - .15), .2, .55, mat('#e8a050'), None, rot=(180, 0, 0)), ball(at(x, z + .22), .26, mat(c, .4), None)) for x, z, c in ((-2.7, -3.0, '#ff8ad0'), (2.4, -3.1, '#7af0c8'))]; ball(at(-1.4, -3.45, -.8), .32, mat('#ff4f6a', .2, coat=1, tex='rainbowx'), None); plate(starpts(5, .26, .14), mat('#ff8a5c', .6), None, at(1.2, -3.45, -.9), .05, .05, (0, 14, 0))
    L('near'); [ball(at(x, -4.8), (1.5, .6, .7 + .4 * (abs(x) / 8)), mat('#d8a868', .95), None) for x in range(-9, 10)]


@zone('zone_9', ('#4a14a8', '#0a0228'), '#3a1080', '#e8d0ff', .85, lights=[(0, .8, '#c23bff'), (-5.2, -1.2, '#ff3fe0'), (5.4, -.9, '#8a5cff')])
def _():
    v = mat('#2a1060', .3, coat=.6); L('far'); ball(at(0, .8, .2), 1.05, mat('#020006', .1), None); [torus(at(0, .8), r, w, glow(c, 1.3), None, rot=(68, 14, 0)) for r, w, c in ((1.5, .16, '#ff5ce0'), (1.95, .1, '#c23bff'), (2.4, .06, '#7a5cff'), (3.0, .03, '#48c8ff'))]; torus(at(0, .8, -.3), 1.1, .05, glow('#ffe0ff', 2), None); [ball(at(R.uniform(-8, 8), R.uniform(-4, 4), 1), R.uniform(.015, .045), glow('#fff', 2), None, seg=8) for _ in range(120)]; [boulder(x, z, r, '#4a2a98') for x, z, r in ((-5.5, 2.2, .35), (4.6, 2.6, .28), (-3.4, -1.6, .4), (3.6, -1.7, .45))]
    L('mid')
    def isle(x, z, s, w=1.5): boulder(x, z, s, '#5a38a8', flat=w); cone(at(x, z - s * .9), s * w * .8, s * 1.7, stone('#3a2080'), None, rot=(180, 0, 0), tip=.05, seg=7); ball(at(x, z + s * .5), (s * w, s * .7, s * .28), mat('#8a4dff', .6), None)
    isle(-5.3, -2.3, .9); isle(5.4, -2.1, 1.0); isle(-6.8, 1.2, .5); isle(6.6, 1.7, .55); isle(-2.9, -3.3, .4); isle(2.8, -3.4, .45); isle(0, -3.7, .6, 2.2); [cluster(x, z, s, ['#ff3fe0', '#c23bff', '#7a5cff'], 5, 1, 1) for x, z, s in ((-5.4, -1.9, 1.2), (5.5, -1.7, 1.3), (-6.8, 1.4, .6), (6.6, 1.9, .6), (0, -3.4, .4))]; [tube([at(x, 4.5), at(x + .4 * sin(x), 3.6), at(x + .2, 3.0)], .16, v, None, smooth=True, r2=.02) for x in (-7, -5.5, -3.8, 3.7, 5.4, 7)]
    L('near'); [cone(at(x, -4.4), .35, 1.3 + .5 * abs(x) / 8, mat('#160638', .3), None, seg=6) for x in [k * .75 - 8 for k in range(22)]]


@zone('zone_10', ('#3a2ad8', '#0c0438'), '#3a2ab0', '#e8e0ff', .9, lights=[(0, 2.7, '#ffffff'), (-4.9, 0, '#ff5cd6'), (4.9, .2, '#48e6ff'), (-1.5, -3.2, '#ffe53b'), (1.5, -3.2, '#3dea6b')])
def _():
    L('far'); [ball(at(R.uniform(-8, 8), R.uniform(-4, 4), 1), R.uniform(.015, .05), glow('#fff', 2), None, seg=8) for _ in range(110)]; ball(at(-4.2, 1.2), 1.0, twotone('stripes', '#ff8a5c', '#ffd08a', rot=(0, 1.4, 0), scale=1.5), None); torus(at(-4.2, 1.2), 1.6, .1, mat('#ffe6b0', emit=.4), None, rot=(72, 16, 0)); ball(at(4.6, .6), .75, mat('#48c8ff', .3, tex='galaxy'), None); [plate([(-.08, 3.9), (.08, 3.9), (x + .5, -4), (x - .5, -4)], mat(c, emit=.9, alpha=.16), None, at(0, 0, .5 + .02 * k), .005, 0) for k, (x, c) in enumerate(((-6, '#ff5cd6'), (-3, '#ffe53b'), (0, '#3dea6b'), (3, '#48e6ff'), (6, '#8a5cff')))]
    L('mid'); cyl(at(0, 3.6), .025, 1.2, steel(), None); b = ball(at(0, 2.6), .72, mat('#e8f0ff', .06, .85), None, seg=20); b.data.polygons.foreach_set('use_smooth', [False] * len(b.data.polygons)); [ball(at(.72 * cos(a) * cos(p), 2.6 + .72 * sin(p), -.72 * abs(sin(a)) * cos(p)), .05, glow(R.choice(RB), 3), None, seg=10) for a, p in [(R.uniform(0, 6.28), R.uniform(-1.2, 1.2)) for _ in range(40)]]
    [box(at(-7.8 + 1.2 * q, -3.9 + .12 * r, -1.2 + .7 * r), (.57, .33, .12), glow(RB[(q * 2 + r * 3) % 7], .55), None, bevel=.04) for q in range(14) for r in range(3)]
    for s in (-1, 1): box(at(s * 5.2, -2.1), (.75, .5, 1.3), mat('#2a1f5a', .3, coat=.8), None, bevel=.08); [(cyl(at(s * 5.2, z, -.5), r, .1, mat('#ff5cd6' if s < 0 else '#48e6ff', .3, emit=.7), None, rot=(90, 0, 0)), cyl(at(s * 5.2, z, -.58), r * .55, .1, mat('#120a30', .3), None, rot=(90, 0, 0))) for z, r in ((-2.6, .5), (-1.5, .3))]; [torus(at(s * (6.9), z), .5, .05, glow('#ffe53b', 1.6), None) for z in (.2, 1.4)]; [plate(starpts(5, .36, .18), glow(c, 1.3), None, at(s * x, z), .05, .03) for x, z, c in ((4.4, 1.6, '#ffe53b'), (6, 2.7, '#ff5cd6'), (3.2, 3.3, '#48e6ff'))]
    L('near'); [box(at(-7.5 + 1.5 * k, -4.4), (.72, .3, .25 + .2 * (abs(k - 5) > 3)), mat('#1c1250', .3, coat=.8), None, bevel=.05) for k in range(11)]


@zone('world_orbit', ('#141a58', '#04041c'), '#2a3a80', '#e8f4ff', 1, lights=[(-4.1, 2.9, '#48e6ff'), (4.1, 2.9, '#48e6ff'), (-5.6, -1.9, '#3dffb0'), (5.6, -1.9, '#ff5c8a')])
def _():
    pn = mat('#d8e0f4', .3, .2, coat=.6); d = mat('#4a558a', .35, .4); L('far'); [ball(at(R.uniform(-8, 8), R.uniform(-4, 4), 1), R.uniform(.015, .05), glow('#fff', 2), None, seg=8) for _ in range(140)]; ball(at(1.2, -3.4), 3.4, mat('#2f8af0', .4, coat=.4, emit=.12), None, seg=64); [ball(at(1.2 + 3.42 * a, -3.4 + 3.42 * b, -3.42 * math.sqrt(max(0, 1 - a * a - b * b)) + .28), (r, .3, r * .6), mat('#3dcf6a', .7), None) for a, b, r in ((-.4, .72, .7), (.1, .85, .5), (.45, .6, .8), (-.1, .55, .4))]; torus(at(1.2, -3.4, .2), 3.5, .07, glow('#8ae0ff', .8), None); ball(at(-4, 1.9), .5, stone('#c8c4d8'), None); [ball(at(-4 + a, 1.9 + b, -.45), .1, stone('#a8a4b8'), None) for a, b in ((-.15, .1), (.2, -.1))]
    L('mid'); [box(at(0, s * 3.95), (9, .8, .55), pn, None, bevel=.06) for s in (-1, 1)]; [box(at(-7.4 + 2.1 * k, s * 3.95, -.85), (.02, .05, .5), d, None) for k in range(8) for s in (-1, 1)]; [box(at(x, 0), (.24, .6, 3.6), pn, None, bevel=.08) for x in (-3.85, 3.85)]; [box(at(-4.1 + 8.2 * k, 3.25, -.6), (.8, .1, .07), glow('#48e6ff', 2.5), None) for k in (0, 1)]; [torus(at(0, 0, .2), 3.7, .1, d, None)] if False else None
    for s in (-1, 1): box(at(s * 6.0, 0, .2), (1.9, .4, 3.6), d, None, bevel=.05); box(at(s * 5.6, -1.6, -.3), (1.1, .15, .75), mat('#0e1a3a', .06, coat=1), None, bevel=.06); [box(at(s * 5.6 - .75 + .3 * k, -1.95 + .12 * ((k * 5) % 4), -.48), (.09, .02, .1 + .11 * ((k * 5) % 4)), glow('#3dffb0' if s < 0 else '#ff5c8a', 1.6), None, bevel=.01) for k in range(6)]; [ball(at(s * 5.6 - .8 + .32 * k, -2.65, -.35), .08, glow(RB[k], 2), None, seg=12) for k in range(6)]; torus(at(s * 5.9, 1.2, -.3), .75, .14, pn, None); cyl(at(s * 5.9, 1.2, -.2), .72, .06, mat('#1a2a6a', .05, coat=1, tex='galaxy'), None, rot=(90, 0, 0))
    L('near'); [tube([at(s * 8.4, 3.4), at(s * 6.9, 4.1), at(s * 5.4, 4.6)], .2, mat('#2a3260', .4, .4), None, smooth=True) for s in (-1, 1)]; [box(at(s * 7.7, -4.2), (1.2, .4, .5), mat('#2a3260', .4, .4), None, bevel=.1) for s in (-1, 1)]


@zone('zone_11', ('#ff8ad8', '#ffe0f0'), '#ff9ad8', '#fff0ea', 1.0, ('#e85aa8', '#ffe0f4'), .65, lights=[(-5, .9, '#ffb8f0'), (5.1, 1.1, '#b8f0ff')])
def _():
    def lolly(x, h, r, a, b): cyl(at(x, -3.4 + h / 2), .07, h, mat('#fff', .3), None); cyl(at(x, -3.4 + h + r * .8, -.05), r, .22, twotone('stripes', a, b, rot=(0, .8, .3), scale=2.6), None, rot=(90, 0, 0), bevel=.09)
    def cane(x, h, s=1): tube([at(x, -3.7), at(x, -3.7 + h), at(x + .3 * s, -3.3 + h), at(x + .65 * s, -3.7 + h)], .15, twotone('stripes', '#ff3b6a', '#ffffff', rot=(0, .8, 0), scale=2.6), None, smooth=True)
    L('far'); [ball(at(x, -2.6), (1.9, .8, h), mat(c, .6), None) for x, h, c in ((-6.5, 3.2, '#ffd0ea'), (-3, 2.4, '#d8c8ff'), (.4, 3.0, '#ffe0c8'), (3.6, 2.3, '#c8ecff'), (6.8, 3.4, '#ffd0ea'))]; [ball(at(x, -2.6 + h * .8, -.1), (1.2, .7, h * .28), mat('#ffffff', .5), None) for x, h in ((-6.5, 3.2), (.4, 3.0), (6.8, 3.4))]; [ball(at(x, -2.5 + h, -.1), .22, mat('#ff4f6a', .2, coat=1), None) for x, h in ((-6.5, 3.5), (.4, 3.3), (6.8, 3.7))]; [puff(x, z, .6, '#ffffff') for x, z in ((-1.6, 3), (3.4, 2.9), (-4.6, 3.2))]
    L('mid'); [ball(at(x, -4.1, R.uniform(-.3, .3)), (1.5, .8, .75), mat(['#ff9ad8', '#ffb8e4'][x % 2], .3, coat=.8), None) for x in range(-9, 10)]; lolly(-5, 3.3, .95, '#ff4f9a', '#fff'); lolly(5.1, 3.6, 1.0, '#38c8ff', '#fff'); lolly(-3.2, 1.3, .5, '#ffd23b', '#fff'); lolly(3.4, 1.2, .5, '#8a5cff', '#fff'); cane(-6.8, 3.0); cane(6.5, 3.2, 1); [ball(at(x, -3.45, -.8), (.36, .34, .4), mat(c, .12, coat=1, trans=.2, emit=.15), None) for x, c in ((-4.1, '#3dea8a'), (-2.2, '#ff5c5c'), (-1.2, '#ffd23b'), (1.1, '#38c8ff'), (2.2, '#ff8a3b'), (4.4, '#b06bff'))]
    for k in range(19): x = -8.6 + .95 * k; h = .5 + .5 * ((k * 7) % 5) / 4; cap(at(x, 4.4), at(x, 4.2 - h), .3, mat('#ff6fb8', .15, coat=1), None)
    box(at(0, 4.5), (9, .5, .4), mat('#ff6fb8', .15, coat=1), None)
    L('near'); [ball(at(x, -4.8), (1.2, .6, .7 + .4 * abs(x) / 8), mat('#c84a9a', .3, coat=.6), None) for x in range(-9, 10)]


@zone('zone_12', ('#2a7a8a', '#0a2030'), '#2a6a78', '#e0fff8', 1, lights=[(-5.3, .2, '#3dffb0'), (5.3, .2, '#ff8a3b'), (0, -3.3, '#ffd23b')])
def _():
    st, d = mat('#a8bccc', .35, .4), mat('#4a6478', .4, .4); L('far'); [gear(r, mat(hz(c), .4, .4), None, at(x, z), n, .15) for x, z, r, n, c in ((-4.6, .8, 1.8, 12, '#4a8a9a'), (-1.7, 2.3, 1.2, 10, '#3a7a8a'), (1.9, .9, 1.7, 12, '#5a9aa8'), (4.7, 2.5, 1.4, 10, '#4a8a9a'))]; [box(at(x, 0, .5), (.18, .1, 4.4), mat(hz('#3a5a6a'), .5), None) for x in range(-8, 9, 2)]; [box(at(x, -2.8), (.7, .2, h), mat(hz('#2a5a6a'), .5), None) for x, h in ((-6, 1.6), (-2.6, 1.1), (.4, 1.4), (3.6, 1.2), (6.4, 1.8))]
    L('mid'); box(at(0, -3.75), (9, .8, .34), d, None, bevel=.05); [cyl(at(-8 + .8 * k, -3.72, -.85), .26, .1, st, None, rot=(90, 0, 0)) for k in range(21)]; [plate([(-.2, -.1), (.05, -.1), (.2, .1), (-.05, .1)], mat('#ffd23b', emit=.4), None, at(-7.8 + .6 * k, -4.0, -.9), .01, .01) for k in range(27)]
    for s in (-1, 1):
        box(at(s * 6.2, -1.0), (1.1, .5, 2.4), st, None, bevel=.1); box(at(s * 6.2, .3, -.5), (.8, .06, .5), mat('#0a2030', .06, coat=1), None, bevel=.05); [ball(at(s * 6.2 + k * .33, .35, -.6), (.16, .05, .2), glow('#3dffb0' if s < 0 else '#ff8a3b', 2.5), None) for k in (-1, 1)]; [box(at(s * 6.2, -1.2 - .35 * k, -.52), (.7, .04, .1), d, None, bevel=.02) for k in range(4)]; J = [at(s * 4.4, 3.8), at(s * 3.7, 2.6), at(s * 4.5, 1.6)]; [cap(J[k], J[k + 1], .16, mat('#ff8a1f', .3, coat=.6), None) for k in (0, 1)]; [ball(j, .26, d, None) for j in J]; [box((J[2][0] + k * .2, J[2][1], J[2][2] - .4), (.06, .12, .25), st, None, rot=(0, k * 14, 0)) for k in (-1, 1)]; box((J[2][0], J[2][1], J[2][2] - .75), .22, mat('#ffd23b', .3), None)
    box(at(0, 4.1), (9, .6, .3), d, None); [tube([at(-9, 3.6 - .25 * k, -.3), at(9, 3.6 - .25 * k, -.3)], .08, mat(c, .3, .3), None) for k, c in enumerate(('#ff5c5c', '#38c8ff'))]; [box(at(x, -3.15, -.5), .26, mat(c, .4), None, bevel=.04) for x, c in ((-2.9, '#c8844a'), (-1.0, '#c8844a'), (1.2, '#c8844a'), (3.1, '#c8844a'))]
    L('near'); [gear(1.2, mat('#1a3444', .4, .4), None, at(s * 7.6, -4.1), 10, .2) for s in (-1, 1)]; [gear(.8, mat('#1a3444', .4, .4), None, at(s * 7.7, 4.0), 9, .2) for s in (-1, 1)]


@zone('world_obby', ('#48b0ff', '#d8f4ff'), '#b0e0ff', '#fff8e8', 1.5, ('#6ac0ff', '#ffffff'), .95)
def _():
    def br(x, z, n, c, s=.36, dy=0): box(at(x, z, dy), (n * s, .4, .2), mat(hz(c), .22, coat=1), None, bevel=.03); [cyl(at(x + (k - (n - 1) / 2) * 2 * s, z + .26, dy), .19, .12, mat(hz(c), .22, coat=1), None) for k in range(n)]
    L('far'); [torus(at(0, -2.6, .6), 4.0 + .28 * k, .15, glow(RB[6 - k], .75), None) for k in range(7)]; [puff(x, z, s, '#ffffff') for x, z, s in ((-6, 2.4, .8), (5.4, 2.9, .7), (-1, 2.9, .5), (-4.4, -2.6, 1.1), (4.4, -2.7, 1.1), (0, -3.2, 1.2))]; [br(x, z, n, c, .22) for x, z, n, c in ((-2.4, .8, 3, '#ff5c5c'), (-.6, 1.4, 2, '#ffd23b'), (1.4, .7, 3, '#3dea6b'))]
    L('mid'); [br(x, z, n, c) for x, z, n, c in ((-5.5, -2.5, 4, '#ff4a3b'), (-6.2, -.6, 3, '#ffd23b'), (-5.0, 1.3, 3, '#38b4ff'), (-6.6, 2.9, 2, '#3dea6b'), (5.6, -2.3, 4, '#8a5cff'), (6.2, -.4, 3, '#ff8a1f'), (5.1, 1.5, 3, '#ff5cb8'), (6.6, 3.0, 2, '#38b4ff'), (-2.8, -3.2, 2, '#3dea6b'), (2.7, -3.2, 2, '#ffd23b'))]; [puff(x, -3.9, .9, '#ffffff', dy=-.4) for x in (-7.4, -4.6, -1.6, 1.4, 4.4, 7.3)]
    cyl(at(5.1, 2.4), .05, 1.4, steel(), None); plate([(0, 0), (.8, .25), (0, .5)], mat('#3dea6b', emit=.3), None, at(5.15, 2.6), .03, .02); box(at(-5.5, -2.1, -.1), (.9, .36, .06), mat('#ff5a1f', .4, tex='lava'), None); [box(at(x, 3.95), (.3, .3, .2), mat(RB[k % 7], .22, coat=1), None, bevel=.03) for k, x in enumerate([-2.4 + .8 * k for k in range(7)])]
    L('near'); [puff(x, -4.5, .8, '#c8dcf4') for x in (-7.6, -5.4, 5.4, 7.6)]


@zone('zone_13', ('#5a4ac8', '#c8a8ff'), '#8a7ae0', '#fff0ff', 1.0, ('#8a7ae0', '#ffffff'), .75, lights=[(2.9, 2.3, '#fff0b0'), (-4.4, 1.7, '#ffe06a'), (5.6, .4, '#ffe06a'), (-6.2, .2, '#ffe06a')])
def _():
    L('far'); [ball(at(R.uniform(-8, 8), R.uniform(-1, 4), 1), R.uniform(.015, .05), glow('#fff', 1.6), None, seg=8) for _ in range(80)]; plate(arcpts(1.3, 60, 300, 24) + arcpts(1.05, 275, 85, 20, (.42, 0)), glow('#fff0b0', 1.1), None, at(2.6, 2.1), .15, .08, (0, 20, 0)); [puff(x, z, s, c) for x, z, s, c in ((-5.4, -.8, 1.1, '#b8a8ff'), (-1.4, -1.6, 1.3, '#c8b8ff'), (3.4, -1.4, 1.2, '#b8a8ff'), (6.8, -.4, 1.0, '#c8b8ff'))]
    L('mid'); [puff(x, -3.7, 1.05, c, dy=d) for x, c, d in ((-7, '#e8dcff', 0), (-4.4, '#ffd8f4', -.3), (-1.8, '#e8dcff', 0), (.9, '#ffd8f4', -.2), (3.6, '#e8dcff', 0), (6.4, '#ffd8f4', -.3))]; [(cap(at(x, 4.4), at(x, z), .012, mat('#fff', emit=.4), None), plate(starpts(5, s, s * .52), mat('#ffe06a', .3, emit=.9), None, at(x, z - s), .05, .05)) for x, z, s in ((-6.2, .7, .42), (-4.4, 2.2, .5), (-2.6, 3.3, .3), (2.4, 3.3, .3), (4.3, 1.9, .45), (5.6, .9, .36))]
    for x, z, s in ((-5.6, -2.4, 1), (5.5, -2.3, 1.05)): puff(x, z, .55 * s, '#ffffff'); X = x + .75 * s * (1 if x < 0 else -1); ball(at(X, z + .15, -.35), (.3 * s, .26 * s, .26 * s), mat('#6a5aa8', .6), None); [tube([at(X + k * .11 - .06, z + .17, -.62), at(X + k * .11, z + .13, -.65), at(X + k * .11 + .06, z + .17, -.62)], .015, mat('#fff'), None, smooth=True) for k in (-1, 1)]; [cap(at(x + k * .3, z - .3), at(x + k * .3, z - .75), .07, mat('#6a5aa8'), None) for k in (-1, 1)]
    box(at(0, -3.35, -.8), (.9, .5, .24), mat('#ff9ad8', .7), None, rot=(0, 5, 0), bevel=.2)
    L('near'); [puff(x, -4.5, .85, '#7a68c0') for x in (-7.8, -5.6, 5.6, 7.8)]


@zone('zone_14', ('#0a5a3a', '#02140c'), '#0a4a30', '#d0ffe0', .8, ('#0a3a24', '#c0ffd8'), .5, ('#3dff7a', '#ff3fd0'), lights=[(-5, -.5, '#3dff7a'), (5, .3, '#ff3fd0'), (0, 1.2, '#3dff7a')])
def _():
    k_ = mat('#12281e', .3, coat=.8); gl = glow('#3dff7a', 1.4); mg = glow('#ff3fd0', 1.4); L('far'); [box(at(-8 + .5 * q, R.uniform(-3, 4), .6), (.03, .02, R.uniform(.2, .9)), glow('#1fae5a', .9), None, bevel=0) for q in range(33) for _ in range(2)]; disc(0, 1.0, 1.4, '#3dff8a', .8); [box(at(0 + R.uniform(-.2, .2), 1.0 - 1.2 + .3 * k, .9 - .1), (1.5, .02, .05), mat('#02140c'), None, bevel=0) for k in range(9)]; [box(at(x, -2.6), (.5, .3, h), mat(hz('#14402c', .3), .4), None, bevel=.02) for x, h in ((-6.4, 2.6), (-4.6, 1.7), (-2.6, 2.1), (2.8, 1.9), (4.8, 2.5), (6.6, 1.6))]
    L('mid'); box(at(0, -3.95), (9, 2, .2), k_, None); [box(at(-8 + 1 * q, -3.73), (.025, 2, .02), gl, None, bevel=0) for q in range(17)]; [box(at(0, -3.73, -1.8 + .7 * q), (9, .02, .02), gl, None, bevel=0) for q in range(6)]
    for s in (-1, 1):
        for j in range(5): o = R.uniform(-.25, .25); box(at(s * 5.4 + o, -3.1 + 1.05 * j), (.8 + R.uniform(-.2, .2), .5, .48), k_, None, bevel=.03); box(at(s * 5.4 + o, -3.1 + 1.05 * j + .5), (.8, .45, .035), gl if j % 2 else mg, None, bevel=0)
        box(at(s * 7.4, -1.2), (.6, .4, 2.6), k_, None); [box(at(s * 7.4, -3 + .5 * j, -.42), (.4 * R.random() + .1, .02, .05), gl, None, bevel=0) for j in range(9)]
    [box(at(R.uniform(-3.6, 3.6), R.uniform(2.6, 3.9), R.uniform(-.4, .4)), R.uniform(.08, .24), R.choice([k_, gl, mg, glow('#3df0ff', 1.2)]), None, rot=(0, 0, 20), bevel=.02) for _ in range(18)]; text3('404', mg, None, at(-5.3, 2.9, -.6), .8, .05); text3('ERR0R', gl, None, at(5.3, 2.9, -.6), .55, .05)
    L('near'); [box(at(-8 + .8 * k, -4.5), (.38, .3, .25 + .6 * R.random() * (abs(k - 10) > 5)), mat('#06140e', .4, coat=.6), None, bevel=.02) for k in range(21)]


@zone('zone_15', ('#3a3a6a', '#e8e0ff'), '#a8a8d8', '#fffaf0', 1.25, ('#6a6aa8', '#ffffff'), .8, lights=[(0, 1.1, '#fff0b0'), (-3.7, 2.6, '#ffe6a0'), (3.7, 2.6, '#ffe6a0')])
def _():
    M = mat('#f0ecff', .25, coat=.8); L('far'); disc(0, 1.1, 1.45, '#fff6d0', 1.4); cyl(at(.0, 1.1, .5), 1.2, .05, mat('#16142e', .5), None, rot=(90, 0, 0), seg=64); torus(at(0, 1.1, .3), 1.24, .05, glow('#fff', 2.5), None); [plate([(-.04, 1.7), (.04, 1.7), (.0, 2.3 + .5 * (k % 2))], glow('#ffe6a0', 1.4), None, at(0, 1.1, .8), .01, .01, (0, 22.5 * k, 0)) for k in range(16)]; [ball(at(R.uniform(-8, 8), R.uniform(0, 4), 1.2), R.uniform(.015, .045), glow('#fff', 2), None, seg=8) for _ in range(90)]; [puff(x, -2.4, 1.1, '#c8c4f0') for x in (-6.6, -3.4, 0, 3.4, 6.6)]
    L('mid'); [box(at(0, -4.1 + .28 * k, .1 * k), (9 - 1.9 * k * (k > 0), .9 - .1 * k, .15), M, None, bevel=.03) for k in range(3)]
    for x in (-3.8, 3.8, -6.4, 6.4): cyl(at(x, -.2), .4, 6.2, M, None, r2=.34); [torus(at(x, z), .43, .08, gold(), None, rot=(0, 0, 0)) for z in (-3.0, 2.7)]; box(at(x, 3.0), (.6, .5, .15), M, None); box(at(x, -3.3), (.6, .55, .18), M, None)
    box(at(0, 3.6), (9, .5, .4), M, None); box(at(0, 3.2, -.1), (9, .5, .07), gold(), None); [plate(starpts(4, .3, .09), gold(), None, at(x, 3.62, -.55), .03, .02) for x in (-6.4, -3.8, 0, 3.8, 6.4)]; [cluster(x, -3.4, .9, c, 5, 1, .8) for x, c in ((-5.1, ['#ffffff', '#ff8ae8']), (5.1, ['#ffffff', '#8ae8ff']))]; [cyl(at(x, 2.1), .015, 1.3, gold(), None) and ball(at(x, 1.4), .2, glow('#fff0b0', 2), None) for x in (-5.1, 5.1)]; text3('?', gold(), None, at(0, -3.0, -.4), .9, .08)
    L('near'); [puff(x, -4.5, .8, '#8a88b8') for x in (-7.6, -5.4, 5.4, 7.6)]; [cyl(at(s * 8.1, 0), .5, 9, mat('#7a78a8', .4), None) for s in (-1, 1)]


def build(key):
    z = Z.all[key]; LAY.clear(); CUR_H[0] = z['haze']; R.seed(key)
    reset(res=512, samples=8, zoom=16, tilt=0); s = bpy.context.scene; known = {o.name for o in bpy.data.objects}
    for n, o in S.lights.items(): bpy.data.objects.remove(o)
    ra = [n for n in s.world.node_tree.nodes if n.type == 'VALTORGB'][0].color_ramp.elements; ra[0].color = hexc(z['amb'][0]); ra[-1].color = hexc(z['amb'][1]); ra[1].color = hexc(mix(*z['amb'], .5))
    [n for n in s.world.node_tree.nodes if n.type == 'BACKGROUND'][0].inputs[1].default_value = z['amb_s']
    def sun(c, p, rot): d = bpy.data.lights.new('s', 'SUN'); d.color = hexc(c)[:3]; d.energy = p; d.angle = .12; o = bpy.data.objects.new('s', d); s.collection.objects.link(o); o.rotation_euler = [math.radians(a) for a in rot]; known.add(o.name)
    sun(z['kc'], 2.4 * z['kp'], (52, -14, -32)); sun(z['rims'][0], .9, (100, 0, -62)); sun(z['rims'][1], .9, (100, 0, 62))
    ot = globals()['L']
    def L2(n): tagall(known); CURL[0] = n
    globals()['L'] = L2; CURL[0] = 'far'
    # sky card
    me = plate([(-9, -5), (9, -5), (9, 5), (-9, 5)], None, None, (0, 14, 0), .01, 0); m = bpy.data.materials.new('sky'); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear(); e = nt.nodes.new('ShaderNodeEmission'); o = nt.nodes.new('ShaderNodeOutputMaterial'); nt.links.new(e.outputs[0], o.inputs[0]); tc = nt.nodes.new('ShaderNodeTexCoord'); sp = nt.nodes.new('ShaderNodeSeparateXYZ'); mr = nt.nodes.new('ShaderNodeMapRange'); mr.inputs[1].default_value = -4; mr.inputs[2].default_value = 4; nt.links.new(tc.outputs['Object'], sp.inputs[0]); nt.links.new(sp.outputs[1], mr.inputs[0])
    from toy import _ramp
    nt.links.new(_ramp(nt, mr.outputs[0], [(0, z['sky'][1]), (1, z['sky'][0])]), e.inputs[0]); me.data.materials.append(m)
    for ob in bpy.data.objects: ob.visible_shadow = ob.visible_shadow if ob is not me else False
    z['f'](); tagall(known); globals()['L'] = ot
    return z


def render(key, scale=1.0):
    build(key); s = bpy.context.scene; d = f'{OUT}/world_{key}'; os.makedirs(d, exist_ok=True); s.render.threads = int(os.environ.get('ART_THREADS', '1'))
    S.cam.data.clip_end = 60; S.cam.location = (0, -20, 0); S.cam.rotation_euler = (pi / 2, 0, 0)
    for lay, w in (('far', 1024), ('mid', 2048), ('near', 1024)):
        for o in bpy.data.objects:
            if o.name in LAY: hide = LAY[o.name] != lay; o.hide_render = hide
        s.render.film_transparent = lay != 'far'; s.render.resolution_x = int(w * scale); s.render.resolution_y = int(w * scale / 2); s.render.filepath = f'{d}/{lay}.png'; bpy.ops.render.render(write_still=True)


if __name__ == '__main__':
    ks = list(Z.all) if sys.argv[1] == 'all' else sys.argv[1].split(','); w, n = (int(x) for x in (sys.argv[2] if len(sys.argv) > 2 else '0/1').split('/')); sc = float(sys.argv[3]) if len(sys.argv) > 3 else 1
    for k in ks[w::n]:
        t = time.time()
        try: render(k, sc); print('WORLD', k, round(time.time() - t, 1))
        except Exception:
            import traceback; print('FAIL', k); traceback.print_exc()
