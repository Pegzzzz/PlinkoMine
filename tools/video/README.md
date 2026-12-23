# The 30-second trailer
Runs the game's real client code on a simulated clock, films it, then edits it to a 128 BPM track. Result: `art/store/video/pickaxe_rain_trailer.mp4`.
1. `film.sh <work> one rain shop picks worlds boss crazy` - films the scenes in `scenes/` (needs TOOLS exported). `one` is random: refilm until the pickaxe lands at frame 112-130.
2. `hero.py` - big Blender renders of pickaxes, eggs, pets and the boss, into `<work>/../hero`.
3. `node film.js <work> <frames dir> [first last step]` - draws the frames. The whole edit is `edit.js`, timed in beats.
4. `python3 sound.py <work> mix.wav` - own music and effects, no licensed sounds (the in-game library sounds may only be used inside Roblox).
5. ffmpeg joins the frames and the sound.
Fonts: Bungee and Press Start 2P (both OFL).
