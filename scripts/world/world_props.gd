class_name WorldProps
extends RefCounted
## Factory helpers for all interactive 2.5D world props (portals, chests, switches, checkpoints, shrines, etc.).


static func add_checkpoint(parent: Node3D, pos: Vector3, zone_id: String, spawn_id: String, vfx: VFXManager) -> Area3D:
	var a := Area3D.new()
	a.position = Vector3(pos.x, pos.y, 0.0)
	a.collision_layer = 32; a.collision_mask = 2
	var col := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(1.8, 3.0, 2.0); col.shape = bs; col.position.y = 1.2
	a.add_child(col)

	var pillar := MeshInstance3D.new()
	var pm := CylinderMesh.new(); pm.top_radius = 0.28; pm.bottom_radius = 0.48; pm.height = 2.4
	pillar.mesh = pm; pillar.position.y = 1.2
	var mat := ProceduralTextures.get_emissive_material(Color(0.32, 0.85, 0.95), 0.7)
	pillar.material_override = mat
	a.add_child(pillar)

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
				vfx.spawn_ring(pos + Vector3(0, 1.2, 0), Color(0.45, 0.95, 1.0), 2.8, 0.35, true)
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

	var frame := MeshInstance3D.new(); var fm := BoxMesh.new(); fm.size = Vector3(1.5, 2.3, 0.28)
	frame.mesh = fm; frame.position = Vector3(0, 1.15, -0.65)
	frame.material_override = ProceduralTextures.get_emissive_material(Color(1.0, 0.84, 0.42), 0.75)
	a.add_child(frame)

	var lbl := Label3D.new()
	lbl.text = label_text
	lbl.position = Vector3(0, 2.75, -0.2)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 28; lbl.outline_size = 7; lbl.pixel_size = 0.01
	lbl.modulate = Color(1.0, 0.92, 0.62)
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


static func add_portal(parent: Node3D, pos: Vector3, target_zone: String, target_spawn: String, label_text: String) -> Area3D:
	var a := Area3D.new()
	a.position = Vector3(pos.x, pos.y, 0.0)
	a.collision_layer = 32; a.collision_mask = 2
	var col := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(1.8, 3.2, 2.0); col.shape = bs; col.position.y = 1.5
	a.add_child(col)

	var arch := MeshInstance3D.new()
	var tm := TorusMesh.new(); tm.inner_radius = 1.05; tm.outer_radius = 1.32
	arch.mesh = tm; arch.position.y = 1.5
	arch.rotation.x = PI * 0.5
	arch.scale = Vector3(1.0, 1.25, 0.35)
	arch.material_override = ProceduralTextures.get_emissive_material(Color(0.48, 0.86, 1.0), 1.8)
	a.add_child(arch)

	var lbl := Label3D.new()
	lbl.text = label_text
	lbl.position = Vector3(0, 3.3, 0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 34; lbl.outline_size = 8; lbl.pixel_size = 0.011
	lbl.modulate = Color(0.85, 0.95, 1.0)
	a.add_child(lbl)

	var triggered := [false]
	a.body_entered.connect(func(body: Node3D) -> void:
		if triggered[0] or not body.is_in_group("player"):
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

	var box := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(1.15, 0.78, 0.78)
	box.mesh = bm; box.position.y = 0.42
	var opened := GameState.opened_chests.has(chest_id)
	box.material_override = ProceduralTextures.get_simple_material(Color(0.35, 0.25, 0.16) if opened else Color(0.68, 0.48, 0.18), 0.45, 0.35)
	a.add_child(box)

	var trim := MeshInstance3D.new()
	var trm := BoxMesh.new(); trm.size = Vector3(1.22, 0.16, 0.84)
	trim.mesh = trm; trim.position.y = 0.68
	trim.material_override = ProceduralTextures.get_emissive_material(Color(1.0, 0.82, 0.26), 0.3 if opened else 1.4)
	a.add_child(trim)

	a.body_entered.connect(func(body: Node3D) -> void:
		if not body.is_in_group("player") or GameState.opened_chests.has(chest_id):
			return
		GameState.opened_chests.append(chest_id)
		AudioManager.play_sfx("chest")
		trim.material_override = ProceduralTextures.get_emissive_material(Color(0.5, 0.5, 0.5), 0.1)
		if vfx != null:
			vfx.spawn_burst(pos + Vector3(0, 1.0, 0), Color(1.0, 0.85, 0.28), 16, 7.2, 12.0, 1.0)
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
	var orb := MeshInstance3D.new()
	var sm := SphereMesh.new(); sm.radius = 0.42; sm.height = 0.84
	orb.mesh = sm; orb.position.y = 1.65
	orb.material_override = ProceduralTextures.get_emissive_material(col_c, 2.2)
	a.add_child(orb)

	var ped := MeshInstance3D.new()
	var pm := CylinderMesh.new(); pm.top_radius = 0.45; pm.bottom_radius = 0.58; pm.height = 0.9
	ped.mesh = pm; ped.position.y = 0.45
	ped.material_override = ProceduralTextures.get_simple_material(Color(0.32, 0.34, 0.42), 0.5, 0.3)
	a.add_child(ped)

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
	m.material_override = ProceduralTextures.get_ground_material(theme, true)
	body.add_child(m)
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
	var mat := ProceduralTextures.get_emissive_material(Color(0.68, 0.45, 1.0), 1.3, 0.16)
	m.material_override = mat
	body.add_child(m)
	body.collision_layer = 1 if GameState.phase_active else 0

	var update_fn := func(active: bool) -> void:
		if not is_instance_valid(body): return
		body.collision_layer = 1 if active else 0
		m.material_override = ProceduralTextures.get_emissive_material(Color(0.68, 0.45, 1.0), 1.9 if active else 0.5, 0.88 if active else 0.18)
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
	var dm := MeshInstance3D.new(); var dbm := BoxMesh.new(); dbm.size = Vector3(0.9, 4.2, 2.2); dm.mesh = dbm
	dm.material_override = ProceduralTextures.get_simple_material(Color(0.48, 0.34, 0.2), 0.5, 0.65)
	door.add_child(dm)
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
