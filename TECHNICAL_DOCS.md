# Technical Documentation — Aetherblade Chronicles

## Directory Layout
```text
aetherblade_chronicles/
├── project.godot                     # Godot 4.8 Mobile + WebGL2 config, 7 physics layers
├── export_presets.cfg                # Android (arm64-v8a) & WebGL2 single-threaded presets
├── icon.svg                          # Original SVG app icon
├── resources/data/
│   ├── items.json                    # 5 swords, 3 armors, 3 elemental crests, 2 consumables
│   ├── spells.json                   # 4 unlockable spells (Rank 1–3)
│   ├── quests.json                   # 5 campaign quests
│   └── zones.json                    # 8 connected zone palettes, fog, lighting, music
├── scenes/main/
│   ├── main_menu.tscn                # 3D animated diorama main menu
│   └── game_world.tscn               # Active gameplay orchestrator
├── scripts/
│   ├── autoload/                     # GameData, GameState, SaveManager, AudioManager, GraphicsManager
│   ├── utils/                        # ObjectPool
│   ├── world/                        # ProceduralTextures, ZoneBuilder, WorldProps, BreakableProp, CrackedWall
│   ├── player/                       # PlayerModel, PlayerController
│   ├── camera/                       # SideCamera25D
│   ├── combat/                       # Hitbox3D, VFXManager, SpellProjectile, PickupItem
│   ├── ai/                           # EnemyBase (7-state FSM), BossBase (3 multi-phase bosses)
│   └── ui/                           # MainMenuController, GameWorldController, TouchHUD, MenuOverlay
└── tests/
    ├── test_runner.tscn
    └── test_runner.gd                # Headless CI automated suite
```

## Physics Collision Layers
| Layer | Bit | Name | Purpose |
| :---: | :---: | --- | --- |
| 1 | `1` | `Ground` | Terrain, walls, moving lifts, phase bridges, closed doors |
| 2 | `2` | `Player` | Kael's `CharacterBody3D` |
| 3 | `4` | `Enemies` | Enemies, bosses, destructible urns |
| 4 | `8` | `PlayerHitbox` | Sword & player spell hitboxes |
| 5 | `16` | `EnemyHitbox` | Enemy contact & projectile hitboxes |
| 6 | `32` | `Interactables` | Portals, checkpoints, chests, shrines, grapple anchors, pickups |
| 7 | `64` | `Hazards` | Spikes, pits, lava, poison triggers |

## Reference Design Translation (Observable Mechanics Only)
- **Z-Locked 2.5D Feel:** `axis_lock_linear_z = true` keeps crisp 2D-plane collision accuracy inside a lit 3D world.
- **Snappy Grounding:** High ground deceleration (`54.0`) vs. low air drag (`4.5`), coyote time (`0.11s`), jump buffer (`0.12s`), variable jump hold (`0.22s`).
- **Frame-Synced Combat:** Sword hitboxes open strictly during `0.055s → 0.185s` of the `0.28s` swing animation with hit-stop (`0.032s`) and directional knockback.
- **Dual Damage Model:** Enemies like `HollowKnight` and `Glacier Warden`'s Phase 2 Ice Shield reward combining magic and upgraded dual-factor weapons (`Aetherblade`).
- **Atomic Safe Persistence:** Saves write to `.tmp`, validate JSON + SHA-256 checksum, rotate the prior save to `.bak`, and recover automatically if corrupted.
