# Dev tools (test harnesses, upload scripts)

## Keys (local sessions)

Copy `.env.example` (repo root) to `.env` and fill in `ROBLOX_API_KEY` and `GEMINI_API_KEY`.
`.env` is git-ignored: never commit it. Env vars of the same name win over `.env`.
Inside a Claude cloud session nothing is needed: the proxy adds the keys (the scripts send the placeholder `proxy-injected`).
The Roblox key needs Assets read/write and Place publishing for universe 10784550958.

Not shipped in the game. Need the `luau` CLI (set `TOOLS=` to its folder, default `~/plinko-tools`).

- `srvtest/`: runs the server script against a Roblox mock. `python3 build.py && luau bundle.luau`
- `boardsim/`: headless board and pacing sims. `MIN=60 bash simlong.sh`; `run_world.luau` per themed zone. `long11.txt` = last pacing run (v0.11).
- `upload/`: Roblox Open Cloud uploads (`up.sh image.png`, `upaudio.sh file.ogg name`).
- `publish.sh`: rojo build + publish to the live place.
- `gemini_gen.py`: Gemini image generation (`model out.png "prompt" [aspect]`). Needs billing on the key: the free tier allows 0 images.

## Fresh container quick start

`bash tools/dev/setup_tools.sh` installs rojo + luau into `~/plinko-tools`. Then see `docs/WEEKLY_UPDATE.md`
for the full check / publish routine (srvtest drivers, `uitest/uitest.sh`, `boardsim/simlong.sh`).
