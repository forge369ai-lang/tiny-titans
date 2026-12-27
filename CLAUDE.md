# Tiny Titans (Godot) notes for Claude

- Owner: Jay Steenkamp (writes as Jay). Plain language, no em dashes in anything written for him.
- Engine: Godot 4.8, Mobile renderer with OpenGL fallback, landscape. Most UI is built in code in scripts/main.gd.
- Assets come from ChatGPT: glTF, Y up, +Z forward, metres; materials Body, Belly, Eyes, Iris, Mouth; clips idle, move, attack, hurt, death, eat, happy, jump (+ extras).
- Creature length = size * BODY (1.9). Pip is sized by height (fit 0.3) because he's coiled.
- Game numbers mirror the web version (coffee-site repo, previews/jay-steenkamp/games): levels 1-80, Titan Mode from 30, TITAN_XP 0.06.
- Local checks: run under xvfb with `--rendering-driver opengl3 -- --autotest` (saves /tmp/tt_*.png). FPS there is software rendering, not phone speed.
- Android export needs editor settings pointing at an SDK with build-tools/36.1.0 and platforms/android-36; the debug keystore is not in the repo.
