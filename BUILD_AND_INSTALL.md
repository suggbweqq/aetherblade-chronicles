# Build & Install Guide — Aetherblade Chronicles

## Current Termux Environment Status
Local APK compilation could **not** be executed directly in this Termux container because **Godot 4.8 Stable**, its **Export Templates**, **JDK 17**, and the **Android SDK** are not installed locally.

## Option A — Automated GitHub Actions APK Build (Recommended)
This repository ships with ready-to-run CI workflows:
- `.github/workflows/build-android.yml` — imports project, executes headless `res://tests/test_runner.tscn` (failing build on any test failure or `SCRIPT ERROR`), exports debug-signed `build/aetherblade_chronicles.apk` (`arm64-v8a`), and uploads it as an artifact.
- `.github/workflows/build-web.yml` — exports single-threaded WebGL2 preview (`build/web/index.html`).

Push to `main` (or run via **Actions → Run workflow**) on GitHub to download the built APK artifact.

## Option B — Local Godot 4.8 CLI Export
```bash
godot --headless --path . --import
godot --headless --path . res://tests/test_runner.tscn
godot --headless --path . --export-debug "Android" build/aetherblade_chronicles.apk
adb install -r build/aetherblade_chronicles.apk
```

## Controls
- **Android Touch:** `<` / `>` move, `JUMP` (tap / hold / double-jump), `HIT` (sword combo), `MAGIC` (cast active spell), `SWAP` (cycle unlocked spells), `POT` (use Sun Elixir), `GEAR` / `MAP` / `II` (menu & pause).
- **Keyboard:** `A/D` or `Left/Right` move, `Space`/`W`/`Up` jump, `J`/`Z` attack, `K`/`X` magic, `L`/`C` cycle spell, `H` potion, `Esc` pause/menu.
