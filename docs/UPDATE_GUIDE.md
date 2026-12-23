# Update brief (read this first)

The game is called **Pickaxe Rain** (search title: `[UPDATE N] Pickaxe Rain: Idle Mining Simulator`). It was PlinkoMiner, then Pickaxe Drop (Dec 2026); the repo keeps its old name. Keep the keywords "idle mining simulator" in the title and the first line of the description: that is how players find the game in search. Description max 1000 characters, title max 50. Never keyword-stuff (no tag lists).

Updates are made ON REQUEST: the owner asks in a Claude session ("make an update"), there is no scheduled
task any more (removed 18 Dec 2026: it couldn't push to GitHub). This file is the standing brief for every
update: follow it, then update the ROADMAP section at the bottom.

## Setup (fresh container)

```bash
bash tools/dev/setup_tools.sh          # rojo + luau into ~/plinko-tools
export TOOLS=~/plinko-tools PATH=~/plinko-tools:$PATH
```

Keys: in a Claude cloud session the network proxy injects them. Send `x-api-key: proxy-injected` to
apis.roblox.com and `x-goog-api-key: proxy-injected` to generativelanguage.googleapis.com. Never ask
for keys in chat and never write a key into a file.

## Checks (all must pass before publishing)

```bash
for f in $(find src -name '*.luau'); do $TOOLS/luau-compile --binary $f >/dev/null || echo FAIL $f; done
cd tools/dev/srvtest && for d in drive.luau drive_fuzz.luau drive_buy.luau drive_odds.luau drive_refund.luau drive_best.luau drive_u1.luau drive_u2.luau drive_lock.luau drive_receipt.luau drive_reset.luau drive_passes.luau drive_group.luau; do DRIVE=$d python3 build.py && $TOOLS/luau bundle.luau 2>&1 | grep -i "error\|ERR"; done
# drive_passes must end with "PASS GATING OK", drive_u2 with "U2 OK", drive_group with "GROUP OK". The owner owns every pass on Roblox: test as a new player with !resetme (turns TEST MODE on) or toggle with !testmode.
cd ../uitest && for st in st_new st_end; do UISTATE=$PWD/$st.luau bash uitest.sh | tail -3; done
cd ../../.. && python3 tools/dev/check_prices.py      # Roblox prices/names == Config, no casino words
cd tools/dev/boardsim && MIN=130 TO=2400 bash simlong.sh > /tmp/long.txt   # only if balance changed; compare with long18.txt (early-pace target, no passes: zone 2 ~4m, zone 3 ~6.5m, zone 4 ~11.5m)
```

Known harmless output: `fuzz errors 0` (counts as a match for "error"), UI mock errors about
`g.Rotation + 6`, `CanvasPosition nil`, `.Offset of nil`. Anything else is a real failure.
Add a driver for every new server feature (copy drive_u1.luau) and a UI check in uitest.luau.

## Ship

**GitHub first, Roblox second.** The repo must always contain what is live. If you can't push, you must not
publish: a later publish from the repo would silently delete your update from the live game.

1. Bump `Config.Version`, set `Config.UpdateName` / `Config.UpdateNotes` (the what's-new popup).
2. `rojo build default.project.json -o PlinkoMine.rbxl`, commit (rebuilt PlinkoMine.rbxl included) and
   `git push origin HEAD:main`. If the push fails (e.g. no push access), STOP: don't publish. Push the work
   to any branch you can, or keep it in the session, and tell the owner exactly what to do.
3. Only after the push succeeded, publish (retry with backoff on "Server is busy"):
   `curl -s -X POST "https://apis.roblox.com/universes/v1/10784550958/places/137946632717686/versions?versionType=Published" -H "x-api-key: proxy-injected" -H "Content-Type: application/octet-stream" --data-binary @PlinkoMine.rbxl`
4. Rename the place for the update: PATCH `https://apis.roblox.com/cloud/v2/universes/10784550958/places/137946632717686?updateMask=displayName,description`
   with a displayName like `[UPDATE N] Pickaxe Rain: Idle Mining Simulator` (keep the emoji tag style, e.g. `[🎁UPDATE 2]`). Never use the word "plinko" anywhere players can see it.
   Keep the first description line: "Pickaxe Rain is an idle mining simulator: ...". Put the update news after it.
5. Report to the user: what shipped, what was tested, and the Gemini prompt for the new art.

## Art

Since v0.19 all game art is our own 3D, animated, made by scripts in `tools/art3d` (Blender as a Python module, no app needed):

1. Setup: `python3 -m venv VENV && VENV/bin/pip install bpy` then `export ART_PY=VENV/bin/python ART_OUT=/some/dir`.
2. Model: add a function in `board.py`, `pets.py`, `bosses.py`, `items.py` (kit: `toy.py`) or a zone in `worlds.py`.
   Look: realistic and angular. Fractured rock, worn metal, faceted gems, no faces on objects, bosses on the shared `hulk()` frame with glowing eyes, warm key light, cool shadows. No toy shapes, no pink cheeks, no googly eyes. `post.py` `grade()` darkens the worlds so the board stays readable.
   Frames: 8 (pets/critters: 0-6 loop, 7 blink; carts: 0-5 roll, 6-7 gulp; bosses 16: 0-6 idle, 7 blink, 8-9 hurt, 10-15 attack).
3. Render: `./run.sh 'pet_newthing'`; look at it with `./sheet.sh out.png 110 8 all pet_newthing`. Worlds: `$ART_PY worlds.py zone_1`.
4. Pack: `python3 pack.py $ART_OUT pack` (needs every render; keep the renders or re-render), `python3 upload.py` (only changed
   sheets are uploaded), `python3 pack.py $ART_OUT luau` (writes `src/shared/Anim.luau`).
   Adding one item to a full family shifts later sheets, so they re-upload; that is fine.
5. In code just use the name: `Style.image(props, "pet_newthing")`. One-shot moves: `Style.play(image, "attack")`.
   Timing per family is in `MOVES` in `Style.luau`.
6. See it: `SHOT=scene.luau SHEETS=art/sheets:art OUT=x.png bash tools/dev/shot/shot.sh` draws the real game UI to a picture.

Store art (icon + thumbnails) is staged from the same models: `tools/art3d/promo.py` (scenes `icon`, `rain`, `boss`, `tiers`; also needs
`pip install shapely fonttools`). `$ART_PY promo.py rain 40 12` = quick preview, `100 64` = final (4-6 min each); `ONLY=text` redoes one layer.
Then `python3 promo_post.py rain $ART_OUT/promo/rain out.png`. Finished files: `art/store/blender/`.

Store icons (the Roblox purchase prompt): `tools/video/hero.py` renders + `tools/art3d/store_icons.py` -> `art/store_icons/shop/<key>.png`
(one per item on sale, overview in `art/store_icons/sheet.png`). `python3 tools/dev/push_shop.py` sends names, prices, icons and on/off sale to Roblox.

## Rules (never break)

- Original content only: no names, characters, art or look of existing games, films or brands.
  Flag anything that looks like a known IP to the user.
- Every Robux random purchase shows full odds, and the shown odds equal the server's odds.
- Nothing costs a currency and pays back the same currency (crates refund a different currency).
- No reward for liking, favoriting or following (Roblox rules). Friend/group rewards are fine.
- Every purchase gives something scaled to the player's progress; nothing can give zero.
- SHOP RULES (v0.21): (1) whatever plays the game for you can be earned free (auto upgrades: zone 5, auto
  skills: zone 8, auto open: first ascension); Robux only gives it sooner. (2) One item per effect.
  (3) No paid wheel spins, no paid cooldown skips. (4) Random items show exact odds and have a guaranteed minimum
  (cosmic: epic, mythic chest: legendary). (5) Passes 39-99 R$, products 9-59 R$, pass premium 149 R$.
- Taking an item off sale: `retired = true` in Config (never delete it, never delete its handler: owners keep
  the effect and late receipts must still pay out). Change an item in Config, add its text in
  `tools/dev/push_shop.py`, run that, then check_prices.py.
- Saving: never bypass DataService's session lock; ProcessReceipt must only return PurchaseGranted after
  a successful save (see drive_receipt.luau).
- Don't break saves: new data fields get defaults in DataService/onPlayerAdded normalisation.
- Keep it small and safe: if a check fails and you can't fix it, don't publish. Commit to a branch
  and report instead.
- Kid-friendly rating (aim: Minimal/Mild label, "Gambling themes: No"): no casino words or imagery
  anywhere players see them: no JACKPOT, CASINO, BET, SLOT, PAYOUT, ROULETTE, WAGER, no chips/dice/slot reels.
  Big rewards are "MEGA FIND", chests not vaults, the wheel is the DAILY WHEEL. Drops never cost currency.
- Tone: kid-friendly, neon pixel style, short ALL-CAPS UI text.

## Size of an update

Small update (pick 2-3): new relics/pets (4-8), a mini-event or weekend boost, a new quest type, a new egg,
balance tweaks, QoL fixes from known bugs, a new nugget skin set, a new trail/skin.
Monthly: a new world (theme, zone art, world mechanic, crate, exclusives, boss) or a new system.

## ROADMAP (update after each run: tick what shipped, add ideas)

- [x] 2026-12-14 Update 1: FROSTFALL event, friends bonus, invite/favorite, multi-spin, auto best
- [x] 2026-12-17 Update 2 (v0.18.0, shipped 18 Dec, Roblox version 62): HOLIDAY GIFT CALENDAR (15 dated presents
      18 Dec - 1 Jan on the EVENT page, catch-up allowed until 7 Jan, 1 Jan = CONFETTI PENGUIN) + SNOW EGG
      (20 flakes, fixed odds: SNOWY SEAL 60 / MITTEN MOUSE 28 / COCOA OTTER 10 / AURORA MOOSE 2). Art: Sheet 15 pending.
- [x] 2026-12-23 v0.21 "UPDATE 5: HANDS ON!": tap mining, weak spots, gold cart, quirky picks, own sounds, fairer shop (33 items -> 20)
- [ ] NEW YEAR (idea) countdown: fireworks on the board on 31 Dec, 2X LUCK weekend,
      new nugget skins (confetti, fireworks), quests that give flakes
- [ ] 2026-12-31 Update 4: BIG (monthly) - new world: an original theme (e.g. a candy factory or a
      deep-sea trench), world mechanic, crate, 2 exclusives, boss
- [ ] 2027-01-07 Update 5: pet trading? (only if safe) or PET ENCHANTS; balance pass with simlong
- [ ] 2027-01-14 Update 6: FROSTFALL finale (ends 19 Jan): last-chance banner, flakes -> gems exchange after it ends
- Idea (from Update 2): when Sheet 15 arrives, also swap the gift-cell art; after 7 Jan turn the calendar
  section into a "SEE YOU NEXT YEAR" card or remove it (Config.GiftCalendar).
- Idea: SNOW EGG x3 button on the event page + add SNOW EGG to the pet-index "where to find" hints;
  a FLAKES quest type ("catch 15 snowflakes") for Update 3.
- Ideas: rebirth milestone cosmetics, weekly leaderboard prizes, daily login streak, boss rush mode,
  achievements page, more Miner Pass seasons (new season every month).

## Menus since v0.20
- Only one menu is open per side. Left: UPGRADES / CARTS / DIG buttons. Right: tabs; a tab lists its menus (`SECTIONS` in `src/client/UI.luau`).
- Every automatic switch lives in the AUTO menu (`AUTO` table in `src/client/Extras7.luau`). Add new ones there, not on other pages.
- "Relics" are called GEAR for players; code and save data still say `relics`.
- Goals: `Config.Goals` + `Config.GoalBoost`. Steps are saved in `data.claimed` as `<stat>_<step>`: never reorder steps.

## Hands-on play since v0.21 (all in Board.luau "HANDS ON", numbers in Config)

- `Config.Tap`: 3 taps on a rock crack a nugget loose; 3 taps on a boss hurt it. The server needs no message for it:
  the normal Hit / Golem events and their budgets apply.
- `Config.WeakSpot`: glowing target on a boss, 12 hits. `Config.Quirks`: 1 drop in 22 is weird (client only).
- `Config.GoldCart`: `Mine.goldCart(serverTime, bestZone)` gives the same cart on both sides, x3 for 9 s every 26 s.
- SERVER PARTY (product `megarush`): x2 coins for the whole server. Time left on a boost is saved (`data.boostLeft`).
- Pacing with an active player: `TAPS=4 MIN=13 bash tools/dev/boardsim/simlong.sh` (should stay under ~20% faster).
