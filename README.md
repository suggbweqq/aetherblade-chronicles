# Aetherblade Chronicles

Original **true 2.5D fantasy action-adventure** built with **Godot 4.8 Stable** (GDScript, Mobile renderer, Android primary target).

Inspired by observable side-view 2.5D action-adventure mechanics (responsive platforming, frame-synced sword combat, magic shrines, multi-phase bosses, connected exploration) with **100% original code, lore, characters, procedural 3D rigs, procedural PBR textures, procedural audio, and level layouts**.

## Features Implemented
- **True 2.5D Locked-Z Architecture (`CharacterBody3D`, `Z = 0`):** Crisp run accel/decel, coyote time (`0.11s`), jump buffering (`0.12s`), variable-height jump (`0.22s`), spinning double jump, air control, safe-ground hazard recovery.
- **Melee Combat:** Articulated 3D hero (`Kael`) with bone-attached weapon pivot, 3-hit/air sword combo synced to active hitbox windows, hit-stop micro-freeze, swept slash trail, knockback, i-frames (`0.85s`), floating damage popups, and **5 sword tiers** (including the dual Physical+Arcane **Aetherblade**).
- **Magic & Elemental Crests:** **4 unlockable spells** (`Arcane Bolt`, `Cinder Bomb`, `Zephyr Grasp` grapple pull, `Phase Shift` veil toggle) with Rank 1–3 upgrades, plus **3 Elemental Crests** (Ember burn DoT, Frost slow/armor, Void lifesteal) with orbiting 3D wisps.
- **Extensible Enemy AI & 3 Multi-Phase Bosses:** 7-state FSM (`IDLE/PATROL/DETECT/CHASE/ATTACK/HURT/DEAD`) with **6 archetypes** (`Mossling`, `GloomBat`, `HornCharger`, `BrambleSnap`, `WispCaster`, `HollowKnight`) and **3 bosses** (`Elderroot Colossus`, `Glacier Warden` with shatterable Ice Shield, `Eclipse Sovereign` 3-phase hovering boss).
- **8 Connected Biomes:** `Sunvale Forest`, `Whispering Caves`, `Sunken Ruins`, `Ashen Graveyard`, `Frostpeak Pass`, `Frost Citadel`, `Eclipse Keep`, and `Aether Sanctum` — featuring moving platforms, grapple anchors, Phase Shift bridges, cracked secret walls, locked switch doors, Waystone checkpoints, chests, urns, and parallax 3D vistas.
- **Procedural Audio & Adaptive Graphics:** Runtime-synthesized WAV SFX (23 sounds), 6 mood music loops, ambient loops, Low/Medium/High Android presets, and object-pooled VFX.
- **Versioned Atomic Save System:** SHA-256 checksum validation, `.tmp` → verify → `.bak` backup rotation, automatic corruption recovery, auto-save on Android pause.
- **Multi-Touch Android HUD & Tabbed Menu:** Adjustable touch scale/opacity, safe-area padding, `STATS`, `GEAR`, `MAGIC`, `MAP`, `QUESTS`, `SETTINGS`.

## Docs
- [BUILD_AND_INSTALL.md](BUILD_AND_INSTALL.md)
- [TECHNICAL_DOCS.md](TECHNICAL_DOCS.md)
- [TESTING_REPORT.md](TESTING_REPORT.md)
