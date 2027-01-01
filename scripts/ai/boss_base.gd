class_name BossBase
extends CharacterBody3D
## Multi-phase boss engine powering all 3 original Wardens of Eclipse.

signal boss_defeated(boss_id: String)

@export var boss_id: String = "elderroot_colossus"
@export var boss_title: String = "Elderroot Colossus"
@export var max_hp: float = 220.0
@export var zone_id: String = "sunken_ruins"

var hp: float = 220.0
var phase: int = 1
var facing: float = -1.0
var active_fight: bool = false
var is_dead: bool = false
var shield_active: bool = false
var vfx: VFXManager = null
var projectiles_parent: Node3D = null
var pickups_parent: Node3D = null

var _arena_center: Vector3 = Vector3.ZERO
var _attack_timer: float = 1.6
var _shield_respawn_timer: float = 0.0
var _flash_timer: float = 0.0
var _anim_time: float = 0.0
var _is_hovering: bool = false
var _spin_speed: float = 0.0
var _dash_timer: float = 0.0
var _dash_telegraph: float = 0.0
var _dash_dir: float = -1.0
var _cast_counter: int = 0
var _dive_timer: float = 0.0

var _visual_root: Node3D
var _body_mats: Array[StandardMaterial3D] = []
var _flash_on: bool = false
var _shield_mesh: MeshInstance3D
var _boss_aura: MeshInstance3D
var _hitbox: Hitbox3D
var _player_ref: Node3D = null


func setup(p_id: String, p_arena_center: Vector3) -> void:
	boss_id = p_id
	_arena_center = p_arena_center
	match boss_id:
		"elderroot_colossus":
			boss_title = "Elderroot Colossus"
			max_hp = 210.0; zone_id = "sunken_ruins"; _is_hovering = false
		"glacier_warden":
			boss_title = "Glacier Warden"
			max_hp = 280.0; zone_id = "frost_citadel"; _is_hovering = false
		"eclipse_sovereign":
			boss_title = "Eclipse Sovereign"
			max_hp = 380.0; zone_id = "aether_sanctum"; _is_hovering = true
	hp = max_hp


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("bosses")
	collision_layer = 4
	collision_mask = 1
	axis_lock_linear_z = true
	hp = max_hp

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.95; cap.height = 2.8
	col.shape = cap
	col.position = Vector3(0.0, 1.45, 0.0)
	add_child(col)

	_build_visuals()

	_hitbox = Hitbox3D.new()
	_hitbox.is_player_attack = false
	_hitbox.owner_actor = self
	_hitbox.min_damage = 16.0 if boss_id == "elderroot_colossus" else (20.0 if boss_id == "glacier_warden" else 24.0)
	_hitbox.max_damage = _hitbox.min_damage + 5.0
	_hitbox.position = Vector3(0.0, 1.45, 0.0)
	_hitbox.set_box_size(Vector3(1.9, 2.6, 2.2))
	add_child(_hitbox)
	_hitbox.set_active(true)


func _build_visuals() -> void:
	_visual_root = Node3D.new()
	add_child(_visual_root)
	var glb_path := "res://resources/models/boss_colossus.glb"
	var eye_col := Color(1.0, 0.68, 0.18)
	if boss_id == "glacier_warden":
		glb_path = "res://resources/models/boss_glacier.glb"
		eye_col = Color(0.75, 0.96, 1.0)
	elif boss_id == "eclipse_sovereign":
		glb_path = "res://resources/models/boss_sovereign.glb"
		eye_col = Color(0.95, 0.45, 1.0)

	var model_inst := ModelLoader.instantiate_glb(glb_path)
	model_inst.rotation.y = 0.25 # 3/4 view highlights horns, antlers & wings!
	_visual_root.add_child(model_inst)
	_body_mats = ModelLoader.make_unique_materials(model_inst)
	for bm in _body_mats:
		bm.clearcoat_enabled = true
		bm.clearcoat = 0.85 if boss_id == "glacier_warden" else (0.68 if boss_id == "eclipse_sovereign" else 0.28)
		bm.clearcoat_roughness = 0.10 if boss_id == "glacier_warden" else 0.26

	# Fierce glowing eyes tucked cleanly under brow (replaces giant chest ping-pong ball!)
	var eye_y := 2.88 if boss_id != "eclipse_sovereign" else 3.12
	var eye_mat := ProceduralTextures.get_emissive_material(eye_col, 2.2)
	for ex in [-0.15, 0.15]:
		var eye := MeshInstance3D.new()
		var es := BoxMesh.new(); es.size = Vector3(0.16, 0.08, 0.08)
		eye.mesh = es; eye.position = Vector3(ex, eye_y, 0.44)
		eye.rotation.z = -0.22 if ex < 0.0 else 0.22
		eye.material_override = eye_mat
		_visual_root.add_child(eye)

	# Recessed flat octagonal arcane rune crest on chest
	var core := MeshInstance3D.new()
	var cm := BoxMesh.new(); cm.size = Vector3(0.28, 0.28, 0.12)
	core.mesh = cm; core.position = Vector3(0.0, 1.98 if boss_id != "eclipse_sovereign" else 2.22, 0.80)
	core.rotation.z = PI * 0.25
	core.material_override = ProceduralTextures.get_emissive_material(eye_col, 1.5)
	_visual_root.add_child(core)

	_shield_mesh = MeshInstance3D.new()
	var sm := SphereMesh.new(); sm.radius = 2.05; sm.height = 4.1; sm.radial_segments = 16; sm.rings = 10
	_shield_mesh.mesh = sm; _shield_mesh.position = Vector3(0, 1.65, 0)
	_shield_mesh.material_override = ProceduralTextures.get_emissive_material(eye_col, 1.1, 0.24)
	_shield_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shield_mesh.visible = false
	add_child(_shield_mesh)

	# Subtle pulsing ground rune ring underneath boss feet
	_boss_aura = MeshInstance3D.new()
	var am := TorusMesh.new(); am.inner_radius = 1.48; am.outer_radius = 1.68
	_boss_aura.mesh = am; _boss_aura.position = Vector3(0, 0.08, 0)
	_boss_aura.material_override = ProceduralTextures.get_emissive_material(eye_col, 1.35, 0.50)
	_boss_aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_boss_aura)
	var btw := _boss_aura.create_tween().set_loops()
	btw.tween_property(_boss_aura, "scale", Vector3(1.12, 1.0, 1.12), 1.2).set_trans(Tween.TRANS_SINE)
	btw.tween_property(_boss_aura, "scale", Vector3(0.94, 1.0, 0.94), 1.2).set_trans(Tween.TRANS_SINE)


func _exit_tree() -> void:
	if active_fight and GameState != null:
		GameState.boss_bar_changed.emit(false, "", 0.0, 1.0, 1)


func activate() -> void:
	if active_fight or is_dead:
		return
	active_fight = true
	AudioManager.play_music("boss")
	AudioManager.play_sfx("boss_roar")
	GameState.boss_bar_changed.emit(true, boss_title, hp, max_hp, phase)


func _physics_process(delta: float) -> void:
	if GameState.is_paused or is_dead:
		return
	_anim_time += delta
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if not _flash_on:
			_flash_on = true
			ModelLoader.set_flash(_body_mats, true, Color(1, 1, 1), 1.45)
	elif _flash_on and _dash_telegraph <= 0.0:
		_flash_on = false
		ModelLoader.set_flash(_body_mats, false)

	_visual_root.rotation.y += _spin_speed * delta
	_spin_speed = move_toward(_spin_speed, 0.0, delta * 9.0)

	if _player_ref == null or not is_instance_valid(_player_ref):
		var players := get_tree().get_nodes_in_group("player")
		if players.is_empty():
			return
		_player_ref = players[0] as Node3D
	var player := _player_ref
	var dist := global_position.distance_to(player.global_position)
	if not active_fight:
		if dist < 13.5:
			activate()
		return

	facing = 1.0 if player.global_position.x >= global_position.x else -1.0

	# Shield respawn for Glacier Warden phase 2+
	if boss_id == "glacier_warden" and phase >= 2 and not shield_active:
		_shield_respawn_timer += delta
		if _shield_respawn_timer >= 12.0:
			_shield_respawn_timer = 0.0
			shield_active = true
			_shield_mesh.visible = true
			GameState.notify("Glacier Warden raised its Ice Shield! Use Magic!", Color(0.5, 0.9, 1.0))

	if _dash_telegraph > 0.0:
		# Clear 0.6s wind-up telegraph glow (RE woodkeep_bos.scl!)
		_dash_telegraph -= delta
		velocity.x = 0.0
		_flash_on = true
		ModelLoader.set_flash(_body_mats, true, Color(1.0, 0.55, 0.12), 1.9)
		if _dash_telegraph <= 0.0:
			_dash_timer = 0.72
			_spin_speed = 18.0
			AudioManager.play_sfx("boss_roar")
	elif _dash_timer > 0.0:
		_dash_timer -= delta
		velocity.x = _dash_dir * (15.5 if phase >= 2 else 12.5)
		if is_on_wall():
			# RE woodkeep_bos wall bounce (-dir * 150, 300, 0 scaled)!
			_dash_timer = 0.0
			velocity = Vector3(-_dash_dir * 6.0, 10.5, 0.0)
			AudioManager.play_sfx("hit_heavy")
			if vfx != null:
				vfx.spawn_burst(global_position + Vector3(_dash_dir * 0.9, 1.2, 0), Color(1.0, 0.78, 0.35), 14, 7.0, 14.0, 1.0)
	elif _dive_timer > 0.0:
		_dive_timer -= delta
		velocity = Vector3(facing * 3.0, -14.5, 0.0)
		if is_on_floor():
			_dive_timer = 0.0
			if vfx != null:
				vfx.spawn_ring(global_position + Vector3(0, 0.2, 0), Color(0.95, 0.42, 1.0), 4.5, 0.38, false)
	elif _is_hovering:
		var offset_x := sin(_anim_time * 0.85) * 6.2
		var hover_target := Vector3(player.global_position.x + offset_x, _arena_center.y + 3.6 + sin(_anim_time * 1.7) * 1.1, 0.0)
		hover_target.x = clampf(hover_target.x, _arena_center.x - 12.0, _arena_center.x + 12.0)
		var delta_v := hover_target - global_position
		velocity = velocity.lerp(delta_v * 2.2, delta * 3.2)
	else:
		velocity.x = move_toward(velocity.x, facing * 2.6, delta * 8.0)

	if not _is_hovering:
		velocity.y = maxf(velocity.y - 26.0 * delta, -22.0)

	move_and_slide()
	global_position.z = 0.0

	_attack_timer -= delta
	if _attack_timer <= 0.0:
		_perform_boss_attack(player)
		_attack_timer = maxf(1.05, 2.35 - float(phase - 1) * 0.45)

	GameState.boss_bar_changed.emit(true, boss_title, hp, max_hp, phase)


func _perform_boss_attack(player: Node3D) -> void:
	var dir_to_p := ((player.global_position + Vector3(0, 0.9, 0)) - (global_position + Vector3(0, 1.5, 0))).normalized()
	match boss_id:
		"elderroot_colossus":
			if randf() < 0.45 and _dash_telegraph <= 0.0 and _dash_timer <= 0.0:
				_dash_dir = facing
				_dash_telegraph = 0.6 # Clear telegraph before dash!
			else:
				var hp_pct := hp / maxf(1.0, max_hp)
				var count := 3 if hp_pct < 0.33 else (2 if hp_pct < 0.66 else 1)
				for i in range(count):
					var ang := (float(i) - float(count - 1) * 0.5) * 0.22
					_fire_orb(dir_to_p.rotated(Vector3.BACK, ang) * 11.8, Color(0.55, 1.0, 0.42), 14.0)
		"glacier_warden":
			if randf() < 0.45 and is_on_floor():
				velocity.y = 13.5; velocity.x = facing * 9.5
				AudioManager.play_sfx("boss_roar")
			else:
				var count := 2 if phase == 1 else 4
				for i in range(count):
					var ang := (float(i) - float(count - 1) * 0.5) * 0.2
					_fire_orb(dir_to_p.rotated(Vector3.BACK, ang) * 13.0, Color(0.42, 0.88, 1.0), 17.0)
		"eclipse_sovereign":
			_cast_counter += 1
			if _cast_counter >= 3 and (hp / maxf(1.0, max_hp)) < 0.8:
				_cast_counter = 0
				_dive_timer = 0.75 # RE worldsend_part9 dive attack <80% HP!
				AudioManager.play_sfx("boss_roar")
				return
			if randf() < 0.32:
				if vfx != null:
					vfx.spawn_ring(global_position + Vector3(0, 1.5, 0), Color(0.85, 0.42, 1.0), 3.6, 0.35, true)
				global_position = _arena_center + Vector3(randf_range(-7.5, 7.5), randf_range(2.8, 5.2), 0.0)
				_spin_speed = 18.0
				AudioManager.play_sfx("phase")
			var count := 2 + phase
			for i in range(count):
				var ang := (float(i) - float(count - 1) * 0.5) * 0.24
				_fire_orb(dir_to_p.rotated(Vector3.BACK, ang) * (12.0 + float(phase)), Color(0.92, 0.4, 1.0), 20.0)


func _fire_orb(vel: Vector3, color: Color, dmg: float) -> void:
	var proj := SpellProjectile.new()
	proj.setup({
		"type": "boss_orb",
		"from_player": false,
		"velocity": vel,
		"damage": dmg,
		"phys_factor": 0.0,
		"magic_factor": 1.0,
		"color": color,
		"caster": self,
		"vfx": vfx,
		"lifetime": 3.5
	})
	(projectiles_parent if projectiles_parent != null else get_parent()).add_child(proj)
	proj.global_position = global_position + Vector3(facing * 0.9, 1.6, 0.0)
	AudioManager.play_sfx("bolt", 0.12)


func receive_damage(payload: Dictionary) -> float:
	if is_dead:
		return 0.0
	var base := float(payload.get("damage", 10.0))
	var mf := float(payload.get("magic_factor", 0.0))
	var mult := 1.0
	if shield_active:
		if mf > 0.3:
			shield_active = false
			_shield_mesh.visible = false
			_shield_respawn_timer = 0.0
			GameState.notify("Ice Shield Shattered!", Color(0.65, 1.0, 0.9))
			if vfx != null:
				vfx.spawn_ring(global_position + Vector3(0, 1.5, 0), Color(0.55, 0.95, 1.0), 4.2, 0.36, true)
		else:
			mult = 0.25
	if boss_id == "eclipse_sovereign" and GameState.phase_active:
		mult *= 1.45 # Phase Shift bonus!

	var final_dmg := maxf(1.0, round(base * mult))
	hp = maxf(0.0, hp - final_dmg)
	_flash_timer = 0.14

	var pct := hp / maxf(1.0, max_hp)
	if boss_id == "eclipse_sovereign":
		if pct < 0.35 and phase < 3:
			phase = 3; AudioManager.play_sfx("boss_roar"); GameState.notify("Eclipse Sovereign — Phase 3!", Color(1.0, 0.45, 0.9))
		elif pct < 0.7 and phase < 2:
			phase = 2; AudioManager.play_sfx("boss_roar"); GameState.notify("Eclipse Sovereign — Phase 2!", Color(0.9, 0.55, 1.0))
	elif pct < 0.58 and phase < 2:
		phase = 2
		AudioManager.play_sfx("boss_roar")
		GameState.notify("%s — Phase 2!" % boss_title, Color(1.0, 0.72, 0.32))
		if boss_id == "glacier_warden":
			shield_active = true
			_shield_mesh.visible = true

	GameState.boss_bar_changed.emit(true, boss_title, hp, max_hp, phase)
	if hp <= 0.0:
		_die()
	return final_dmg


func _die() -> void:
	is_dead = true
	_hitbox.set_active(false)
	GameState.boss_bar_changed.emit(false, "", 0.0, 1.0, 1)
	GameState.mark_boss_defeated(boss_id, zone_id)
	AudioManager.play_sfx("level_up")
	AudioManager.play_music("victory")
	if vfx != null:
		vfx.spawn_burst(global_position + Vector3(0, 1.5, 0), Color(1.0, 0.85, 0.35), 26, 11.0, 14.0, 1.45)

	# Generous boss rewards
	GameState.add_xp(140 if boss_id != "eclipse_sovereign" else 300)
	GameState.add_coins(90 if boss_id != "eclipse_sovereign" else 200)
	if boss_id == "elderroot_colossus":
		GameState.add_relic("relic_forest")
		GameState.complete_quest("q_elderroot", "q_graveyard")
	elif boss_id == "glacier_warden":
		GameState.add_relic("relic_frost")
		GameState.complete_quest("q_glacier", "q_sovereign")
	elif boss_id == "eclipse_sovereign":
		GameState.add_relic("relic_eclipse")
		GameState.complete_quest("q_sovereign")
		GameState.game_beaten = true
		GameState.campaign_completed.emit()

	SaveManager.save_game()
	boss_defeated.emit(boss_id)
	queue_free()
