# Pickaxe Drop (formerly Plinko Miner)

A 2D Roblox mining game with animated 3D-rendered art. Drop pickaxes into a triangle of ore rocks. Each ore a pickaxe touches drops a nugget (ores never break), and nuggets fall into 9 big minecarts that multiply them. Corner carts are rare but start higher and grow the most per upgrade. Upgrade MORE ORE! to turn plain rocks into ore, SHINY SNIFFER for fancier ores, and each cart on its own. Bonk the golem guarding each zone to dig deeper (21 zones, from PEBBLE PIT to THE END?), rebirth for gems, buy permanent perks, and do it again. Menus are foldable sections on both sides of the board.

New in v0.10:
- **Worlds**: THE BACKROOMS (unlock at zone 5: x1.5 coins, LIGHTS OUT every 30s for x3 coins in the dark, NOCLIP pickaxes that phase straight through, click THE ENTITY for gems) and BRAINROT BAY (zone 8: x2 coins, CHAOS CARTS shuffle every 20s, brainrot critters rain down and pay coins when clicked). Each has its own backdrop, music and an exclusive crate with world-only relics and nugget skins.
- **Crates**: 9 kinds now (Miner, Golden, Gem, Void, Stardust, 2 world crates, Cosmic and Mythic Vault), a new DIVINE rarity above Secret, and **nugget skins** (gold bars, pizza, cash stacks, tiny duckies, galaxy orbs...) that change how every nugget looks.
- **Fair crate reveal**: one reel per item (what lands is exactly what you get), click anywhere to skip, OPEN AGAIN button. Duplicates upgrade the relic (+40% per star); a duplicate of a maxed relic turns into gems. Quick-open mode and auto-open use a small loot feed instead of a popup.
- **Cleaner right menu**: GROW / LOOT / FREE / SHOP / TOP tabs, and every section says what it does.
- **Playtime gifts** (6 free rewards per session), a one-time **STARTER PACK**, and the store shows exactly what each coin/gem pack gives you right now.
- **Calm music**: all 15 zones rescored as relaxing harp / aquatic / music-box / ocarina loops (tools/make_ambient.py).
- Paid random items (crates) are hidden for players whose region does not allow them (PolicyService), and crate odds are always shown.

New in v0.9:
- **Relic pickaxes**: 16 unique collectible pickaxes (BANANA BONKER, PIZZA PICK, GALAXY BRAIN, SIR QUACKS-A-LOT...) in 6 rarities from COMMON to SECRET. Open MINER crates (coins, luckier in deeper zones), GEM crates or COSMIC crates (store). Equip 3 (5 with the pass) for big coin / golem / gem / luck / XP bonuses. Duplicates add stars (+40% each, max 5). Every relic you own adds +3% coins. Your first equipped relic becomes the look of your falling pickaxes. Spinning reel reveal, server-wide shout for MYTHIC and SECRET finds.
- **Daily quests**: 3 a day, each pays gems + a free gem crate, plus 2 bonus crates for finishing all three.
- **Leaderboards**: RICHEST (lifetime coins), ASCENDED, COLLECTORS (relic score) and PLAY TIME, global, with avatars.
- **Settings** (gear button): music and sound-effect volume, separate switches for ore-hit, drop and coin sounds, small number popups, screen shake, low effects and the relic look. Saved per player.
- Big numbers everywhere are short now ("MISSING 1.6T COINS"), perk levels sit next to the perk name instead of under the button.
- New store items: TRIPLE OPEN, +2 RELIC SLOTS and AUTO OPEN passes; COSMIC CRATE, 5 COSMIC CRATES and 5 GEM CRATES products. Golems drop free gem crates sometimes, and lucky stars have a FREE CRATE event.

New in v0.8:
- **Quality of life**: UPGRADE ALL carts (buys the cheapest cart over and over), AUTO carts, AUTO DIG (digs the moment you can afford the next zone, on by default), AUTO SKILLS (store pass, or free after your first ascension).
- **Lucky stars**: a star flies across the board every minute or two. Click it for a random event: GOLDEN HOUR (coins x3), PICKAXE FRENZY, METEOR SHOWER, GIANT PICKAXE, GEM GOBLIN (catch him!), PINATA (whack it 10 times) or CASH RAIN.
- **4 new upgrades**: GOLEM GRINDER, CRITICAL BONK (x10 nuggets), STAR CATCHER, LUCKY CHARM.
- **3 new ores** (Bubblegumite, Robotium Beep, Infinitite) and **3 new pickaxes** (VOID BREAKER: black hole, CHRONO CHOPPER: echo hits, INFINITY PICK: all powers x3 and coins x2).
- **Store**: 7 game passes and 10 developer products with icons and prices (see below to switch them on).

New in v0.7:
- **Real ores**: fractured rock with metal lodes, crystals and gems set into it. They glint and rattle when hit. The board is 8 rows with wide lanes so every pickaxe can be followed.
- **Bouncing nuggets**: nuggets now bounce down through the ores like plinko balls instead of dropping straight down.
- **A living world for every zone**: 21 3D dioramas in three layers that fill the screen and slide as you aim, with drifting light and weather.
- **Music**: a free library track for each zone (docs/AUDIO.md). Ore hits are pitched by row, so a falling pickaxe plays a little tune. SOUND button or M to mute.
- Fixes: pickaxes no longer get stuck by the walls, banner text no longer leaves a ghost, and the coin counter is no longer hidden under the Roblox buttons.

New in v0.6:
- **Pickaxe powers**: 12 pickaxes. Each one from STONE up adds a power you keep: sturdy, chain lightning, golden nuggets, split, magnet, star drops, nova blasts, zap, rainbow x25 nuggets, twin drops, and OMEGA (doubles every power).
- **Skill loadout**: 8 skills (PICKAXE PARTY, BOOM BOOM, MONEY MADNESS, GOLEM PUNCH, DRILLZILLA, MAGNET MANIA, SLOW-MO, METEOR SHOWER). Equip 4 at a time (more with ORION'S BELT) and use them with keys 1-6.
- **FEVER**: fill the side bars by hitting ores. When they're full, every coin is x3 and the walls go rainbow.
- **Ore-Dex**: collecting each ore earns up to 5 stars, which give a coin bonus and gems.
- **Ascension** (zone 10+): reset rebirths, gems and perks for Stardust. Spend it on 8 Constellations, which are permanent bonuses (HERCULES boosts golem damage).
- **Endgame**: 5 new zones (CANDY CAVERNS to THE END?), 3 new ores, and carts up to level 100 (cosmic at 60, rainbow at 80).
- **Sound**: real recorded sound effects from the free Creator Store library (docs/AUDIO.md). Press M to mute.

Art is modelled and animated by the Blender scripts in `tools/art3d`, packed into `art/sheets/` and listed in `src/shared/Anim.luau` (see docs/UPDATE_GUIDE.md); older stills are in `art/px/` (IDs in `Config.Images`). Sounds and music come from Roblox's free Creator Store library (IDs in `Config.Sounds` and `Config.Music`, see docs/AUDIO.md); our older self-made ones are the fallback.

## Play it in Studio (quickest)
1. Open **PlinkoMine.rbxl** in Roblox Studio.
2. Press **Play**.
3. To test saving: *File → Publish to Roblox*, then *Game Settings → Security → Enable Studio Access to API Services*.

## Live sync while editing (optional, for future updates)
Install [Rojo](https://rojo.space) (the VS Code extension plus the Studio plugin), then run `rojo serve` in this folder and click *Connect* in the Studio plugin.

## Where things live
| File | What it does |
|---|---|
| `src/shared/Config.luau` | **All tuning**: ores, upgrades, skills, perks, prices, pass/product IDs, sounds |
| `src/shared/Mine.luau` | Generates the same mine from a seed on both server and client |
| `src/shared/Stats.luau` | Turns upgrade levels into damage, balls, speed and so on |
| `src/server/Main.server.luau` | Coins, purchases, rebirth, checks every broken block (anti-cheat) |
| `src/server/DataService.luau` | Saving and loading |
| `src/client/Board.luau` | Plinko and mining physics, pixel rendering, particles, screen shake |
| `src/client/UI.luau` | Shop, rebirth, store, skills and drop controls |

## Monetization

All 10 game passes and 13 developer products are created on Roblox and wired into `Config.GamePasses` / `Config.Products` (their ids are in `src/shared/Config.luau`). Prices and icons can be changed on the Creator Dashboard; if you add a new item, create it there and put its id in Config.

## Testing helpers
In `Config.Studio`: `GrantAllPasses = true` gives you every pass in Studio, and `StartCoins = 1e6` gives you coins in Studio.

## v0.11
- Worlds along the whole journey: BLOCKLANDS (z3, TNT blocks), BACKROOMS (z5), PIXEL KINGDOM (z7, ? blocks), BRAINROT BAY (z9), ORBIT STATION (z11, low gravity), SKY OBBY (z13, checkpoints + lava)
- 14 unique zone bosses with signature moves; INDEX tab (zones, bosses, ores, pickaxes, level rewards)
- EXOTIC rarity, 23 weapon relics (katanas, karambits, blasters, ban hammer...), 10 new nugget skins, SHINY variants, relic trail effects
- Crate animation for every open (incl. auto) with rarity effects + HIDE button; bulk open x1/x2/x3/x5/x10
- Lucky wheel, MINER PASS (30-tier seasons), permanent Robux upgrades, store tags
- Upgrade caps grow with zone (no more maxing everything in minutes); fast server-side auto buy
- Ascension milestones (later rebirths start deeper); level milestone rewards
- Soft marimba/bell sound effects; calm music for the 4 new worlds
