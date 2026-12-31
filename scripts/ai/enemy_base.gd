class_name EnemyBase
extends CharacterBody3D
## Extensible 7-state enemy AI FSM (IDLE, PATROL, DETECT, CHASE, ATTACK, HURT, DEAD).

signal died(enemy: EnemyBase)

enum State { IDLE, PATROL, DETECT, CHASE, ATTACK, HURT, DEAD }

@export var archetype: String = "mossling"
@export var max_hp: float = 28.0
@export var touch_damage: float = 10.0
@export var xp_reward: int = 22
@export var coin_reward: int = 8
@export var patrol_range: float = 4.2
@export var detect_range: float = 9.0
@export var attack_range: float = 2.1
@export var move_speed: float = 3.2
@export var phys_resist: float = 1.0
@export var magic_resist: float = 1.0

var state: State = State.PATROL
var hp: float = 28.0
var facing: float = -1.0
var home_pos: Vector3 = Vector3.ZERO
var vfx: VFXManager = null
var projectiles_parent: Node3D = null
var pickups_parent: Node3D = null

var _state_timer: float = 0.0
var _attack_cooldown: float = 0.0
var _hurt_timer: float = 0.0
var _burn_timer: float = 0.0
var _burn_tick: float = 0.0
var _slow_timer: float = 0.0
var _anim_time: float = 0.0
var _flash_timer: float = 0.0

var _visual_root: Node3D
var _body_mesh: MeshInstance3D
var _body_mat: StandardMaterial3D
var _eye_mat: StandardMaterial3D
var _hp_bar_fill: MeshInstance3D
var _hitbox: Hitbox3D
var _is_flying: bool = false
var _player_ref: Node3D = null


func configure(p_archetype: String, scale_mult: float = 1.0) -> void:
	archetype = p_archetype
	match archetype:
		"mossling":
			max_hp = 24.0; touch_damage = 9.0; move_speed = 2.8; attack_range = 1.4; xp_reward = 18; coin_reward = 7
		"gloom_bat":
			max_hp = 20.0; touch_damage = 10.0; move_speed = 4.4; attack_range = 2.6; detect_range = 11.0; xp_reward = 22; coin_reward = 8; _is_flying = true
		"horn_charger":
			max_hp = 42.0; touch_damage = 14.0; move_speed = 3.0; attack_range = 6.5; detect_range = 10.5; xp_reward = 32; coin_reward = 13
		"bramble_snap":
			max_hp = 34.0; touch_damage = 12.0; move_speed = 0.0; attack_range = 2.6; patrol_range = 0.0; xp_reward = 26; coin_reward = 10
		"wisp_caster":
			max_hp = 30.0; touch_damage = 11.0; move_speed = 2.2; attack_range = 9.5; detect_range = 12.0; phys_resist = 0.65; magic_resist = 1.1; xp_reward = 34; coin_reward = 14; _is_flying = true
		"hollow_knight":
			max_hp = 64.0; touch_damage = 18.0; move_speed = 3.4; attack_range = 2.2; detect_range = 9.5; phys_resist = 0.72; magic_resist = 1.25; xp_reward = 48; coin_reward = 20
	max_hp = round(max_hp * scale_mult)
	touch_damage = round(touch_damage * (0.85 + 0.15 * scale_mult))
	hp = max_hp


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 4  # Enemies
	collision_mask = 1   # Ground
	axis_lock_linear_z = true
	home_pos = global_position
	hp = max_hp

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.44 if archetype != "hollow_knight" else 0.5
	cap.height = 1.45 if archetype != "hollow_knight" else 1.85
	col.shape = cap
	col.position = Vector3(0.0, 0.78 if archetype != "hollow_knight" else 0.96, 0.0)
	add_child(col)

	_build_visuals()

	_hitbox = Hitbox3D.new()
	_hitbox.is_player_attack = false
	_hitbox.owner_actor = self
	_hitbox.min_damage = touch_damage
	_hitbox.max_damage = touch_damage + 2.0
	_hitbox.position = Vector3(0.0, 0.82, 0.0)
	_hitbox.set_box_size(Vector3(1.15, 1.25, 1.6))
	add_child(_hitbox)
	_hitbox.set_active(true)


func _build_visuals() -> void:
	_visual_root = Node3D.new()
	add_child(_visual_root)

	var col := Color(0.32, 0.68, 0.35)
	match archetype:
		"mossling": col = Color(0.3, 0.65, 0.34)
		"gloom_bat": col = Color(0.28, 0.22, 0.42)
		"horn_charger": col = Color(0.68, 0.32, 0.24)
		"bramble_snap": col = Color(0.45, 0.24, 0.32)
		"wisp_caster": col = Color(0.38, 0.55, 0.88)
		"hollow_knight": col = Color(0.34, 0.37, 0.45)

	_body_mat = StandardMaterial3D.new()
	_body_mat.albedo_color = col
	_body_mat.roughness = 0.65 if archetype != "hollow_knight" else 0.35
	_body_mat.metallic = 0.55 if archetype == "hollow_knight" else 0.05
	_eye_mat = ProceduralTextures.get_emissive_material(Color(1.0, 0.82, 0.25) if archetype != "wisp_caster" else Color(0.45, 0.95, 1.0), 2.2)

	_body_mesh = MeshInstance3D.new()
	if archetype == "gloom_bat":
		var sph := SphereMesh.new(); sph.radius = 0.36; sph.height = 0.68
		_body_mesh.mesh = sph
		_body_mesh.position = Vector3(0, 0.95, 0)
		var w1 := _add_part(Vector3(0.95, 0.1, 0.38), Vector3(0, 0.95, -0.05), _body_mat)
		w1.name = "Wings"
	elif archetype == "hollow_knight":
		var bm := BoxMesh.new(); bm.size = Vector3(0.76, 1.28, 0.52)
		_body_mesh.mesh = bm
		_body_mesh.position = Vector3(0, 0.86, 0)
		_add_part(Vector3(0.48, 0.46, 0.48), Vector3(0, 1.66, 0), _body_mat) # helm
		_add_part(Vector3(0.14, 1.35, 0.08), Vector3(0.55, 0.95, 0.25), ProceduralTextures.get_simple_material(Color(0.76, 0.82, 0.88), 0.25, 0.85)) # blade
	elif archetype == "bramble_snap":
		var cm := CylinderMesh.new(); cm.top_radius = 0.45; cm.bottom_radius = 0.22; cm.height = 1.2
		_body_mesh.mesh = cm
		_body_mesh.position = Vector3(0, 0.6, 0)
	elif archetype == "wisp_caster":
		var sm := SphereMesh.new(); sm.radius = 0.42; sm.height = 0.84
		_body_mesh.mesh = sm
		_body_mesh.position = Vector3(0, 1.1, 0)
	else:
		var m := BoxMesh.new(); m.size = Vector3(0.78, 0.72, 0.62)
		_body_mesh.mesh = m
		_body_mesh.position = Vector3(0, 0.58, 0)
		if archetype == "horn_charger":
			_add_part(Vector3(0.28, 0.2, 0.16), Vector3(0.48, 0.84, 0), ProceduralTextures.get_simple_material(Color(0.95, 0.92, 0.82)))

	_body_mesh.material_override = _body_mat
	_visual_root.add_child(_body_mesh)
	_add_part(Vector3(0.12, 0.08, 0.08), Vector3(0.28, 0.95 if _is_flying else 0.74, 0.22), _eye_mat)
	_add_part(Vector3(0.12, 0.08, 0.08), Vector3(0.28, 0.95 if _is_flying else 0.74, -0.22), _eye_mat)

	# Floating minimal HP bar
	var bar_bg := MeshInstance3D.new()
	var bgm := BoxMesh.new(); bgm.size = Vector3(1.1, 0.12, 0.04)
	bar_bg.mesh = bgm
	bar_bg.position = Vector3(0, 1.95 if archetype == "hollow_knight" else 1.55, 0)
	bar_bg.material_override = ProceduralTextures.get_simple_material(Color(0.08, 0.08, 0.12))
	bar_bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bar_bg)

	_hp_bar_fill = MeshInstance3D.new()
	var fm := BoxMesh.new(); fm.size = Vector3(1.04, 0.08, 0.05)
	_hp_bar_fill.mesh = fm
	_hp_bar_fill.position = Vector3(0, 1.95 if archetype == "hollow_knight" else 1.55, 0.02)
	_hp_bar_fill.material_override = ProceduralTextures.get_emissive_material(Color(1.0, 0.32, 0.34), 1.2)
	_hp_bar_fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_hp_bar_fill)


func _add_part(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new(); b.size = size
	m.mesh = b
	m.position = pos
	m.material_override = mat
	_visual_root.add_child(m)
	return m


func _physics_process(delta: float) -> void:
	if GameState.is_paused or state == State.DEAD:
		return
	_anim_time += delta
	if _attack_cooldown > 0.0:
		_attack_cooldown -= delta
	if _flash_timer > 0.0:
		_flash_timer -= delta
		_body_mat.emission_enabled = true
		_body_mat.emission = Color(1.0, 1.0, 1.0)
		_body_mat.emission_energy_multiplier = 1.6
	else:
		_body_mat.emission_enabled = false

	# Elemental status ticks
	if _slow_timer > 0.0:
		_slow_timer -= delta
	if _burn_timer > 0.0:
		_burn_timer -= delta
		_burn_tick -= delta
		if _burn_tick <= 0.0:
			_burn_tick = 0.65
			receive_damage({"damage": 3.0, "phys_factor": 0.0, "magic_factor": 1.0, "knockback": Vector3.ZERO, "from_player": true, "element": "burn"})

	var spd_mult := 0.55 if _slow_timer > 0.0 else 1.0
	_player_ref = _find_player()
	var dist := 999.0
	var dx := 0.0
	if _player_ref != null:
		dx = _player_ref.global_position.x - global_position.x
		dist = _player_ref.global_position.distance_to(global_position)

	# State machine transitions
	match state:
		State.IDLE:
			velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
			_state_timer -= delta
			if dist <= detect_range:
				state = State.DETECT
				_state_timer = 0.22
			elif _state_timer <= 0.0 and patrol_range > 0.0:
				state = State.PATROL
		State.PATROL:
			if dist <= detect_range:
				state = State.DETECT
				_state_timer = 0.24
			elif patrol_range > 0.0:
				if global_position.x > home_pos.x + patrol_range:
					facing = -1.0
				elif global_position.x < home_pos.x - patrol_range:
					facing = 1.0
				velocity.x = facing * move_speed * 0.65 * spd_mult
				if _is_flying:
					velocity.y = sin(_anim_time * 3.4) * 1.4
		State.DETECT:
			velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)
			if _player_ref != null:
				facing = 1.0 if dx >= 0.0 else -1.0
			_state_timer -= delta
			if _state_timer <= 0.0:
				state = State.CHASE
		State.CHASE:
			if dist > detect_range * 1.45:
				state = State.PATROL
			elif dist <= attack_range and _attack_cooldown <= 0.0:
				state = State.ATTACK
				_state_timer = 0.58 if archetype in ["horn_charger", "wisp_caster"] else 0.42
				_begin_attack(dx)
			elif _player_ref != null:
				facing = 1.0 if dx >= 0.0 else -1.0
				if move_speed > 0.0:
					velocity.x = facing * move_speed * spd_mult
				if _is_flying:
					var target_y := _player_ref.global_position.y + (2.0 if archetype == "wisp_caster" else 0.9)
					velocity.y = clampf((target_y - global_position.y) * 2.4, -3.5, 3.5)
		State.ATTACK:
			_state_timer -= delta
			if archetype == "horn_charger" and _state_timer > 0.12 and _state_timer < 0.36:
				velocity.x = facing * move_speed * 3.1 * spd_mult
			elif archetype != "horn_charger":
				velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
			if _state_timer <= 0.0:
				_attack_cooldown = 1.35 if archetype == "wisp_caster" else 0.95
				state = State.CHASE
		State.HURT:
			_hurt_timer -= delta
			velocity.x = move_toward(velocity.x, 0.0, 12.0 * delta)
			if _hurt_timer <= 0.0:
				state = State.CHASE

	if not _is_flying:
		velocity.y = maxf(velocity.y - 26.0 * delta, -22.0)

	move_and_slide()
	global_position.z = 0.0
	_visual_root.rotation.y = lerp_angle(_visual_root.rotation.y, 0.0 if facing >= 0.0 else PI, delta * 14.0)
	_visual_root.position.y = sin(_anim_time * 5.0) * 0.12 if _is_flying else absf(sin(_anim_time * 8.0)) * (0.06 if absf(velocity.x) > 0.5 else 0.0)


func _begin_attack(dx: float) -> void:
	facing = 1.0 if dx >= 0.0 else -1.0
	if archetype == "wisp_caster" and _player_ref != null:
		var dir := ((_player_ref.global_position + Vector3(0, 0.9, 0)) - (global_position + Vector3(0, 1.0, 0))).normalized()
		var proj := SpellProjectile.new()
		proj.setup({
			"type": "enemy_bolt",
			"from_player": false,
			"velocity": dir * 11.5,
			"damage": touch_damage,
			"phys_factor": 0.0,
			"magic_factor": 1.0,
			"color": Color(0.75, 0.48, 1.0),
			"caster": self,
			"vfx": vfx,
			"lifetime": 2.8
		})
		(projectiles_parent if projectiles_parent != null else get_parent()).add_child(proj)
		proj.global_position = global_position + Vector3(facing * 0.5, 1.0, 0.0)
		AudioManager.play_sfx("bolt", 0.15)
	elif archetype == "bramble_snap":
		velocity.y = 4.2
	elif archetype == "hollow_knight":
		velocity.x = facing * 6.0


func _find_player() -> Node3D:
	var ps := get_tree().get_nodes_in_group("player")
	if ps.is_empty():
		return null
	return ps[0] as Node3D


func receive_damage(payload: Dictionary) -> float:
	if state == State.DEAD:
		return 0.0
	var base := float(payload.get("damage", 8.0))
	var pf := float(payload.get("phys_factor", 1.0))
	var mf := float(payload.get("magic_factor", 0.0))
	var mult := maxf(pf * phys_resist, mf * magic_resist)
	if mult <= 0.0:
		mult = 0.5
	var final_dmg := maxf(1.0, round(base * mult))
	hp = maxf(0.0, hp - final_dmg)
	_flash_timer = 0.16

	var ratio := clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)
	_hp_bar_fill.scale.x = maxf(0.001, ratio)

	var elem := str(payload.get("element", ""))
	if elem == "fire":
		_burn_timer = 2.6; _burn_tick = 0.65
	elif elem == "ice":
		_slow_timer = 2.8

	var kb: Vector3 = payload.get("knockback", Vector3.ZERO)
	if kb != Vector3.ZERO and archetype != "bramble_snap":
		velocity = Vector3(kb.x * (0.6 if archetype == "hollow_knight" else 1.0), kb.y, 0.0)
		state = State.HURT
		_hurt_timer = 0.2

	if hp <= 0.0:
		_die()
	return final_dmg


func _die() -> void:
	state = State.DEAD
	_hitbox.set_active(false)
	AudioManager.play_sfx("enemy_die")
	if vfx != null:
		vfx.spawn_burst(global_position + Vector3(0, 0.9, 0), Color(0.95, 0.72, 0.35), 14, 7.5, 14.0, 1.1)
	_spawn_loot()
	died.emit(self)
	queue_free()


func _spawn_loot() -> void:
	var parent := pickups_parent if pickups_parent != null else get_parent()
	if parent == null:
		return
	var xp_orb := PickupItem.new()
	xp_orb.setup("xp", xp_reward)
	parent.add_child(xp_orb)
	xp_orb.global_position = global_position + Vector3(0, 0.8, 0)

	var coin := PickupItem.new()
	coin.setup("coin", coin_reward)
	parent.add_child(coin)
	coin.global_position = global_position + Vector3(0.3, 0.85, 0)

	if randf() < 0.32:
		var bonus := PickupItem.new()
		bonus.setup("heart" if randf() < 0.65 else "mana", 18)
		parent.add_child(bonus)
		bonus.global_position = global_position + Vector3(-0.3, 0.85, 0)
