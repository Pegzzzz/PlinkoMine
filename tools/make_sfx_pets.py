"""Plinko Miner v0.15 sounds: egg hatching, pets, fusing, UI clicks. Same soft, original,
procedural style as make_sfx_soft.py.

    python3 tools/make_sfx_pets.py   -> art/sfx_soft/*.ogg
"""
import numpy as np
from make_sfx_soft import SR, t, env, lp, marimba, bell, noise, mixat, note, save


def main():
    # egg wobble: a hollow wooden knock
    save("wobble", mixat([(0, marimba(note(62), 0.22, 18), 1), (0, noise(0.06, 1500, 50), 0.25)], 0.22), 0.35)
    # egg crack: crunchy snap + tiny bell
    save("crack", mixat([(0, noise(0.12, 3500, 30), 1), (0.02, noise(0.08, 1800, 45), 0.8), (0.05, bell(note(88), 0.3, 12), 0.3)], 0.3), 0.45)
    # pet pops out: cheerful "boing" up-glide + chime
    x = t(0.35)
    f = 300 + 700 * (x / 0.35) ** 0.6
    boing = np.sin(2 * np.pi * np.cumsum(f) / SR) * env(0.35, 0.003, 9)
    save("petpop", boing + mixat([(0.12, bell(note(91), 0.6, 6), 0.6), (0.18, bell(note(96), 0.6, 6), 0.45)], 0.35), 0.45)
    # fuse: magical rising swirl into a chord
    x = t(1.4)
    f = 220 + 660 * (x / 1.4) ** 2
    swirl = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.minimum(1, x / 0.2) * np.exp(-x * 1.0) * 0.5
    save("fuse", swirl + mixat([(0.9, bell(note(m), 1.0, 3.5), 0.7) for m in (76, 81, 84, 88)], 1.4), 0.5)
    # rare egg drumroll: soft fast taps getting louder
    taps = [(i * 0.045, marimba(note(50), 0.08, 40), 0.3 + 0.7 * i / 30) for i in range(30)]
    save("drumroll", mixat(taps, 1.5), 0.45)
    # UI click: tiny soft tick
    save("click", marimba(note(84), 0.07, 45), 0.25)
    # panel open: airy whoosh
    save("whoosh", noise(0.25, 2500, 12) * np.sin(np.linspace(0, np.pi, int(SR * 0.25))), 0.25)
    # pet bonk on the boss: light pop
    save("bonk", mixat([(0, marimba(note(67), 0.12, 30), 1), (0, noise(0.04, 2500, 60), 0.3)], 0.12), 0.3)
    print("pet sfx done")


if __name__ == "__main__":
    main()
