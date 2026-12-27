# Tiny Titans

A creature-growing adventure made by Jay Steenkamp and his sons. Grow small, fight big.

This is the Godot 4 version of the game, built for Android first (iPhone and desktop later).
The original web version lives at jaysteenkamp.com/games/creature-game and is the design blueprint.

## Status: test build (Forest world)
- Pip the Cobra, the Forest world, prey and danger bugs
- Titan Mode from level 30: level-up cards, auto-powers (Spike Orbit, Chain Lightning, Shockwave, Venom Shots), boosts, XP orbs, bug swarms
- Loki boss at level 80 with a charge-and-dizzy pattern
- Test menu buttons to skip to level 30, level 60 or the boss
- FPS counter in the top right

## Project layout
- `scripts/main.gd`: game flow, world, Titan Mode, boss, UI
- `scripts/actor.gd`, `scripts/mob.gd`: creatures and animations
- `scripts/terrain.gd`, `scripts/nature.gd`: ground and the MultiMesh nature scatter
- `assets/`: glTF models (Y up, +Z forward, metres) and textures

## Building
Godot 4.8. Android export uses the prebuilt template (no Gradle). Build: `godot --headless --export-debug "Android" build/TinyTitans-test.apk`.
