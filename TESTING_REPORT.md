# Testing & Known Limitations Report — Aetherblade Chronicles

## Honest Environment Status
Because **Godot 4.8 Stable**, **Export Templates**, **JDK 17**, and **Android SDK** are not installed in this Termux container, runtime Godot engine execution and APK export were **NOT** run locally here. No runtime test or APK build is claimed as passed until executed in Godot 4.8 (locally or via `.github/workflows/build-android.yml`).

## Automated Static Validation (Executed Here)
A Python static validator checked:
- `project.godot`, `export_presets.cfg`, all `.tscn` scene files, and `res://` asset references
- All 4 JSON manifests (`items.json`, `spells.json`, `quests.json`, `zones.json`) for valid syntax and required fields
- All 20 `.gd` scripts for balanced delimiters, valid `class_name` uniqueness, `extends` declarations, and clean references
- Zone portal graph reachability and spawn-point coordinates matching solid terrain

## Automated Godot 4.8 Headless Test Suite (`tests/test_runner.gd`)
Ready to run in CI / Godot 4.8:
1. Manifest integrity (5 weapons, 3 armors, 3 crests, 4 spells, 5 quests, 8 zones, Aetherblade dual factors)
2. XP level-up, attribute point spending, spell rank upgrades, 3-relic Aetherblade forge
3. Atomic save, `.bak` backup rotation, intentional corruption injection & clean recovery
4. `ObjectPool` prewarm / acquire / release lifecycle
5. All 8 zones build cleanly with valid camera bounds & `Z = 0` spawn positions
6. `EnemyBase` physical vs magic resistance & `BossBase` Glacier Warden Phase 2 Ice Shield shatter
7. `PlayerController` jump buffer, attack window, damage & invulnerability-frame double-hit prevention

## Known Limitations (Honest Scope)
- **Procedural Assets:** Character rigs, environments, PBR block textures, and WAV audio are procedurally generated for 100% originality and zero external asset dependencies; bespoke Blender `.glb` art/animations and orchestral music would elevate presentation further.
- **No Local Binary Export:** APK binary generation requires running the included GitHub Actions workflow (`build-android.yml`) or exporting on a machine with Godot 4.8 + JDK 17 + Android SDK.
- **On-Device Playtesting Pending:** Multi-touch feel across diverse screen ratios and sustained frame pacing on low-end Android GPUs should be verified after exporting the APK.
- **Dialogue / NPC Depth:** The campaign delivers full playable progression, shrines, puzzles, quests, and 3 multi-phase bosses, without voiced NPC cutscenes.
