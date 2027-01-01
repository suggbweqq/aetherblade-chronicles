extends Node
## Unified headless automated test runner executed by GitHub Actions CI & local Godot 4.8.

var _passed: int = 0
var _failed: int = 0
var _ran: bool = false


func _process(_delta: float) -> void:
	if _ran:
		return
	_ran = true
	_run_all()
	print("TEST_RUNNER_SUMMARY: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _assert(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("  PASS: %s" % label)
	else:
		_failed += 1
		push_error("  FAIL: %s" % label)


func _run_all() -> void:
	print("=== Aetherblade Chronicles Automated Test Suite ===")
	_test_manifests()
	_test_progression_and_equipment()
	_test_save_and_corruption_recovery()
	_test_object_pool()
	_test_zones_build_cleanly()
	_test_enemy_and_boss_logic()
	_test_player_combat_physics()
	_test_ui_and_touch_controls()
	_test_organic_glb_models()
	_test_pbr_and_postfx_features()


func _test_manifests() -> void:
	_assert(GameData.weapon_order.size() == 5, "5 weapons loaded")
	_assert(GameData.armor_order.size() == 3, "3 armors loaded")
	_assert(GameData.crest_order.size() == 3, "3 crests loaded")
	_assert(GameData.spell_order.size() == 4, "4 spells loaded")
	_assert(GameData.quest_order.size() == 5, "5 quests loaded")
	_assert(GameData.zone_order.size() == 11, "11 zones loaded (8 biomes + 3 village interiors)")
	var ab := GameData.get_weapon("aetherblade")
	_assert(float(ab.get("phys_factor", 0)) == 1.0 and float(ab.get("magic_factor", 0)) == 1.0, "Aetherblade deals dual Phys+Magic")


func _test_progression_and_equipment() -> void:
	GameState.reset_new_game()
	var base_hp := GameState.get_max_health()
	var req := GameState.xp_required_for_level(1)
	GameState.add_xp(req + 5)
	_assert(GameState.level == 2 and GameState.attribute_points == 2, "Level up grants +2 attribute points")
	_assert(GameState.spend_attribute_point("vitality"), "Spend vitality attribute point")
	_assert(GameState.get_max_health() > base_hp + 20.0, "Vitality increases max HP")

	GameState.unlock_spell("arcane_bolt")
	GameState.add_coins(200)
	_assert(GameState.upgrade_spell("arcane_bolt"), "Upgrade Arcane Bolt to Rank 2")
	_assert(int(GameState.spell_ranks.get("arcane_bolt", 0)) == 2, "Arcane Bolt rank persisted")

	GameState.add_relic("relic_forest")
	GameState.add_relic("relic_frost")
	GameState.add_relic("relic_eclipse")
	_assert(GameState.owned_weapons.has("aetherblade"), "3 relics forge the Aetherblade")
	var xp_hi := GameState.compute_monster_xp(5, 40)
	var xp_lo := GameState.compute_monster_xp(1, 40)
	_assert(xp_hi > xp_lo, "RE XP curve rewards higher-level monsters")
	GameState.level = 10
	_assert(GameState.compute_monster_xp(2, 40) == 0, "RE XP curve grants 0 XP for >4 levels lower")
	GameState.level = 1


func _test_save_and_corruption_recovery() -> void:
	var test_path := "user://ci_test_save.json"
	SaveManager.delete_save(test_path)

	GameState.reset_new_game()
	GameState.add_coins(333)
	GameState.grant_weapon("frostfang")
	GameState.unlock_spell("cinder_bomb")
	_assert(SaveManager.save_game(test_path), "Atomic save succeeds")

	# Second save rotates first save into .bak
	GameState.add_coins(100)
	_assert(SaveManager.save_game(test_path), "Second save creates .bak backup")

	# Corrupt primary save file intentionally
	var f := FileAccess.open(test_path, FileAccess.WRITE)
	f.store_string("{corrupt_json!!!")
	f.close()

	GameState.reset_new_game()
	var res := SaveManager.load_game(test_path)
	_assert(bool(res.get("ok", false)) and bool(res.get("recovered_from_backup", false)), "Recovered cleanly from .bak on checksum/JSON corruption")
	_assert(GameState.coins == 358, "Recovered exact backed-up gold balance (25+333)")
	_assert(GameState.owned_weapons.has("frostfang"), "Recovered owned weapon from backup")
	SaveManager.delete_save(test_path)


func _test_object_pool() -> void:
	var holder := Node3D.new()
	add_child(holder)
	var pool := ObjectPool.new()
	holder.add_child(pool)
	pool.configure(holder, func() -> Node3D: return MeshInstance3D.new(), 4, 8)
	_assert(pool.free_count() == 4 and pool.active_count() == 0, "ObjectPool prewarms 4 nodes")
	var a := pool.acquire()
	var b := pool.acquire()
	_assert(pool.active_count() == 2 and pool.free_count() == 2, "ObjectPool acquires cleanly")
	pool.release(a)
	pool.release(b)
	_assert(pool.active_count() == 0 and pool.free_count() == 4, "ObjectPool releases cleanly")
	holder.queue_free()


func _test_zones_build_cleanly() -> void:
	var vfx := VFXManager.new(); add_child(vfx)
	var proj := Node3D.new(); add_child(proj)
	var pick := Node3D.new(); add_child(pick)
	for zid in GameData.zone_order:
		var root := Node3D.new()
		add_child(root)
		var info := ZoneBuilder.build_zone(root, zid, vfx, proj, pick)
		_assert(root.get_child_count() > 5, "Zone '%s' built geometry & props" % zid)
		_assert(info.has("bounds_min") and info.has("bounds_max"), "Zone '%s' returns camera bounds" % zid)
		var sp := ZoneBuilder.get_spawn_pos(zid, "")
		_assert(sp.z == 0.0, "Zone '%s' spawn is on Z=0 plane" % zid)
		# Verify NO spawn point lies inside or too close to ANY zone portal (prevents back-portal ping-pong loop!)
		var portals: Array[Node] = []
		for ch in root.get_children():
			if ch.is_in_group("zone_portal"):
				portals.append(ch)
		var spawns: Dictionary = info.get("spawns", {})
		for sid in spawns.keys():
			var spos: Vector3 = spawns[sid]
			for pt in portals:
				var ppos := (pt as Node3D).position
				var dx := absf(spos.x - ppos.x)
				var dy := absf(spos.y - ppos.y)
				if dy < 3.0:
					_assert(dx >= 2.8, "Zone '%s' spawn '%s' (x=%.1f) clear of portal (x=%.1f)" % [zid, sid, spos.x, ppos.x])
		root.queue_free()
	vfx.queue_free(); proj.queue_free(); pick.queue_free()


func _test_enemy_and_boss_logic() -> void:
	var e := EnemyBase.new()
	e.configure("hollow_knight", 1.0)
	add_child(e)
	var dealt_phys := e.receive_damage({"damage": 20.0, "phys_factor": 1.0, "magic_factor": 0.0, "knockback": Vector3.ZERO})
	var dealt_mag := e.receive_damage({"damage": 20.0, "phys_factor": 0.0, "magic_factor": 1.0, "knockback": Vector3.ZERO})
	_assert(dealt_mag > dealt_phys, "Hollow Knight takes more Magic dmg than Physical dmg")
	e.queue_free()

	var b := BossBase.new()
	b.setup("glacier_warden", Vector3.ZERO)
	add_child(b)
	b.receive_damage({"damage": 140.0, "magic_factor": 1.0})
	_assert(b.phase == 2 and b.shield_active, "Glacier Warden enters Phase 2 and raises Ice Shield")
	b.receive_damage({"damage": 10.0, "magic_factor": 1.0})
	_assert(not b.shield_active, "Magic shatters Glacier Warden Ice Shield")
	b.queue_free()

	# Boss-locked exit portal verification
	GameState.reset_new_game()
	var holder := Node3D.new(); add_child(holder)
	var vfx_t := VFXManager.new(); add_child(vfx_t)
	var sealed_p := WorldProps.add_portal(holder, Vector3(10, 0, 0), "ashen_graveyard", "from_ruins", "Ashen Graveyard", "elderroot_colossus", vfx_t)
	_assert(bool(sealed_p.get_meta("is_sealed", false)), "Exit portal is sealed while boss is alive")
	var bars := sealed_p.get_node_or_null("BossSealBars") as Node3D
	_assert(bars != null and bars.visible, "Seal bars visible while boss is alive")
	GameState.mark_boss_defeated("elderroot_colossus", "sunken_ruins")
	_assert(not bool(sealed_p.get_meta("is_sealed", true)), "Exit portal unlocks immediately when boss is defeated")
	_assert(bars != null and not bars.visible, "Seal bars disappear when boss is defeated")
	holder.queue_free(); vfx_t.queue_free()
	GameState.reset_new_game()


func _test_player_combat_physics() -> void:
	GameState.reset_new_game()
	var p := PlayerController.new()
	add_child(p)
	p.press_jump()
	_assert(p.get("_jump_buffer_timer") > 0.0, "Jump press activates jump buffer")
	p.press_attack()
	_assert(p.get("_attack_timer") > 0.0, "Sword attack starts combo timing window")
	var hp_before := GameState.health
	var taken := p.receive_damage({"damage": 20.0, "knockback": Vector3(-5.0, 3.0, 0.0)})
	_assert(taken == 20.0 and GameState.health < hp_before, "Player receives damage and triggers i-frames")
	var taken_iframe := p.receive_damage({"damage": 20.0, "knockback": Vector3.ZERO})
	_assert(taken_iframe == 0.0, "Invulnerability frames block instant double hit")
	p.queue_free()


func _test_ui_and_touch_controls() -> void:
	for script_path in [
		"res://scripts/ui/main_menu_controller.gd",
		"res://scripts/ui/game_world_controller.gd",
		"res://scripts/ui/menu_overlay.gd",
		"res://scripts/ui/touch_pad_button.gd",
		"res://scripts/ui/touch_hud.gd"
	]:
		var scr: GDScript = load(script_path)
		_assert(scr != null and scr.can_instantiate(), "UI script compiles: %s" % script_path.get_file())

	var p := PlayerController.new()
	add_child(p)
	var hud_scr: GDScript = load("res://scripts/ui/touch_hud.gd")
	var hud := CanvasLayer.new()
	hud.set_script(hud_scr)
	hud.set("player", p)
	add_child(hud)

	for vp_sz in [Vector2(1280, 720), Vector2(2400, 1080)]:
		hud.call("layout_controls", vp_sz)
		var btns: Dictionary = hud.call("get_touch_buttons")
		_assert(btns.size() == 7, "All 7 touch controls exist at %dx%d" % [int(vp_sz.x), int(vp_sz.y)])
		for key in btns.keys():
			var b: Control = btns[key]
			var inside: bool = b != null and b.visible and b.size.x >= 50.0 and b.position.x >= 0.0 and b.position.y >= 0.0 and (b.position.x + b.size.x) <= vp_sz.x and (b.position.y + b.size.y) <= vp_sz.y
			_assert(inside, "Touch control '%s' visible & in-bounds at %dx%d" % [key, int(vp_sz.x), int(vp_sz.y)])

	# Verify button signals actually drive PlayerController
	hud.call("_on_right_down")
	hud.call("_process", 0.016)
	_assert(p.touch_move_x > 0.5, "Right button sets positive touch_move_x")
	hud.call("_on_right_up")
	hud.call("_on_attack_down")
	_assert(p.get("_attack_timer") > 0.0, "HIT button triggers player attack")
	hud.call("_on_jump_down")
	_assert(p.get("_jump_buffer_timer") > 0.0, "JUMP button triggers jump buffer")

	# Custom drag & resize touch layout editor + persistence verification
	hud.call("layout_controls", Vector2(1280, 720))
	var atk_btn: Control = hud.call("get_touch_buttons")["attack"]
	var default_pos := atk_btn.position
	var default_sz := atk_btn.size
	hud.call("enter_edit_mode")
	_assert(bool(hud.call("is_edit_mode")), "Touch HUD enters interactive edit mode")
	hud.call("_select_edit_button", "attack")
	hud.call("_on_edit_size_changed", 1.4)
	hud.call("_apply_drag_position", "attack", Vector2(780, 420))
	_assert(atk_btn.position.distance_to(default_pos) > 50.0, "Custom drag moves HIT button freely")
	_assert(atk_btn.size.x > default_sz.x * 1.25, "Custom resize scales HIT button individually")
	hud.call("exit_edit_mode", false)
	_assert(not bool(hud.call("is_edit_mode")), "Touch HUD exits edit mode cleanly")

	# Persistence round-trip for custom button layout
	var ctl_path := "user://ci_ctl_save.json"
	SaveManager.delete_save(ctl_path)
	SaveManager.save_game(ctl_path)
	GameState.reset_touch_layout()
	SaveManager.load_game(ctl_path)
	_assert(GameState.custom_touch_layout.has("attack"), "Custom touch layout persisted in save file")
	GameState.reset_touch_layout()
	SaveManager.delete_save(ctl_path)

	hud.queue_free()
	p.queue_free()


func _test_organic_glb_models() -> void:
	for glb_name in [
		"hero_torso.glb", "hero_head.glb", "hero_cape.glb", "hero_limb.glb", "hero_boot.glb",
		"npc_villager.glb",
		"enemy_mossling.glb", "enemy_bat.glb", "enemy_charger.glb",
		"enemy_snapper.glb", "enemy_wisp.glb", "enemy_knight.glb",
		"boss_colossus.glb", "boss_glacier.glb", "boss_sovereign.glb",
		"prop_door.glb", "prop_chest.glb", "prop_waystone.glb", "prop_lantern.glb",
		"prop_tree.glb", "prop_pine.glb", "prop_urn.glb",
		"prop_bed.glb", "prop_bookshelf.glb", "prop_table.glb", "prop_fireplace.glb"
	]:
		var inst := ModelLoader.instantiate_glb("res://resources/models/" + glb_name)
		var meshes := ModelLoader.collect_meshes(inst)
		_assert(meshes.size() >= 1, "GLB model loaded with mesh: %s" % glb_name)
		inst.queue_free()


func _test_pbr_and_postfx_features() -> void:
	# 1-5: Displacement map, Clearcoat, AO, HDRI sky, Roughness map
	var gmat := ProceduralTextures.get_ground_material("cave")
	_assert(gmat.heightmap_enabled and gmat.heightmap_texture != null and not gmat.uv1_triplanar, "PBR Displacement heightmap active (no triplanar override)")
	_assert(gmat.clearcoat_enabled and gmat.clearcoat > 0.1, "PBR Clearcoat enabled on wet cave stone")
	_assert(gmat.ao_enabled and gmat.ao_texture != null, "PBR Ambient Occlusion map enabled")
	_assert(gmat.roughness_texture != null, "PBR Roughness map attached")
	var sky_tex := ProceduralTextures.get_hdri_sky_texture("forest", Color(0.1, 0.2, 0.4), Color(0.5, 0.7, 0.8), Color(1.0, 0.9, 0.7))
	_assert(sky_tex != null and sky_tex.get_width() == 256 and sky_tex.get_height() == 128, "HDRI equirectangular sky panorama generated (256x128)")

	# 6: Planar reflection water/ice surface
	var pw := PlanarWater.create_surface(Vector3(8.0, 0.0, 3.0), Color(0.1, 0.5, 0.7, 0.7), Color(0.7, 0.9, 1.0, 0.9))
	_assert(pw is MeshInstance3D and pw.material_override is ShaderMaterial, "PlanarWater Fresnel reflection shader surface valid")
	pw.queue_free()

	# 7-8: Dual-layer particle system & volumetric light shaft planes
	var fx_root := Node3D.new(); add_child(fx_root)
	var prev_preset := GraphicsManager.current_preset
	GraphicsManager.current_preset = GraphicsManager.PRESET_MEDIUM
	WorldDecor.add_ambient_particles(fx_root, Vector3.ZERO, "sanctum")
	_assert(fx_root.get_child_count() == 2, "2-layer biome particle system spawned")
	WorldDecor.add_volumetric_shafts(fx_root, 0.0, 10.0, 8.0, Color(0.8, 0.9, 1.0, 0.14), 3)
	_assert(fx_root.get_child_count() == 5, "3 volumetric god-ray light shafts spawned")
	GraphicsManager.current_preset = prev_preset
	fx_root.queue_free()

	# 9-10: PostFX directional Motion Blur + per-biome Color Grading overlay
	var pfx := PostFXOverlay.new()
	add_child(pfx)
	pfx.apply_biome_grade("castle")
	pfx.trigger_blur_pulse(0.01)
	_assert(pfx.layer == 5 and pfx._mat != null, "PostFXOverlay Motion Blur & Color Grading initialized below HUD")
	pfx.queue_free()

	# Phase Shift bridge visual rails + hint + collision toggle
	var ph_root := Node3D.new(); add_child(ph_root)
	GameState.set_phase_mode(false)
	var ph := WorldProps.add_phase_platform(ph_root, Vector3(0, -0.35, 0), Vector3(6.8, 0.7, 3.6))
	_assert(ph.collision_layer == 0, "Phase platform starts non-solid before Phase Shift")
	GameState.set_phase_mode(true)
	_assert(ph.collision_layer == 1, "Phase platform becomes solid during Phase Shift")
	GameState.set_phase_mode(false)
	ph_root.queue_free()

	# Android performance optimization regression assertions
	var pw_a := PlanarWater.create_surface(Vector3(4, 0, 2), Color.CYAN, Color.WHITE)
	var pw_b := PlanarWater.create_surface(Vector3(6, 0, 2), Color.BLUE, Color.WHITE)
	_assert((pw_a.material_override as ShaderMaterial).shader == (pw_b.material_override as ShaderMaterial).shader, "PlanarWater reuses cached Shader instance")
	pw_a.queue_free(); pw_b.queue_free()
	var tb_a := ProceduralTextures.make_tiled_box_mesh(Vector3(4.0, 2.0, 3.0), 3.2)
	var tb_b := ProceduralTextures.make_tiled_box_mesh(Vector3(4.0, 2.0, 3.0), 3.2)
	_assert(tb_a == tb_b, "make_tiled_box_mesh caches shared ArrayMesh VBOs")
	var vfx_idle := VFXManager.new(); add_child(vfx_idle)
	_assert(not vfx_idle.is_processing(), "VFXManager idle-sleeps when no FX active")
	vfx_idle.spawn_burst(Vector3.ZERO, Color.GOLD, 4)
	_assert(vfx_idle.is_processing(), "VFXManager wakes automatically on spawn_burst")
	vfx_idle.clear_all()
	_assert(not vfx_idle.is_processing(), "VFXManager sleeps again after clear_all")
	vfx_idle.queue_free()
