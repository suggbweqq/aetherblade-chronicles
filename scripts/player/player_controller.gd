class_name PlayerController
extends CharacterBody3D
## Responsive true 2.5D action-adventure player controller locked to Z = 0.

signal player_died
signal camera_rumble_requested(intensity: float, duration: float)
signal spell_cast(spell_id: String)

const NORMAL_RUN_SPEED: float = 8.4
const GROUND_ACCEL: float = 62.0
const GROUND_DECEL: float = 54.0
const AIR_ACCEL: float = 34.0
const AIR_DECEL: float = 4.5
const GRAVITY: float = 30.0
const FALL_GRAVITY_MULT: float = 1.28
const MAX_FALL_SPEED: float = 26.0
const JUMP_VELOCITY: float = 12.4
const DOUBLE_JUMP_VELOCITY: float = 11.4
const MAX_JUMP_HOLD_TIME: float = 0.22
const COYOTE_TIME: float = 0.11
const JUMP_BUFFER_TIME: float = 0.12
const INVULN_DURATION: float = 0.85

var facing: float = 1.0
var is_dead: bool = false
var model: PlayerModel
var sword_hitbox: Hitbox3D
var vfx: VFXManager = null
var projectiles_parent: Node3D = null

# Touch/input state (fed by Touch HUD + Keyboard)
var touch_move_x: float = 0.0
var _jump_held: bool = false
var _jump_hold_timer: float = 0.0
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _air_jumps_left: int = 1
var _was_on_floor: bool = true
var _double_jump_spin: float = 0.0

# Combat state
var _attack_timer: float = 0.0
var _attack_active_start: float = 0.0
var _attack_active_end: float = 0.0
var _combo_step: int = 0
var _combo_reset_timer: float = 0.0
var _hitbox_on: bool = false
var _cast_timer: float = 0.0
var _spell_cooldown: float = 0.0
var _invuln_timer: float = 0.0
var _hurt_stun: float = 0.0
var _grapple_target: Vector3 = Vector3.ZERO
var _grapple_timer: float = 0.0
var _hitstop_timer: float = 0.0

# Safe ground recovery
var _last_safe_pos: Vector3 = Vector3.ZERO
var _safe_pos_timer: float = 0.0


func _ready() -> void:
	add_to_group("player")
	collision_layer = 2  # Player
	collision_mask = 1   # Ground
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(46.0)
	axis_lock_linear_z = true

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.38
	cap.height = 1.65
	col.shape = cap
	col.position = Vector3(0.0, 0.84, 0.0)
	add_child(col)

	model = PlayerModel.new()
	model.name = "PlayerModel"
	add_child(model)

	sword_hitbox = Hitbox3D.new()
	sword_hitbox.name = "SwordHitbox"
	sword_hitbox.is_player_attack = true
	sword_hitbox.owner_actor = self
	sword_hitbox.position = Vector3(1.15, 0.96, 0.0)
	add_child(sword_hitbox)
	sword_hitbox.hit_landed.connect(_on_sword_hit_landed)

	GameState.equipment_changed.connect(_sync_weapon_stats)
	_sync_weapon_stats()
	_last_safe_pos = global_position


func _sync_weapon_stats() -> void:
	if sword_hitbox == null:
		return
	var w := GameData.get_weapon(GameState.equipped_weapon)
	var dmg_range := GameState.get_weapon_damage_range()
	sword_hitbox.min_damage = dmg_range.x
	sword_hitbox.max_damage = dmg_range.y
	sword_hitbox.phys_factor = float(w.get("phys_factor", 1.0))
	sword_hitbox.magic_factor = float(w.get("magic_factor", 0.0))
	var reach := float(w.get("reach", 1.65))
	var width := float(w.get("width", 0.42))
	sword_hitbox.set_box_size(Vector3(reach, maxf(0.95, width * 2.0), 1.9))
	if GameState.weapon_crest != "":
		sword_hitbox.element = str(GameData.get_crest(GameState.weapon_crest).get("element", ""))
	else:
		sword_hitbox.element = ""


func _physics_process(delta: float) -> void:
	if GameState.is_paused:
		return

	if _hitstop_timer > 0.0:
		_hitstop_timer -= delta
		return

	# Gentle passive mana regen
	if not is_dead and GameState.mana < GameState.get_max_mana():
		GameState.set_mana(GameState.mana + delta * (2.6 + float(GameState.attr_arcana) * 0.4))

	if _invuln_timer > 0.0:
		_invuln_timer -= delta
	if _spell_cooldown > 0.0:
		_spell_cooldown -= delta
	if _cast_timer > 0.0:
		_cast_timer -= delta
	if _combo_reset_timer > 0.0:
		_combo_reset_timer -= delta
		if _combo_reset_timer <= 0.0:
			_combo_step = 0
	if _double_jump_spin > 0.0:
		_double_jump_spin = maxf(0.0, _double_jump_spin - delta * 2.9)

	_poll_keyboard_inputs()

	if is_dead:
		velocity.x = move_toward(velocity.x, 0.0, GROUND_DECEL * delta)
		velocity.y = maxf(velocity.y - GRAVITY * delta, -MAX_FALL_SPEED)
		move_and_slide()
		global_position.z = 0.0
		model.update_pose(delta, velocity, is_on_floor(), facing, false, true, 0.0, 0.0)
		return

	# Grapple pull override
	if _grapple_timer > 0.0:
		_grapple_timer -= delta
		var to_t := _grapple_target - global_position
		if to_t.length() < 1.1:
			_grapple_timer = 0.0
			velocity.y = maxf(velocity.y, 6.5)
		else:
			velocity = to_t.normalized() * 21.0
		move_and_slide()
		global_position.z = 0.0
		model.update_pose(delta, velocity, false, facing, true, false, _invuln_timer, 0.0)
		return

	var on_floor_now := is_on_floor()
	if on_floor_now:
		_coyote_timer = COYOTE_TIME
		_air_jumps_left = 1
		if not _was_on_floor and velocity.y <= 0.0:
			AudioManager.play_sfx("land", 0.1)
			if vfx != null:
				vfx.spawn_ring(global_position + Vector3(0, 0.05, 0), Color(0.82, 0.88, 0.92), 1.15, 0.22, false)
		_safe_pos_timer += delta
		if _safe_pos_timer >= 0.45:
			_safe_pos_timer = 0.0
			_last_safe_pos = global_position
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)
		_safe_pos_timer = 0.0
	_was_on_floor = on_floor_now

	if _jump_buffer_timer > 0.0:
		_jump_buffer_timer -= delta

	# Horizontal movement
	var move_in := _get_move_axis()
	if _hurt_stun > 0.0:
		_hurt_stun -= delta
		velocity.x = move_toward(velocity.x, 0.0, (GROUND_DECEL if on_floor_now else AIR_DECEL) * 0.45 * delta)
	else:
		var accel := GROUND_ACCEL if on_floor_now else AIR_ACCEL
		var decel := GROUND_DECEL if on_floor_now else AIR_DECEL
		if absf(move_in) > 0.08:
			if _attack_timer <= 0.05:
				facing = 1.0 if move_in > 0.0 else -1.0
			var spd_mult := 0.58 if (_attack_timer > 0.0 and on_floor_now) else 1.0
			velocity.x = move_toward(velocity.x, move_in * NORMAL_RUN_SPEED * spd_mult, accel * delta)
		else:
			velocity.x = move_toward(velocity.x, 0.0, decel * delta)

	# Jump / Double Jump (buffered + coyote time + variable height)
	if _jump_buffer_timer > 0.0 and _hurt_stun <= 0.0:
		if _coyote_timer > 0.0:
			_execute_jump(JUMP_VELOCITY, false)
		elif _air_jumps_left > 0:
			_air_jumps_left -= 1
			_execute_jump(DOUBLE_JUMP_VELOCITY, true)

	if _jump_held and _jump_hold_timer > 0.0 and velocity.y > 0.0:
		velocity.y += GRAVITY * 0.48 * delta
		_jump_hold_timer -= delta
	elif not _jump_held and velocity.y > 4.0:
		velocity.y = lerpf(velocity.y, 4.0, minf(1.0, delta * 14.0))

	# Gravity
	var grav := GRAVITY * (FALL_GRAVITY_MULT if velocity.y < 0.0 else 1.0)
	velocity.y = maxf(velocity.y - grav * delta, -MAX_FALL_SPEED)

	# Attack hitbox window synchronization
	if _attack_timer > 0.0:
		_attack_timer -= delta
		var elapsed := 0.28 - _attack_timer
		var should_hit := elapsed >= _attack_active_start and elapsed <= _attack_active_end
		if should_hit != _hitbox_on:
			_hitbox_on = should_hit
			sword_hitbox.set_active(should_hit)
		if _attack_timer <= 0.0 and _hitbox_on:
			_hitbox_on = false
			sword_hitbox.set_active(false)

	var reach := float(GameData.get_weapon(GameState.equipped_weapon).get("reach", 1.65))
	sword_hitbox.position = Vector3(facing * (0.45 + reach * 0.48), 0.96, 0.0)

	move_and_slide()
	global_position.z = 0.0

	# Abyss safety net
	if global_position.y < -18.0:
		reset_to_safe_ground(15.0)

	model.update_pose(delta, velocity, on_floor_now, facing, _cast_timer > 0.0, is_dead, _invuln_timer, _double_jump_spin)


func _execute_jump(power: float, is_double: bool) -> void:
	velocity.y = power
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	_jump_hold_timer = MAX_JUMP_HOLD_TIME * (0.65 if is_double else 1.0)
	if is_double:
		_double_jump_spin = 1.0
		AudioManager.play_sfx("double_jump")
		if vfx != null:
			vfx.spawn_ring(global_position + Vector3(0, 0.15, 0), Color(0.55, 0.92, 1.0), 1.6, 0.28, false)
	else:
		AudioManager.play_sfx("jump")


func _get_move_axis() -> float:
	var kb := 0.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		kb -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		kb += 1.0
	return clampf(kb + touch_move_x, -1.0, 1.0)


func _poll_keyboard_inputs() -> void:
	# Keyboard jump/attack/magic are handled cleanly in _unhandled_input to avoid double-buffering with touch.
	pass


func _unhandled_input(event: InputEvent) -> void:
	if GameState.is_paused or is_dead:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.echo:
			return
		if k.keycode in [KEY_SPACE, KEY_W, KEY_UP]:
			if k.pressed: press_jump()
			else: release_jump()
		elif k.pressed and k.keycode in [KEY_J, KEY_Z, KEY_ENTER]:
			press_attack()
		elif k.pressed and k.keycode in [KEY_K, KEY_X]:
			press_magic()
		elif k.pressed and k.keycode in [KEY_L, KEY_C]:
			GameState.cycle_spell()
		elif k.pressed and k.keycode == KEY_H:
			GameState.use_potion()


func press_jump() -> void:
	_jump_held = true
	_jump_buffer_timer = JUMP_BUFFER_TIME


func release_jump() -> void:
	_jump_held = false


func press_attack() -> void:
	if is_dead or _hurt_stun > 0.0 or _attack_timer > 0.06:
		return
	_attack_timer = 0.28
	_combo_reset_timer = 0.65
	if not is_on_floor():
		_attack_active_start = 0.05
		_attack_active_end = 0.19
		model.trigger_swing(3)
	else:
		_combo_step = (_combo_step % 2) + 1
		_attack_active_start = 0.055
		_attack_active_end = 0.185
		model.trigger_swing(_combo_step)
	AudioManager.play_sfx("swing", 0.1)


func press_magic() -> void:
	if is_dead or _hurt_stun > 0.0 or _spell_cooldown > 0.0:
		return
	var spell_id := GameState.active_spell
	if spell_id == "":
		GameState.notify("No spell unlocked yet!", Color(0.75, 0.85, 1.0))
		return
	var s := GameData.get_spell(spell_id)
	var cost := GameState.get_spell_mana_cost(spell_id)
	if not GameState.spend_mana(cost):
		GameState.notify("Low Mana", Color(0.45, 0.72, 1.0))
		AudioManager.play_sfx("ui_click")
		return

	_spell_cooldown = float(s.get("cooldown", 0.5))
	_cast_timer = 0.24
	spell_cast.emit(spell_id)

	var col := GameData.parse_color(str(s.get("color", "#4fc3f7")))
	var elem := str(GameData.get_crest(GameState.spell_crest).get("element", "")) if GameState.spell_crest != "" else ""
	if spell_id == "phase_shift":
		var new_state := not GameState.phase_active
		GameState.set_phase_mode(new_state, float(s.get("duration", 9.0)))
		AudioManager.play_sfx("phase")
		if vfx != null:
			vfx.spawn_ring(global_position + Vector3(0, 0.9, 0), col, 3.2, 0.38, true)
		return

	var dmg_range := GameState.get_spell_damage_range(spell_id)
	var dmg: float = roundf(randf_range(dmg_range.x, maxf(dmg_range.x, dmg_range.y)))
	var proj := SpellProjectile.new()
	var spawn_pos := global_position + Vector3(facing * 0.75, 1.02, 0.0)
	var spd := float(s.get("speed", 22.0))
	var vel := Vector3(facing * spd, 0.0, 0.0)
	var grav := 0.0
	if spell_id == "cinder_bomb":
		vel = Vector3(facing * spd, 7.6, 0.0)
		grav = 20.0
		AudioManager.play_sfx("jump")
	elif spell_id == "zephyr_grasp":
		AudioManager.play_sfx("grasp")
	else:
		AudioManager.play_sfx("bolt")

	proj.setup({
		"type": spell_id,
		"from_player": true,
		"velocity": vel,
		"gravity": grav,
		"damage": dmg,
		"phys_factor": float(s.get("phys_factor", 0.0)),
		"magic_factor": float(s.get("magic_factor", 1.0)),
		"blast_radius": float(s.get("blast_radius", 3.4)),
		"max_range": float(s.get("range", 10.5)),
		"element": elem,
		"caster": self,
		"vfx": vfx,
		"color": col,
		"lifetime": 2.4 if spell_id != "zephyr_grasp" else 0.55
	})
	if projectiles_parent != null:
		projectiles_parent.add_child(proj)
	else:
		get_parent().add_child(proj)
	proj.global_position = spawn_pos


func pull_toward(target: Vector3) -> void:
	_grapple_target = Vector3(target.x, target.y, 0.0)
	_grapple_timer = 0.42
	_air_jumps_left = 1
	AudioManager.play_sfx("grasp")


func _on_sword_hit_landed(target: Node, damage: float) -> void:
	_hitstop_timer = 0.032
	camera_rumble_requested.emit(0.18, 0.12)
	AudioManager.play_sfx("hit_heavy" if damage >= 22.0 else "hit", 0.1)
	if target is Node3D:
		var hit_pos := (target as Node3D).global_position + Vector3(0.0, 0.95, 0.35)
		if vfx != null:
			var col := GameData.parse_color(str(GameData.get_weapon(GameState.equipped_weapon).get("glow", "#90caf9")))
			vfx.spawn_burst(hit_pos, col, 8, 6.2, 12.0, 0.9)
			vfx.spawn_damage_text(hit_pos, str(int(round(damage))), Color(1.0, 0.92, 0.38))
	if GameState.weapon_crest == "void_crest":
		GameState.heal(damage * 0.12)


func receive_damage(payload: Dictionary) -> float:
	if is_dead or _invuln_timer > 0.0:
		return 0.0
	var raw := float(payload.get("damage", 8.0))
	var final_dmg := maxf(1.0, round(raw * GameState.get_armor_damage_multiplier()))
	GameState.set_health(GameState.health - final_dmg)
	_invuln_timer = INVULN_DURATION
	_hurt_stun = 0.18
	var kb: Vector3 = payload.get("knockback", Vector3(-facing * 6.5, 4.5, 0.0))
	velocity = Vector3(kb.x, maxf(kb.y, 4.2), 0.0)
	model.trigger_hurt_flash()
	AudioManager.play_sfx("hurt")
	camera_rumble_requested.emit(0.32, 0.18)
	if vfx != null:
		vfx.spawn_damage_text(global_position + Vector3(0, 0.8, 0.4), "-%d" % int(final_dmg), Color(1.0, 0.34, 0.38), 1.1)
	if GameState.health <= 0.0:
		_die()
	return final_dmg


func _die() -> void:
	is_dead = true
	sword_hitbox.set_active(false)
	AudioManager.play_sfx("hurt")
	player_died.emit()


func reset_to_safe_ground(hazard_damage: float = 12.0) -> void:
	if is_dead:
		return
	global_position = _last_safe_pos + Vector3(0.0, 0.5, 0.0)
	velocity = Vector3.ZERO
	receive_damage({"damage": hazard_damage, "knockback": Vector3(0.0, 4.0, 0.0)})


func respawn_at(pos: Vector3) -> void:
	is_dead = false
	global_position = Vector3(pos.x, pos.y, 0.0)
	velocity = Vector3.ZERO
	_invuln_timer = 1.2
	_hurt_stun = 0.0
	_grapple_timer = 0.0
	_last_safe_pos = global_position
	GameState.restore_full()
