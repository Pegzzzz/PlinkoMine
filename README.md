# Plinko Miner (v0.2)

A 2D pixel-style Roblox game. Drop balls through a plinko board into a mine. The balls smash ore blocks, and the coins buy better pickaxes, more balls, magic pegs and luck. Dig deeper, rebirth for gems, buy permanent perks, and do it again.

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

## Turning on monetization
Create the Game Passes and Developer Products on the Creator Dashboard, then paste their IDs into `Config.GamePasses` / `Config.Products`. Items with id `0` show as "SOON".

## Testing helpers
In `Config.Studio`: `GrantAllPasses = true` gives you every pass in Studio, and `StartCoins = 1e6` gives you coins in Studio.
