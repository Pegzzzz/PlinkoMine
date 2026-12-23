#!/usr/bin/env python3
"""Compare every game pass / developer product price on Roblox with src/shared/Config.luau.
Also checks names on Roblox for casino words. Cloud sessions: the proxy injects the key.
usage: python3 tools/dev/check_prices.py   (exit code 1 on any mismatch)"""
import json, os, re, subprocess, sys, time
U = "10784550958"
KEY = os.environ.get("ROBLOX_API_KEY", "proxy-injected")
root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
cfg = open(os.path.join(root, "src/shared/Config.luau")).read()
split = cfg.index("Config.Products = {")
items = [(m.start() < split, m.group(1), int(m.group(2)), int(m.group(3)), "retired = true" in m.group(4))
         for m in re.finditer(r'\{ key = "(\w+)", id = (\d+), price = (\d+)([^\n]*)', cfg)]
def get(url):
    for t in range(5):  # Roblox answers without data when asked too fast
        out = subprocess.run(["curl", "-s", url, "-H", "x-api-key: " + KEY], capture_output=True, text=True).stdout
        try:
            d = json.loads(out)
        except ValueError:
            d = {}
        if d.get("name") or d.get("displayName"):
            break
        time.sleep(1.5 + 2 * t)
    return d
bad = 0
icons = {}
BANNED = re.compile(r"jackpot|casino|slot machine|gambl|\bbet\b|wager|plinko|vault", re.I)
for is_pass, key, pid, price, retired in items:
    if pid == 0:
        continue
    if is_pass:
        d = get(f"https://apis.roblox.com/game-passes/v1/universes/{U}/game-passes/{pid}/creator")
    else:
        d = get(f"https://apis.roblox.com/developer-products/v2/universes/{U}/developer-products/{pid}/creator")
    live = (d.get("priceInformation") or {}).get("defaultPriceInRobux")
    name = d.get("name") or d.get("displayName") or "?"
    flag = []
    if retired:  # v0.21: off sale on Roblox, owners keep it
        ok = not d.get("isForSale")
        bad += not ok
        print(("off " if ok else "BAD ") + f"{'pass' if is_pass else 'prod'} {key:14} retired  {name}  {'' if ok else 'STILL FOR SALE'}")
        continue
    if live != price:
        flag.append(f"PRICE roblox={live} config={price}")
    if (is_pass and not d.get("isForSale")) or (not is_pass and d.get("isForSale") is False):
        flag.append("NOT FOR SALE")
    icon = d.get("iconImageAssetId") or d.get("iconAssetId")
    if not icon or icon in icons:
        flag.append("NO ICON" if not icon else "SAME ICON AS " + icons[icon])
    icons[icon] = key
    if BANNED.search(name + " " + (d.get("description") or "")):
        flag.append("CASINO WORD in name/description")
    bad += bool(flag)
    print(("BAD " if flag else "ok  ") + f"{'pass' if is_pass else 'prod'} {key:14} {price:>4} R$  {name}  {' | '.join(flag)}")
print("mismatches:", bad)
sys.exit(1 if bad else 0)
