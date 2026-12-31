class_name PlayerModel
extends Node3D
## Original articulated 3D hero rig (Kael) with dynamic sword/armor visuals and crest wisp.

var root_pivot: Node3D
var body_pivot: Node3D
var head_pivot: Node3D
var cape_pivot: Node3D
var left_arm: Node3D
var right_arm: Node3D
var left_leg: Node3D
var right_leg: Node3D
var sword_pivot: Node3D
var sword_blade: MeshInstance3D
var sword_glow: MeshInstance3D
var sword_trail: MeshInstance3D
var wisp_pivot: Node3D
var wisp_mesh: MeshInstance3D

var _tunic_mat: StandardMaterial3D
var _trim_mat: StandardMaterial3D
var _blade_mat: StandardMaterial3D
var _glow_mat: StandardMaterial3D
var _trail_mat: StandardMaterial3D
var _flash_timer: float = 0.0
var _swing_phase: float = 0.0
var _swing_kind: int = 0 # 0=none, 1=slash down, 2=slash up, 3=air spin
var _step_accum: float = 0.0
var _anim_time: float = 0.0


func _ready() -> void:
	_build_rig()
	GameState.equipment_changed.connect(refresh_equipment)
	refresh_equipment()


func _build_rig() -> void:
	root_pivot = Node3D.new()
	root_pivot.name = "RootPivot"
	add_child(root_pivot)

	body_pivot = Node3D.new()
	body_pivot.position = Vector3(0.0, 0.92, 0.0)
	root_pivot.add_child(body_pivot)

	_tunic_mat = StandardMaterial3D.new()
	_tunic_mat.albedo_color = Color(0.17, 0.35, 0.48)
	_tunic_mat.roughness = 0.62

	_trim_mat = StandardMaterial3D.new()
	_trim_mat.albedo_color = Color(0.84, 0.69, 0.24)
	_trim_mat.metallic = 0.65
	_trim_mat.roughness = 0.32

	var skin_mat := ProceduralTextures.get_simple_material(Color(0.92, 0.76, 0.62), 0.72)
	var boot_mat := ProceduralTextures.get_simple_material(Color(0.24, 0.17, 0.13), 0.85)
	var hair_mat := ProceduralTextures.get_simple_material(Color(0.18, 0.13, 0.11), 0.8)
	var eye_mat := ProceduralTextures.get_emissive_material(Color(0.48, 0.92, 1.0), 1.8)

	# Torso
	var torso := _add_box(body_pivot, Vector3(0.5, 0.62, 0.34), Vector3(0, 0.06, 0), _tunic_mat)
	torso.name = "Torso"
	_add_box(body_pivot, Vector3(0.54, 0.12, 0.38), Vector3(0, -0.2, 0), _trim_mat) # belt

	# Pauldrons
	_add_box(body_pivot, Vector3(0.22, 0.16, 0.38), Vector3(-0.32, 0.3, 0), _trim_mat)
	_add_box(body_pivot, Vector3(0.22, 0.16, 0.38), Vector3(0.32, 0.3, 0), _trim_mat)

	# Flowing cape
	cape_pivot = Node3D.new()
	cape_pivot.position = Vector3(0.0, 0.32, -0.18)
	body_pivot.add_child(cape_pivot)
	var cape_mat := StandardMaterial3D.new()
	cape_mat.albedo_color = Color(0.62, 0.16, 0.22)
	cape_mat.roughness = 0.8
	_add_box(cape_pivot, Vector3(0.52, 0.78, 0.07), Vector3(0, -0.38, -0.02), cape_mat)

	# Head + hood/hair + glowing eyes
	head_pivot = Node3D.new()
	head_pivot.position = Vector3(0.0, 0.56, 0.0)
	body_pivot.add_child(head_pivot)
	var head := MeshInstance3D.new()
	var hs := SphereMesh.new()
	hs.radius = 0.22; hs.height = 0.44
	head.mesh = hs
	head.material_override = skin_mat
	head_pivot.add_child(head)
	_add_box(head_pivot, Vector3(0.46, 0.22, 0.46), Vector3(0, 0.12, -0.02), hair_mat) # hair crest
	_add_box(head_pivot, Vector3(0.08, 0.05, 0.05), Vector3(-0.08, 0.01, 0.2), eye_mat)
	_add_box(head_pivot, Vector3(0.08, 0.05, 0.05), Vector3(0.08, 0.01, 0.2), eye_mat)

	# Legs
	left_leg = Node3D.new()
	left_leg.position = Vector3(-0.14, -0.26, 0.0)
	body_pivot.add_child(left_leg)
	_add_box(left_leg, Vector3(0.18, 0.54, 0.2), Vector3(0, -0.27, 0), _tunic_mat)
	_add_box(left_leg, Vector3(0.2, 0.18, 0.28), Vector3(0, -0.56, 0.04), boot_mat)

	right_leg = Node3D.new()
	right_leg.position = Vector3(0.14, -0.26, 0.0)
	body_pivot.add_child(right_leg)
	_add_box(right_leg, Vector3(0.18, 0.54, 0.2), Vector3(0, -0.27, 0), _tunic_mat)
	_add_box(right_leg, Vector3(0.2, 0.18, 0.28), Vector3(0, -0.56, 0.04), boot_mat)

	# Arms
	left_arm = Node3D.new()
	left_arm.position = Vector3(-0.34, 0.24, 0.0)
	body_pivot.add_child(left_arm)
	_add_box(left_arm, Vector3(0.15, 0.46, 0.16), Vector3(0, -0.22, 0), _tunic_mat)
	_add_box(left_arm, Vector3(0.14, 0.14, 0.14), Vector3(0, -0.46, 0), skin_mat)

	right_arm = Node3D.new()
	right_arm.position = Vector3(0.34, 0.24, 0.0)
	body_pivot.add_child(right_arm)
	_add_box(right_arm, Vector3(0.15, 0.46, 0.16), Vector3(0, -0.22, 0), _tunic_mat)
	_add_box(right_arm, Vector3(0.14, 0.14, 0.14), Vector3(0, -0.46, 0), skin_mat)

	# Bone-attached sword pivot on right hand
	sword_pivot = Node3D.new()
	sword_pivot.position = Vector3(0.0, -0.46, 0.06)
	right_arm.add_child(sword_pivot)
	_add_box(sword_pivot, Vector3(0.08, 0.26, 0.08), Vector3(0, 0.02, 0), boot_mat) # grip
	_add_box(sword_pivot, Vector3(0.34, 0.07, 0.12), Vector3(0, 0.16, 0), _trim_mat) # guard

	_blade_mat = StandardMaterial3D.new()
	_blade_mat.albedo_color = Color(0.84, 0.89, 0.92)
	_blade_mat.metallic = 0.82
	_blade_mat.roughness = 0.2

	_glow_mat = StandardMaterial3D.new()
	_glow_mat.albedo_color = Color(0.5, 0.82, 1.0, 0.45)
	_glow_mat.emission_enabled = true
	_glow_mat.emission = Color(0.5, 0.82, 1.0)
	_glow_mat.emission_energy_multiplier = 1.6
	_glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	_trail_mat = StandardMaterial3D.new()
	_trail_mat.albedo_color = Color(0.5, 0.88, 1.0, 0.0)
	_trail_mat.emission_enabled = true
	_trail_mat.emission = Color(0.5, 0.88, 1.0)
	_trail_mat.emission_energy_multiplier = 2.4
	_trail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_trail_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	sword_blade = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.11, 1.28, 0.04)
	sword_blade.mesh = bm
	sword_blade.position = Vector3(0.0, 0.82, 0.0)
	sword_blade.material_override = _blade_mat
	sword_pivot.add_child(sword_blade)

	sword_glow = MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(0.18, 1.38, 0.08)
	sword_glow.mesh = gm
	sword_glow.position = Vector3(0.0, 0.82, 0.0)
	sword_glow.material_override = _glow_mat
	sword_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sword_pivot.add_child(sword_glow)

	sword_trail = MeshInstance3D.new()
	var tm := QuadMesh.new()
	tm.size = Vector2(1.4, 1.6)
	sword_trail.mesh = tm
	sword_trail.position = Vector3(0.0, 0.9, 0.0)
	sword_trail.material_override = _trail_mat
	sword_trail.visible = false
	sword_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sword_pivot.add_child(sword_trail)

	# Orbiting elemental crest wisp
	wisp_pivot = Node3D.new()
	wisp_pivot.position = Vector3(0.0, 1.3, 0.0)
	add_child(wisp_pivot)
	wisp_mesh = MeshInstance3D.new()
	var ws := SphereMesh.new()
	ws.radius = 0.12; ws.height = 0.24
	wisp_mesh.mesh = ws
	wisp_mesh.position = Vector3(0.85, 0.2, 0.15)
	wisp_mesh.visible = false
	wisp_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wisp_pivot.add_child(wisp_mesh)


func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.position = pos
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(m)
	return m


func refresh_equipment() -> void:
	if _blade_mat == null:
		return
	var w := GameData.get_weapon(GameState.equipped_weapon)
	var a := GameData.get_armor(GameState.equipped_armor)

	var bc := GameData.parse_color(str(w.get("color", "#cfd8dc")))
	var gc := GameData.parse_color(str(w.get("glow", "#90caf9")))
	var reach := float(w.get("reach", 1.65))
	var scale_len := clampf(reach / 1.65, 0.95, 1.5)
	sword_blade.scale = Vector3(1.0 + float(w.get("tier", 1) - 1) * 0.1, scale_len, 1.0)
	sword_glow.scale = sword_blade.scale * Vector3(1.15, 1.03, 1.0)
	_blade_mat.albedo_color = bc
	_glow_mat.albedo_color = Color(gc.r, gc.g, gc.b, 0.42)
	_glow_mat.emission = gc
	_trail_mat.emission = gc

	_tunic_mat.albedo_color = GameData.parse_color(str(a.get("color", "#2b5876")))
	_trim_mat.albedo_color = GameData.parse_color(str(a.get("trim", "#d4af37")))

	if GameState.weapon_crest != "":
		var cc := GameData.parse_color(str(GameData.get_crest(GameState.weapon_crest).get("color", "#ff7043")))
		wisp_mesh.visible = true
		wisp_mesh.material_override = ProceduralTextures.get_emissive_material(cc, 2.2)
		_glow_mat.emission = gc.lerp(cc, 0.45)
	else:
		wisp_mesh.visible = false


func trigger_swing(kind: int) -> void:
	_swing_kind = kind
	_swing_phase = 0.0
	sword_trail.visible = true


func trigger_hurt_flash() -> void:
	_flash_timer = 0.18


func update_pose(delta: float, vel: Vector3, on_ground: bool, facing: float, is_casting: bool, is_dead: bool, invuln: float, double_jump_spin: float) -> void:
	_anim_time += delta
	# Smooth facing yaw: +X faces +90 deg so model looks right along the side plane
	var target_yaw := PI * 0.5 if facing >= 0.0 else -PI * 0.5
	root_pivot.rotation.y = lerp_angle(root_pivot.rotation.y, target_yaw, minf(1.0, delta * 20.0))

	# Damage blink / flash
	if _flash_timer > 0.0:
		_flash_timer -= delta
		_tunic_mat.emission_enabled = true
		_tunic_mat.emission = Color(1.0, 0.2, 0.2)
		_tunic_mat.emission_energy_multiplier = 1.6
	else:
		_tunic_mat.emission_enabled = false
	root_pivot.visible = true if invuln <= 0.0 or is_dead else (int(_anim_time * 24.0) % 2 == 0)

	# Orbiting elemental wisp
	if wisp_mesh.visible:
		wisp_pivot.rotation.y += delta * 2.8
		wisp_mesh.position.y = 0.2 + sin(_anim_time * 4.5) * 0.14

	if is_dead:
		body_pivot.rotation.x = lerpf(body_pivot.rotation.x, -PI * 0.48, delta * 8.0)
		body_pivot.position.y = lerpf(body_pivot.position.y, 0.35, delta * 8.0)
		sword_trail.visible = false
		return

	var spd := absf(vel.x)
	var run_ratio := clampf(spd / 8.2, 0.0, 1.3)

	# Double-jump somersault spin
	if double_jump_spin > 0.0:
		body_pivot.rotation.x = double_jump_spin * TAU
	else:
		body_pivot.rotation.x = lerpf(body_pivot.rotation.x, run_ratio * 0.14 if on_ground else clampf(-vel.y * 0.02, -0.22, 0.22), delta * 12.0)

	if on_ground and spd > 0.6:
		var cycle := _anim_time * 13.5 * clampf(run_ratio, 0.6, 1.3)
		left_leg.rotation.x = sin(cycle) * 0.78 * run_ratio
		right_leg.rotation.x = -sin(cycle) * 0.78 * run_ratio
		left_arm.rotation.x = -sin(cycle) * 0.55 * run_ratio
		body_pivot.position.y = 0.92 + absf(cos(cycle)) * 0.08 * run_ratio
		cape_pivot.rotation.x = lerpf(cape_pivot.rotation.x, 0.58 * run_ratio + sin(cycle * 2.0) * 0.08, delta * 12.0)
		_step_accum += delta * spd
		if _step_accum >= 2.75:
			_step_accum = 0.0
			AudioManager.play_sfx("step", 0.14)
	elif on_ground:
		# Idle breathing
		var breath := sin(_anim_time * 2.6)
		left_leg.rotation.x = lerpf(left_leg.rotation.x, 0.0, delta * 14.0)
		right_leg.rotation.x = lerpf(right_leg.rotation.x, 0.0, delta * 14.0)
		left_arm.rotation.x = lerpf(left_arm.rotation.x, breath * 0.06, delta * 12.0)
		body_pivot.position.y = 0.92 + breath * 0.025
		cape_pivot.rotation.x = lerpf(cape_pivot.rotation.x, 0.1 + breath * 0.04, delta * 8.0)
	else:
		# Airborne jump / fall pose
		left_leg.rotation.x = lerpf(left_leg.rotation.x, -0.42 if vel.y > 0.0 else 0.25, delta * 10.0)
		right_leg.rotation.x = lerpf(right_leg.rotation.x, 0.35 if vel.y > 0.0 else -0.2, delta * 10.0)
		left_arm.rotation.x = lerpf(left_arm.rotation.x, -0.65, delta * 10.0)
		body_pivot.position.y = lerpf(body_pivot.position.y, 0.96, delta * 10.0)
		cape_pivot.rotation.x = lerpf(cape_pivot.rotation.x, 0.85 if vel.y < 0.0 else 0.35, delta * 10.0)

	# Sword / right arm animation
	if _swing_kind > 0:
		_swing_phase += delta / 0.28
		var p := clampf(_swing_phase, 0.0, 1.0)
		if _swing_kind == 1:
			right_arm.rotation.x = lerpf(-2.45, 1.25, p * p)
			sword_pivot.rotation.x = lerpf(0.25, 1.15, p)
		elif _swing_kind == 2:
			right_arm.rotation.x = lerpf(1.1, -2.5, p)
			sword_pivot.rotation.x = lerpf(1.0, 0.15, p)
		else:
			right_arm.rotation.x = lerpf(-2.8, 1.5, p)
			sword_pivot.rotation.x = lerpf(0.4, 1.2, p)
		_trail_mat.albedo_color.a = sin(p * PI) * 0.65
		if _swing_phase >= 1.0:
			_swing_kind = 0
			sword_trail.visible = false
	elif is_casting:
		right_arm.rotation.x = lerpf(right_arm.rotation.x, -1.55, delta * 18.0)
		sword_pivot.rotation.x = lerpf(sword_pivot.rotation.x, 0.1, delta * 16.0)
		sword_trail.visible = false
	else:
		right_arm.rotation.x = lerpf(right_arm.rotation.x, -0.35 + (sin(_anim_time * 13.5) * 0.35 * run_ratio if on_ground and spd > 0.6 else 0.0), delta * 12.0)
		sword_pivot.rotation.x = lerpf(sword_pivot.rotation.x, 0.55, delta * 12.0)
		sword_trail.visible = false
