#!/usr/bin/env python3
"""Send the shop in Config (price, on/off sale) + names, descriptions and icons to Roblox. Run AFTER publishing the game.
usage: python3 tools/dev/push_shop.py [key,key]      then: python3 tools/dev/check_prices.py"""
import os, re, subprocess, sys, time
U = "10784550958"; KEY = os.environ.get("ROBLOX_API_KEY", "proxy-injected")
root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
cfg = open(os.path.join(root, "src/shared/Config.luau")).read(); split = cfg.index("Config.Products = {")
ODDS = " Contains random items: the exact odds are shown in the game's store before you buy."
TEXT = {
    "vip": ("VIP", "x1.5 coins and x1.5 boss damage, forever. Plus a golden trail and a VIP tag."),
    "x2coins": ("2X COINS", "Every coin you earn is doubled, forever. Works while you are away too."),
    "lucky": ("LUCKY", "x2 luck forever: rare nuggets, lucky stars, crates and eggs."),
    "extraballs": ("+2 PICKAXES", "Two more pickaxes in the air at the same time, forever."),
    "x2gems": ("2X GEMS", "Every gem you earn is doubled, forever."),
    "autoopen": ("AUTO OPEN", "Opens crates and hatches eggs for you, and every 3+ crate opening gives 1 bonus item. Opening automatically is also free for everyone after the first ascension."),
    "relicslots": ("+2 GEAR SLOTS", "Wear 2 more pieces of gear at once, forever."),
    "starter": ("STARTER PACK", "One time only: 3 Cosmic Crates, a big pile of gems and x2 coins." + ODDS),
    "megarush": ("SERVER PARTY", "x2 coins for EVERYONE on your server for 15 minutes. Time you don't use is saved for you."),
    "coins": ("COIN BAG", "10 minutes of coins right now. Grows with your progress."),
    "coinsbig": ("COIN STASH", "1 hour of coins right now. Grows with your progress."),
    "gems": ("GEM POUCH", "A pouch of gems. Grows with your progress."),
    "gemsbig": ("GEM CHEST", "5 times the gems of a pouch. Grows with your progress."),
    "keys5": ("5 GEM CRATES", "5 Gem Crates to open whenever you like." + ODDS),
    "cosmiccrate": ("COSMIC CRATE", "Always EPIC or better." + ODDS),
    "cosmiccrate5": ("5 COSMIC CRATES", "5 Cosmic Crates. Always EPIC or better." + ODDS),
    "vault": ("MYTHIC CHEST", "Always LEGENDARY or better." + ODDS),
    "skipgolem": ("SKIP BOSS", "Stuck on a boss? Beat it right now and go to the next zone."),
    "minerpass": ("MINER PASS PREMIUM", "Unlocks the premium rewards of this season's Miner Pass, including the ones you already reached."),
    "bpskip": ("+1 PASS TIER", "Go up one Miner Pass tier right now."),
}
only = sys.argv[1].split(",") if len(sys.argv) > 1 else None; bad = 0
for m in re.finditer(r'\{ key = "(\w+)", id = (\d+), price = (\d+)([^\n]*)', cfg):
    key, pid, price, off = m[1], m[2], m[3], "retired = true" in m[4]
    if only and key not in only: continue
    kind = f"game-passes/v1/universes/{U}/game-passes/{pid}" if m.start() < split else f"developer-products/v2/universes/{U}/developer-products/{pid}"
    a = ["curl", "-s", "-w", "\n%{http_code}", "-X", "PATCH", "https://apis.roblox.com/" + kind, "-H", "x-api-key: " + KEY]
    if off: a += ["-F", "isForSale=false"]
    else:
        n, d = TEXT[key]; a += ["--form-string", "name=" + n, "--form-string", "description=" + d, "-F", "price=" + price, "-F", "isForSale=true", "-F", f"imageFile=@{root}/art/store_icons/shop/{key}.png;type=image/png"]
    for t in range(5):
        out = subprocess.run(a, capture_output=True, text=True).stdout.rsplit("\n", 1)
        if out[-1].startswith("2"): break
        time.sleep(2 + 2 * t)
    ok = out[-1].startswith("2"); bad += not ok; print("ok " if ok else "BAD", key, "OFF SALE" if off else price + " R$", "" if ok else out, flush=True); time.sleep(.7)
sys.exit(1 if bad else 0)
