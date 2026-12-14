# Weekly update brief (read this first)

A scheduled task runs every **Thursday evening (US Eastern)** and ships one small, fun update so it is live
for the weekend. Once a month the update is a bigger one (a new world or system). This file is the
standing brief: follow it, then update the ROADMAP section at the bottom.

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
cd tools/dev/srvtest && for d in drive.luau drive_fuzz.luau drive_buy.luau drive_odds.luau drive_refund.luau drive_best.luau drive_u1.luau; do DRIVE=$d python3 build.py && $TOOLS/luau bundle.luau 2>&1 | grep -i "error\|ERR"; done
cd ../uitest && for st in st_new st_end; do UISTATE=$PWD/$st.luau bash uitest.sh | tail -3; done
cd ../boardsim && MIN=130 TO=2400 bash simlong.sh > /tmp/long.txt   # only if balance changed; compare with long17.txt
```

Known harmless output: `fuzz errors 0` (counts as a match for "error"), UI mock errors about
`g.Rotation + 6`, `CanvasPosition nil`, `.Offset of nil`. Anything else is a real failure.
Add a driver for every new server feature (copy drive_u1.luau) and a UI check in uitest.luau.

## Ship

1. Bump `Config.Version`, set `Config.UpdateName` / `Config.UpdateNotes` (the what's-new popup).
2. `rojo build default.project.json -o PlinkoMine.rbxl`, then publish (retry with backoff on "Server is busy"):
   `curl -s -X POST "https://apis.roblox.com/universes/v1/10784550958/places/137946632717686/versions?versionType=Published" -H "x-api-key: proxy-injected" -H "Content-Type: application/octet-stream" --data-binary @PlinkoMine.rbxl`
3. Rename the place for the update: PATCH `https://apis.roblox.com/cloud/v2/universes/10784550958/places/137946632717686?updateMask=displayName,description`
   with a displayName like `[UPDATE N] PlinkoMiner` (never "Plinko Miner" with a space, never the word
   "plinko" in the description: Roblox's filter rejects it).
4. Commit (rebuilt PlinkoMine.rbxl included) and `git push origin HEAD:main`.
5. Report to the user: what shipped, what was tested, and the Gemini prompt for the new art.

## Art

The Gemini key has no image quota, so new art goes through the user:
- Write a new sheet prompt in `art/prompts/gemini_prompts.md` (same style block as the other sheets,
  magenta background, grid, numbered items) and add the sheet + `sheetN_cols` to `art/prompts/sheets.json`.
- Ship with stand-ins: reuse a similar existing image (`Config.Images[new] = Config.Images[new] or Config.Images[old]`)
  or draw simple pixel art with PIL and upload it (`tools/dev/upload/up.sh file.png`, then poll the operation).
- When the user sends the sheet: `python3 tools/dev/slice_sheet.py sheet.png sheetN outdir`, upload, put the
  ids in Config.Images, republish.
- If an image call to Gemini works (quota added), generate the sheet yourself with tools/dev/gemini_gen.py.

## Rules (never break)

- Original content only: no names, characters, art or look of existing games, films or brands.
  Flag anything that looks like a known IP to the user.
- Every Robux random purchase shows full odds, and the shown odds equal the server's odds.
- Nothing costs a currency and pays back the same currency (crates refund a different currency).
- No reward for liking, favoriting or following (Roblox rules). Friend/group rewards are fine.
- Every purchase gives something scaled to the player's progress; nothing can give zero.
- Don't break saves: new data fields get defaults in DataService/onPlayerAdded normalisation.
- Keep it small and safe: if a check fails and you can't fix it, don't publish. Commit to a branch
  and report instead.
- Tone: kid-friendly, neon pixel style, short ALL-CAPS UI text.

## Size of an update

Weekly (pick 2-3): new relics/pets (4-8), a mini-event or weekend boost, a new quest type, a new egg,
balance tweaks, QoL fixes from known bugs, a new nugget skin set, a new trail/skin.
Monthly: a new world (theme, zone art, world mechanic, crate, exclusives, boss) or a new system.

## ROADMAP (update after each run: tick what shipped, add ideas)

- [x] 2026-12-14 Update 1: FROSTFALL event, friends bonus, invite/favorite, multi-spin, auto best
- [ ] 2026-12-17 Update 2: HOLIDAY GIFT CALENDAR (a free present each day until 1 Jan, flakes/gems/crates,
      day 1 Jan = exclusive pet) + SNOW EGG (costs flakes, 4 winter pets)
- [ ] 2026-12-24 Update 3: NEW YEAR countdown: fireworks on the board on 31 Dec, 2X LUCK weekend,
      new nugget skins (confetti, fireworks), quests that give flakes
- [ ] 2026-12-31 Update 4: BIG (monthly) - new world: an original theme (e.g. a candy factory or a
      deep-sea trench), world mechanic, crate, 2 exclusives, boss
- [ ] 2027-01-07 Update 5: pet trading? (only if safe) or PET ENCHANTS; balance pass with simlong
- [ ] 2027-01-14 Update 6: FROSTFALL finale (ends 19 Jan): last-chance banner, flakes -> gems exchange after it ends
- Ideas: rebirth milestone cosmetics, weekly leaderboard prizes, daily login streak, boss rush mode,
  achievements page, more Miner Pass seasons (new season every month).
