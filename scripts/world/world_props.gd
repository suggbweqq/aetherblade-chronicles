class_name WorldProps
extends RefCounted
## Factory helpers for sculpted 2.5D world props (runic waystones, arched doors, barrel chests, shrines, etc.).


static func add_checkpoint(parent: Node3D, pos: Vector3, zone_id: String, spawn_id: String, vfx: VFXManager) -> Area3D:
	var a := Area3D.new()
	a.position = Vector3(pos.x, pos.y, 0.0)
	a.collision_layer = 32; a.collision_mask = 2
	var col := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(1.8, 3.0, 2.0); col.shape = bs; col.position.y = 1.2
	a.add_child(col)

	var ws := ModelLoader.instantiate_glb("res://resources/models/prop_waystone.glb")
	ws.position = Vector3(0, 0, -0.55)
	a.add_child(ws)

	# Orbiting glowing rune halo ring around floating crystal
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new(); tm.inner_radius = 0.44; tm.outer_radius = 0.50; tm.rings = 20; tm.ring_segments = 8
	ring.mesh = tm; ring.position = Vector3(0, 1.68, -0.55)
	ring.rotation = Vector3(0.32, 0.0, 0.18)
	ring.material_override = ProceduralTextures.get_emissive_material(Color(0.38, 0.92, 1.0), 2.0, 0.85)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	a.add_child(ring)

	if GraphicsManager.current_preset >= GraphicsManager.PRESET_MEDIUM:
		var lt := OmniLight3D.new()
		lt.position = Vector3(0, 1.8, -0.3)
		lt.light_color = Color(0.38, 0.92, 1.0)
		lt.light_energy = 1.6
		lt.omni_range = 6.5
		a.add_child(lt)

	# Gentle hovering crystal & ring spin
	var tw := ring.create_tween().set_loops()
	tw.tween_property(ring, "rotation:y", TAU, 6.0).as_relative()

	a.body_entered.connect(func(body: Node3D) -> void:
		if body.is_in_group("player"):
			GameState.checkpoint_zone = zone_id
			GameState.checkpoint_spawn = spawn_id
			GameState.checkpoint_pos = pos + Vector3(0, 0.5, 0)
			GameState.has_checkpoint_pos = true
			GameState.restore_full()
			SaveManager.save_game()
			AudioManager.play_sfx("pickup_mana")
			if vfx != null:
				vfx.spawn_ring(pos + Vector3(0, 1.4, 0), Color(0.45, 0.95, 1.0), 2.8, 0.36, true)
			GameState.notify("Waystone Activated — Progress Saved", Color(0.45, 0.96, 1.0))
	)
	parent.add_child(a)
	return a


static func add_door_portal(parent: Node3D, pos: Vector3, target_zone: String, target_spawn: String, label_text: String) -> Area3D:
	var a := Area3D.new()
	a.position = Vector3(pos.x, pos.y, 0.0)
	a.collision_layer = 32; a.collision_mask = 2
	var col := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(2.4, 3.0, 2.0); col.shape = bs; col.position.y = 1.4
	a.add_child(col)

	var door := ModelLoader.instantiate_glb("res://resources/models/prop_door.glb")
	door.position = Vector3(0, 0, -0.50)
	door.scale = Vector3.ONE * 1.12
	a.add_child(door)

	# Mounted wrought-iron wall sconce lantern beside the arched doorway (no floating orphan ball!)
	var bracket := MeshInstance3D.new(); var bbm := BoxMesh.new(); bbm.size = Vector3(0.24, 0.06, 0.08)
	bracket.mesh = bbm; bracket.position = Vector3(1.16, 1.90, -0.54)
	bracket.material_override = ProceduralTextures.get_simple_material(Color(0.18, 0.19, 0.22), 0.4, 0.8)
	a.add_child(bracket)
	var sconce := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.13; sm.height = 0.26
	sconce.mesh = sm; sconce.position = Vector3(1.25, 1.76, -0.50)
	sconce.material_override = ProceduralTextures.get_emissive_material(Color(1.0, 0.80, 0.34), 2.4)
	sconce.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	a.add_child(sconce)
	if GraphicsManager.current_preset >= GraphicsManager.PRESET_MEDIUM:
		var lt := OmniLight3D.new()
		lt.position = Vector3(0.0, 2.0, -0.20)
		lt.light_color = Color(1.0, 0.78, 0.38)
		lt.light_energy = 1.25
		lt.omni_range = 5.2
		a.add_child(lt)

	var lbl := Label3D.new()
	lbl.text = label_text
	lbl.position = Vector3(0, 3.25, -0.3)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 26; lbl.outline_size = 7; lbl.pixel_size = 0.0095
	lbl.modulate = Color(1.0, 0.92, 0.65)
	a.add_child(lbl)

	a.set_meta("target_zone", target_zone)
	a.set_meta("target_spawn", target_spawn)
	a.set_script(load("res://scripts/world/door_portal_trigger.gd"))
	parent.add_child(a)
	return a


static func add_npc(parent: Node3D, pos: Vector3, p_name: String, color: Color, lines: Array[String], cb: Callable = Callable()) -> NpcActor:
	var npc := NpcActor.new()
	npc.position = Vector3(pos.x, pos.y, -0.5)
	npc.setup(p_name, color, lines, cb)
	parent.add_child(npc)
	return npc


static func add_portal(parent: Node3D, pos: Vector3, target_zone: String, target_spawn: String, label_text: String, required_boss_id: String = "", vfx: VFXManager = null) -> Area3D:
	var a := Area3D.new()
	a.add_to_group("zone_portal")
	a.position = Vector3(pos.x, pos.y, 0.0)
	a.collision_layer = 32; a.collision_mask = 2
	var col := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(1.8, 3.2, 2.0); col.shape = bs; col.position.y = 1.5
	a.add_child(col)

	var is_sealed := required_boss_id != "" and not GameState.defeated_bosses.has(required_boss_id)
	a.set_meta("required_boss_id", required_boss_id)
	a.set_meta("is_sealed", is_sealed)

	var cyan_arch := Color(0.42, 0.88, 1.0)
	var cyan_core := Color(0.28, 0.72, 1.0)
	var seal_arch := Color(0.96, 0.22, 0.26)
	var seal_core := Color(0.72, 0.12, 0.18)

	var arch := MeshInstance3D.new()
	var tm := TorusMesh.new(); tm.inner_radius = 1.02; tm.outer_radius = 1.24
	arch.mesh = tm; arch.position.y = 1.62
	arch.rotation.x = PI * 0.5
	# After rotation.x=PI/2, local Y -> world Z (depth), local Z -> world -Y (height)!
	arch.scale = Vector3(1.0, 0.35, 1.24)
	arch.material_override = ProceduralTextures.get_emissive_material(seal_arch if is_sealed else cyan_arch, 2.3)
	a.add_child(arch)

	# Carved stone pillars framing the dimensional gateway
	var st_mat := ProceduralTextures.get_ground_material("ruins", false)
	for sx in [-1.52, 1.52]:
		var pil := MeshInstance3D.new(); var pm := BoxMesh.new(); pm.size = Vector3(0.46, 3.1, 0.62)
		pil.mesh = pm; pil.position = Vector3(sx, 1.55, -0.15); pil.material_override = st_mat; a.add_child(pil)
	var base := MeshInstance3D.new(); var bbm := BoxMesh.new(); bbm.size = Vector3(3.6, 0.22, 1.1)
	base.mesh = bbm; base.position = Vector3(0, 0.11, -0.1); base.material_override = st_mat; a.add_child(base)

	var core := MeshInstance3D.new()
	var qm := CylinderMesh.new(); qm.top_radius = 1.02; qm.bottom_radius = 1.02; qm.height = 0.08
	core.mesh = qm; core.position.y = 1.62; core.rotation.x = PI * 0.5; core.scale = Vector3(1.0, 1.0, 1.22)
	core.material_override = ProceduralTextures.get_emissive_material(seal_core if is_sealed else cyan_core, 1.6, 0.58 if is_sealed else 0.42)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	a.add_child(core)

	# Crossed iron-gold seal bars while locked by an active boss
	var seal_group := Node3D.new()
	seal_group.name = "BossSealBars"
	seal_group.visible = is_sealed
	var bar_mat := ProceduralTextures.get_simple_material(Color(0.24, 0.18, 0.20), 0.35, 0.85)
	for ang in [-0.62, 0.62]:
		var sb := MeshInstance3D.new(); var sbm := BoxMesh.new(); sbm.size = Vector3(2.45, 0.16, 0.14)
		sb.mesh = sbm; sb.position = Vector3(0, 1.62, 0.12); sb.rotation.z = ang; sb.material_override = bar_mat
		seal_group.add_child(sb)
	var lock_gem := MeshInstance3D.new(); var lgm := BoxMesh.new(); lgm.size = Vector3(0.42, 0.42, 0.18)
	lock_gem.mesh = lgm; lock_gem.position = Vector3(0, 1.62, 0.18); lock_gem.rotation.z = PI * 0.25
	lock_gem.material_override = ProceduralTextures.get_emissive_material(Color(1.0, 0.34, 0.24), 2.2)
	seal_group.add_child(lock_gem)
	a.add_child(seal_group)

	# Physical solid barrier right behind the seal so player can't walk/jump behind a locked boss portal
	var seal_wall := StaticBody3D.new()
	seal_wall.collision_layer = 1 if is_sealed else 0
	seal_wall.collision_mask = 0
	var sw_col := CollisionShape3D.new(); var sw_bs := BoxShape3D.new(); sw_bs.size = Vector3(0.6, 12.0, 3.0)
	sw_col.shape = sw_bs; sw_col.position = Vector3(0.85, 5.5, 0.0)
	seal_wall.add_child(sw_col)
	a.add_child(seal_wall)

	var lbl := Label3D.new()
	lbl.text = ("%s\n[Defeat Boss]" % label_text) if is_sealed else label_text
	lbl.position = Vector3(0, 3.55 if is_sealed else 3.35, 0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 30; lbl.outline_size = 8; lbl.pixel_size = 0.011
	lbl.modulate = Color(1.0, 0.56, 0.50) if is_sealed else Color(0.85, 0.96, 1.0)
	a.add_child(lbl)

	if required_boss_id != "":
		var unlock_fn := func(defeated_id: String) -> void:
			if defeated_id != required_boss_id or not is_instance_valid(a):
				return
			a.set_meta("is_sealed", false)
			seal_group.visible = false
			seal_wall.collision_layer = 0
			arch.material_override = ProceduralTextures.get_emissive_material(cyan_arch, 2.4)
			core.material_override = ProceduralTextures.get_emissive_material(cyan_core, 1.8, 0.44)
			lbl.text = label_text
			lbl.position.y = 3.35
			lbl.modulate = Color(0.85, 0.96, 1.0)
			if vfx != null:
				vfx.spawn_ring(pos + Vector3(0, 1.62, 0.2), cyan_arch, 4.2, 0.45, true)
			GameState.notify("Portal Unlocked — Proceed to %s!" % label_text, Color(0.45, 0.96, 1.0))
		GameState.boss_defeated_event.connect(unlock_fn)
		a.tree_exiting.connect(func() -> void:
			if GameState.boss_defeated_event.is_connected(unlock_fn):
				GameState.boss_defeated_event.disconnect(unlock_fn)
		)

	var triggered := [false]
	var last_warn_ms := [0]
	a.body_entered.connect(func(body: Node3D) -> void:
		if triggered[0] or not body.is_in_group("player"):
			return
		if GameState.has_meta("portal_lock_until") and Time.get_ticks_msec() < int(GameState.get_meta("portal_lock_until")):
			return
		if bool(a.get_meta("is_sealed", false)):
			var now := Time.get_ticks_msec()
			if now - last_warn_ms[0] > 1400:
				last_warn_ms[0] = now
				AudioManager.play_sfx("ui_click")
				GameState.notify("Defeat the boss first to unlock %s!" % label_text, Color(1.0, 0.46, 0.42))
			return
		triggered[0] = true
		AudioManager.play_sfx("phase")
		GameState.zone_transition_requested.emit(target_zone, target_spawn)
	)
	parent.add_child(a)
	return a


static func add_chest(parent: Node3D, pos: Vector3, chest_id: String, reward: Dictionary, vfx: VFXManager) -> Area3D:
	var a := Area3D.new()
	a.position = Vector3(pos.x, pos.y, 0.0)
	a.collision_layer = 32; a.collision_mask = 2
	var col := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(1.5, 1.4, 1.8); col.shape = bs; col.position.y = 0.6
	a.add_child(col)

	var chest := ModelLoader.instantiate_glb("res://resources/models/prop_chest.glb")
	chest.position = Vector3(0, 0, -0.15)
	chest.scale = Vector3.ONE * 1.12
	var mats := ModelLoader.make_unique_materials(chest)
	var opened := GameState.opened_chests.has(chest_id)
	if opened and mats.size() >= 1:
		mats[0].albedo_color = Color(0.55, 0.52, 0.50)
	a.add_child(chest)

	# Subtle golden gleam halo on unopened chests
	var glow := MeshInstance3D.new(); var gs := SphereMesh.new(); gs.radius = 0.16; gs.height = 0.32
	glow.mesh = gs; glow.position = Vector3(0, 0.52, 0.30)
	glow.material_override = ProceduralTextures.get_emissive_material(Color(1.0, 0.86, 0.32), 2.0, 0.72)
	glow.visible = not opened
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	a.add_child(glow)

	a.body_entered.connect(func(body: Node3D) -> void:
		if not body.is_in_group("player") or GameState.opened_chests.has(chest_id):
			return
		GameState.opened_chests.append(chest_id)
		AudioManager.play_sfx("chest")
		glow.visible = false
		if mats.size() >= 1:
			mats[0].albedo_color = Color(0.55, 0.52, 0.50)
		if vfx != null:
			vfx.spawn_burst(pos + Vector3(0, 1.0, 0), Color(1.0, 0.85, 0.28), 18, 7.2, 12.0, 1.15)
		var kind := str(reward.get("kind", "coins"))
		if kind == "coins":
			var amt := int(reward.get("amount", 60))
			GameState.add_coins(amt)
			GameState.notify("Chest: +%d Gold!" % amt, Color(1.0, 0.85, 0.3))
		elif kind == "weapon":
			GameState.grant_weapon(str(reward.get("id", "gale_blade")))
		elif kind == "armor":
			GameState.grant_armor(str(reward.get("id", "steel_plate")))
		elif kind == "crest":
			GameState.grant_crest(str(reward.get("id", "ember_crest")))
		elif kind == "potion":
			GameState.potions = mini(5, GameState.potions + 2)
			GameState.stats_changed.emit()
			GameState.notify("Chest: +2 Sun Elixirs!", Color(1.0, 0.52, 0.6))
		SaveManager.save_game()
	)
	parent.add_child(a)
	return a


static func add_spell_shrine(parent: Node3D, pos: Vector3, spell_id: String, vfx: VFXManager) -> Area3D:
	var a := Area3D.new()
	a.position = Vector3(pos.x, pos.y, 0.0)
	a.collision_layer = 32; a.collision_mask = 2
	var col := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(1.8, 2.5, 2.0); col.shape = bs; col.position.y = 1.2
	a.add_child(col)

	var s := GameData.get_spell(spell_id)
	var col_c := GameData.parse_color(str(s.get("color", "#4fc3f7")))
	var ws := ModelLoader.instantiate_glb("res://resources/models/prop_waystone.glb")
	ws.scale = Vector3(0.85, 0.72, 0.85)
	a.add_child(ws)

	var orb := MeshInstance3D.new()
	var sm := SphereMesh.new(); sm.radius = 0.34; sm.height = 0.68
	orb.mesh = sm; orb.position.y = 1.72
	orb.material_override = ProceduralTextures.get_emissive_material(col_c, 2.6)
	a.add_child(orb)

	var sring := MeshInstance3D.new()
	var stm := TorusMesh.new(); stm.inner_radius = 0.50; stm.outer_radius = 0.57
	sring.mesh = stm; sring.position.y = 1.72; sring.rotation = Vector3(0.4, 0.0, 0.25)
	sring.material_override = ProceduralTextures.get_emissive_material(col_c, 2.2)
	a.add_child(sring)
	var stw := sring.create_tween().set_loops()
	stw.tween_property(sring, "rotation:y", TAU, 3.8).as_relative()
	if GraphicsManager.current_preset >= GraphicsManager.PRESET_MEDIUM:
		var slt := OmniLight3D.new(); slt.position = Vector3(0, 1.85, 0.45); slt.light_color = col_c; slt.light_energy = 1.8; slt.omni_range = 7.5
		a.add_child(slt)

	var lbl := Label3D.new()
	lbl.text = str(s.get("name", spell_id))
	lbl.position = Vector3(0, 2.55, 0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 32; lbl.outline_size = 8; lbl.pixel_size = 0.011
	lbl.modulate = col_c
	a.add_child(lbl)

	if GameState.unlocked_spells.has(spell_id):
		orb.visible = false
		lbl.visible = false

	a.body_entered.connect(func(body: Node3D) -> void:
		if not body.is_in_group("player") or GameState.unlocked_spells.has(spell_id):
			return
		GameState.unlock_spell(spell_id)
		orb.visible = false
		lbl.visible = false
		if spell_id == "arcane_bolt":
			GameState.complete_quest("q_awakening", "q_elderroot")
		elif spell_id == "zephyr_grasp":
			GameState.complete_quest("q_graveyard", "q_glacier")
		if vfx != null:
			vfx.spawn_ring(pos + Vector3(0, 1.6, 0), col_c, 3.8, 0.42, true)
		SaveManager.save_game()
	)
	parent.add_child(a)
	return a


static func add_hazard(parent: Node3D, pos: Vector3, size: Vector3, color: Color = Color(0.9, 0.22, 0.16), damage: float = 12.0) -> Area3D:
	var a := Area3D.new()
	a.position = Vector3(pos.x, pos.y, 0.0)
	a.collision_layer = 64; a.collision_mask = 2
	var col := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = size; col.shape = bs
	a.add_child(col)
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = size
	m.mesh = bm
	m.material_override = ProceduralTextures.get_emissive_material(color, 1.5, 0.92)
	a.add_child(m)
	a.body_entered.connect(func(body: Node3D) -> void:
		if body.is_in_group("player") and body.has_method("reset_to_safe_ground"):
			body.call("reset_to_safe_ground", damage)
	)
	parent.add_child(a)
	return a


static func add_moving_platform(parent: Node3D, start_pos: Vector3, end_pos: Vector3, size: Vector3, theme: String, speed: float = 0.6) -> AnimatableBody3D:
	var body := AnimatableBody3D.new()
	body.collision_layer = 1; body.collision_mask = 0
	body.position = Vector3(start_pos.x, start_pos.y, 0.0)
	var col := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = size; col.shape = bs
	body.add_child(col)
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = size; m.mesh = bm
	m.material_override = ProceduralTextures.get_ground_material(theme, false)
	body.add_child(m)
	var cap := MeshInstance3D.new()
	var cbm := BoxMesh.new(); cbm.size = Vector3(size.x + 0.14, 0.20, size.z + 0.16); cap.mesh = cbm
	cap.position.y = size.y * 0.5 - 0.06
	cap.material_override = ProceduralTextures.get_cap_material(theme)
	body.add_child(cap)
	parent.add_child(body)

	var t := body.create_tween().set_loops().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	var dur := maxf(1.2, start_pos.distance_to(end_pos) / maxf(0.4, speed * 4.0))
	t.tween_property(body, "position", Vector3(end_pos.x, end_pos.y, 0.0), dur).set_trans(Tween.TRANS_SINE)
	t.tween_property(body, "position", Vector3(start_pos.x, start_pos.y, 0.0), dur).set_trans(Tween.TRANS_SINE)
	return body


static func add_phase_platform(parent: Node3D, pos: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = Vector3(pos.x, pos.y, 0.0)
	var col := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = size; col.shape = bs
	body.add_child(col)
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = size; m.mesh = bm
	m.material_override = ProceduralTextures.get_emissive_material(Color(0.58, 0.38, 0.98), 0.75, 0.16)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(m)

	# Glowing runic frame rails so players immediately recognize it as a Phase Shift bridge (not a broken pink slab!)
	var edge_col := Color(0.76, 0.54, 1.0)
	var edge_mat_off := ProceduralTextures.get_emissive_material(edge_col, 1.35, 0.62)
	var edge_mat_on := ProceduralTextures.get_emissive_material(edge_col, 1.9, 0.95)
	var init_active := GameState.phase_active
	var edge_meshes: Array[MeshInstance3D] = []
	for sy in [-size.y * 0.5 + 0.04, size.y * 0.5 - 0.04]:
		for sz in [-size.z * 0.5 + 0.05, size.z * 0.5 - 0.05]:
			var rail := MeshInstance3D.new(); var rbm := BoxMesh.new(); rbm.size = Vector3(size.x, 0.08, 0.08)
			rail.mesh = rbm; rail.position = Vector3(0.0, sy, sz)
			rail.material_override = edge_mat_on if init_active else edge_mat_off
			rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			body.add_child(rail); edge_meshes.append(rail)
	for sx in [-size.x * 0.5 + 0.04, size.x * 0.5 - 0.04]:
		var end_r := MeshInstance3D.new(); var ebm := BoxMesh.new(); ebm.size = Vector3(0.08, size.y, 0.08)
		end_r.mesh = ebm; end_r.position = Vector3(sx, 0.0, size.z * 0.5 - 0.05)
		end_r.material_override = edge_mat_on if init_active else edge_mat_off
		end_r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(end_r); edge_meshes.append(end_r)

	var hint := Label3D.new()
	hint.text = "[Phase Shift]"
	hint.position = Vector3(0.0, size.y * 0.5 + 0.42, 0.0)
	hint.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	hint.font_size = 24; hint.outline_size = 6; hint.pixel_size = 0.009
	hint.modulate = Color(0.84, 0.68, 1.0, 0.85)
	body.add_child(hint)

	body.collision_layer = 1 if init_active else 0
	hint.visible = not init_active

	var update_fn := func(active: bool) -> void:
		if not is_instance_valid(body): return
		body.collision_layer = 1 if active else 0
		m.material_override = ProceduralTextures.get_emissive_material(Color(0.58, 0.38, 0.98), 1.55 if active else 0.75, 0.88 if active else 0.16)
		for em in edge_meshes:
			em.material_override = edge_mat_on if active else edge_mat_off
		hint.visible = not active
	GameState.phase_mode_changed.connect(update_fn)
	body.tree_exiting.connect(func() -> void:
		if GameState.phase_mode_changed.is_connected(update_fn):
			GameState.phase_mode_changed.disconnect(update_fn)
	)
	parent.add_child(body)
	return body


static func add_grapple_anchor(parent: Node3D, pos: Vector3) -> Area3D:
	var a := Area3D.new()
	a.add_to_group("grapple_anchor")
	a.position = Vector3(pos.x, pos.y, 0.0)
	a.collision_layer = 32; a.collision_mask = 0
	var col := CollisionShape3D.new(); var sph := SphereShape3D.new(); sph.radius = 0.72; col.shape = sph
	a.add_child(col)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new(); tm.inner_radius = 0.34; tm.outer_radius = 0.48
	ring.mesh = tm; ring.rotation.x = PI * 0.5
	ring.material_override = ProceduralTextures.get_emissive_material(Color(0.42, 0.96, 0.72), 2.0)
	a.add_child(ring)
	parent.add_child(a)
	return a


static func add_locked_door_with_switch(parent: Node3D, door_pos: Vector3, switch_pos: Vector3, door_id: String, vfx: VFXManager) -> void:
	if GameState.unlocked_doors.has(door_id):
		return
	var door := StaticBody3D.new()
	door.collision_layer = 1; door.collision_mask = 0
	door.position = Vector3(door_pos.x, door_pos.y, 0.0)
	var dcol := CollisionShape3D.new(); var dbs := BoxShape3D.new(); dbs.size = Vector3(0.9, 4.2, 2.2); dcol.shape = dbs
	door.add_child(dcol)
	# Heavy iron-barred portcullis gate
	var iron_m := ProceduralTextures.get_simple_material(Color(0.22, 0.23, 0.28), 0.38, 0.82)
	var st_m := ProceduralTextures.get_ground_material("ruins", false)
	var lintel := MeshInstance3D.new(); var lbm := BoxMesh.new(); lbm.size = Vector3(1.38, 0.50, 3.05)
	lintel.mesh = lbm; lintel.position.y = 2.05; lintel.material_override = st_m; door.add_child(lintel)
	for pz in [-1.30, 1.30]:
		var pil := MeshInstance3D.new(); var pbm := BoxMesh.new(); pbm.size = Vector3(1.22, 4.3, 0.48)
		pil.mesh = pbm; pil.position = Vector3(0, 0, pz); pil.material_override = st_m; door.add_child(pil)
	for bz in [-0.75, -0.25, 0.25, 0.75]:
		var bar := MeshInstance3D.new(); var bcm := CylinderMesh.new(); bcm.top_radius = 0.09; bcm.bottom_radius = 0.09; bcm.height = 4.1
		bar.mesh = bcm; bar.position = Vector3(0, 0, bz); bar.material_override = iron_m; door.add_child(bar)
	for by in [-1.0, 0.0, 1.0]:
		var cross := MeshInstance3D.new(); var cbm := BoxMesh.new(); cbm.size = Vector3(0.28, 0.16, 2.15)
		cross.mesh = cbm; cross.position.y = by; cross.material_override = iron_m; door.add_child(cross)
	parent.add_child(door)

	var sw := Area3D.new()
	sw.position = Vector3(switch_pos.x, switch_pos.y, 0.0)
	sw.collision_layer = 32; sw.collision_mask = 2
	var scol := CollisionShape3D.new(); var sbs := BoxShape3D.new(); sbs.size = Vector3(1.4, 0.6, 1.8); scol.shape = sbs
	sw.add_child(scol)
	var sm := MeshInstance3D.new(); var sbm := BoxMesh.new(); sbm.size = Vector3(1.2, 0.24, 1.2); sm.mesh = sbm
	sm.material_override = ProceduralTextures.get_emissive_material(Color(1.0, 0.72, 0.25), 1.5)
	sw.add_child(sm)
	sw.body_entered.connect(func(body: Node3D) -> void:
		if not body.is_in_group("player") or GameState.unlocked_doors.has(door_id):
			return
		GameState.unlocked_doors.append(door_id)
		AudioManager.play_sfx("door")
		if vfx != null:
			vfx.spawn_burst(door_pos, Color(0.95, 0.8, 0.4), 14, 6.0, 12.0, 1.0)
		GameState.notify("Gate Unlocked!", Color(1.0, 0.85, 0.35))
		door.queue_free()
		sm.material_override = ProceduralTextures.get_emissive_material(Color(0.4, 0.95, 0.6), 1.4)
		SaveManager.save_game()
	)
	parent.add_child(sw)


static func add_cracked_wall(parent: Node3D, pos: Vector3, wall_id: String, size: Vector3, vfx: VFXManager) -> StaticBody3D:
	if GameState.broken_walls.has(wall_id):
		return null
	var wall := CrackedWall.new()
	wall.position = Vector3(pos.x, pos.y, 0.0)
	wall.setup(wall_id, size, vfx)
	parent.add_child(wall)
	return wall


static func add_breakable_urn(parent: Node3D, pos: Vector3, vfx: VFXManager, pickups_parent: Node3D) -> StaticBody3D:
	var urn := BreakableProp.new()
	urn.vfx = vfx
	urn.pickups_parent = pickups_parent
	parent.add_child(urn)
	urn.global_position = Vector3(pos.x, pos.y, 0.0)
	return urn
