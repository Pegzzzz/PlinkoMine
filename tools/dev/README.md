# Dev tools (test harnesses, upload scripts)

Not shipped in the game. Need the `luau` CLI (set `TOOLS=` to its folder, default `~/plinko-tools`).

- `srvtest/`: runs the server script against a Roblox mock. `python3 build.py && luau bundle.luau`
- `boardsim/`: headless board and pacing sims. `MIN=60 bash simlong.sh`; `run_world.luau` per themed zone. `long11.txt` = last pacing run (v0.11).
- `upload/`: Roblox Open Cloud uploads (`up.sh image.png`, `upaudio.sh file.ogg name`). They send `x-api-key: proxy-injected`; outside a proxied session, supply your own key handling. Never commit keys.
- `gemini_gen.py`: Gemini image generation (`model out.png "prompt" [aspect]`). Needs billing on the key: the free tier allows 0 images.
