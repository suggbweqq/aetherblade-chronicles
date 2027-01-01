class_name PlayerModel
extends Node3D
## Sculpted articulated 3D hero rig (Kael) with multi-joint sword choreography & blazing additive crescent slash arc.

var root_pivot: Node3D
var body_pivot: Node3D
var spine_pivot: Node3D
var head_pivot: Node3D
var cape_pivot: Node3D
var left_arm: Node3D
var left_forearm: Node3D
var right_arm: Node3D
var right_forearm: Node3D
var left_leg: Node3D
var right_leg: Node3D
var sword_pivot: Node3D
var sword_blade: MeshInstance3D
var sword_glow: MeshInstance3D
var slash_arc: MeshInstance3D
var slash_arc_core: MeshInstance3D
var wisp_pivot: Node3D
var wisp_mesh: MeshInstance3D

var _tunic_mat: StandardMaterial3D
var _trim_mat: StandardMaterial3D
var _blade_mat: StandardMaterial3D
var _glow_mat: StandardMaterial3D
var _slash_mat: StandardMaterial3D
var _slash_core_mat: StandardMaterial3D
var _body_mats: Array[StandardMaterial3D] = []
var _flash_on: bool = false
var _flash_timer: float = 0.0
var _swing_time: float = 0.0
var _swing_dur: float = 0.31
var _swing_kind: int = 0 # 0=none, 1=downward cleave, 2=backhand sweep, 3=finisher cleave, 4=air slash
var _step_accum: float = 0.0
var _anim_time: float = 0.0


func _ready() -> void:
	_build_rig()
	GameState.equipment_changed.connect(refresh_equipment)
	refresh_equipment()
	_apply_heroic_idle_pose()


func _build_sculpted_blade() -> ArrayMesh:
	# Diamond cross-section tapered sword blade pointing +Y (length 1.44m)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var y0 := 0.14
	var ym := 1.12
	var yt := 1.58
	var w0 := 0.10
	var wm := 0.075
	var th := 0.038

	var b_l := Vector3(-w0, y0, 0.0)
	var b_r := Vector3(w0, y0, 0.0)
	var b_f := Vector3(0.0, y0, th)
	var b_b := Vector3(0.0, y0, -th)

	var m_l := Vector3(-wm, ym, 0.0)
	var m_r := Vector3(wm, ym, 0.0)
	var m_f := Vector3(0.0, ym, th * 0.72)
	var m_b := Vector3(0.0, ym, -th * 0.72)

	var tip := Vector3(0.0, yt, 0.0)

	_tri_quad(st, b_l, b_f, m_f, m_l)
	_tri_quad(st, b_f, b_r, m_r, m_f)
	_tri_quad(st, b_r, b_b, m_b, m_r)
	_tri_quad(st, b_b, b_l, m_l, m_b)
	st.add_vertex(m_l); st.add_vertex(m_f); st.add_vertex(tip)
	st.add_vertex(m_f); st.add_vertex(m_r); st.add_vertex(tip)
	st.add_vertex(m_r); st.add_vertex(m_b); st.add_vertex(tip)
	st.add_vertex(m_b); st.add_vertex(m_l); st.add_vertex(tip)

	st.generate_normals()
	return st.commit()


func _build_crescent_arc(inner_r: float = 0.78, outer_r: float = 2.08, deg_span: float = 152.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 22
	var a0 := deg_to_rad(-deg_span * 0.48)
	var a1 := deg_to_rad(deg_span * 0.52)
	for i in range(segs):
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var ang0 := lerpf(a0, a1, t0)
		var ang1 := lerpf(a0, a1, t1)
		var w0 := pow(sin(t0 * PI), 0.72)
		var w1 := pow(sin(t1 * PI), 0.72)
		var r_in0 := lerpf(outer_r - 0.08, inner_r, w0)
		var r_in1 := lerpf(outer_r - 0.08, inner_r, w1)
		var p0 := Vector3(cos(ang0) * r_in0, sin(ang0) * r_in0, 0.0)
		var p1 := Vector3(cos(ang0) * outer_r, sin(ang0) * outer_r, 0.0)
		var p2 := Vector3(cos(ang1) * outer_r, sin(ang1) * outer_r, 0.0)
		var p3 := Vector3(cos(ang1) * r_in1, sin(ang1) * r_in1, 0.0)
		# v=0 inner fade -> v=1 blazing outer razor edge!
		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(p0)
		st.set_uv(Vector2(t0, 1.0)); st.add_vertex(p1)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(p2)
		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(p0)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(p2)
		st.set_uv(Vector2(t1, 0.0)); st.add_vertex(p3)
	st.generate_normals()
	return st.commit()


func _tri_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	st.add_vertex(a); st.add_vertex(b); st.add_vertex(c)
	st.add_vertex(a); st.add_vertex(c); st.add_vertex(d)


func _build_rig() -> void:
	root_pivot = Node3D.new()
	root_pivot.name = "RootPivot"
	add_child(root_pivot)

	# Blazing additive dual-layer crescent slash ribbon (electric outer aura + white-hot core edge!)
	var slash_tex := ProceduralTextures.get_slash_texture()
	slash_arc = MeshInstance3D.new()
	slash_arc.mesh = _build_crescent_arc(0.76, 2.12, 158.0)
	slash_arc.position = Vector3(0.42, 1.06, 0.25)
	_slash_mat = StandardMaterial3D.new()
	_slash_mat.albedo_texture = slash_tex
	_slash_mat.albedo_color = Color(0.55, 0.92, 1.0, 0.0)
	_slash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_slash_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_slash_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_slash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_slash_mat.no_depth_test = false
	slash_arc.material_override = _slash_mat
	slash_arc.visible = false
	slash_arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(slash_arc)

	slash_arc_core = MeshInstance3D.new()
	slash_arc_core.mesh = _build_crescent_arc(1.62, 2.10, 148.0)
	slash_arc_core.position = Vector3(0.0, 0.0, 0.03)
	_slash_core_mat = StandardMaterial3D.new()
	_slash_core_mat.albedo_texture = slash_tex
	_slash_core_mat.albedo_color = Color(1.0, 1.0, 1.0, 0.0)
	_slash_core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_slash_core_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_slash_core_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_slash_core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	slash_arc_core.material_override = _slash_core_mat
	slash_arc_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	slash_arc.add_child(slash_arc_core)

	body_pivot = Node3D.new()
	body_pivot.position = Vector3(0.0, 0.9, 0.0)
	root_pivot.add_child(body_pivot)

	_tunic_mat = StandardMaterial3D.new()
	_tunic_mat.albedo_color = Color(0.17, 0.35, 0.48)
	_tunic_mat.roughness = 0.56

	_trim_mat = StandardMaterial3D.new()
	_trim_mat.albedo_color = Color(0.90, 0.76, 0.30)
	_trim_mat.metallic = 0.78
	_trim_mat.roughness = 0.24

	var skin_mat := ProceduralTextures.get_simple_material(Color(0.94, 0.78, 0.64), 0.66)
	var belt_mat := ProceduralTextures.get_simple_material(Color(0.24, 0.16, 0.12), 0.80)

	# Belt & buckle
	_add_box(body_pivot, Vector3(0.46, 0.18, 0.34), Vector3(0, -0.14, 0), belt_mat)
	_add_box(body_pivot, Vector3(0.52, 0.10, 0.38), Vector3(0, -0.1, 0), _trim_mat)

	# Spine pivot (.glb sculpted torso + pauldrons)
	spine_pivot = Node3D.new()
	spine_pivot.position = Vector3(0.0, -0.1, 0.0)
	body_pivot.add_child(spine_pivot)

	var torso_glb := ModelLoader.instantiate_glb("res://resources/models/hero_torso.glb")
	spine_pivot.add_child(torso_glb)
	var t_mats := ModelLoader.make_unique_materials(torso_glb)
	for tm in t_mats:
		tm.clearcoat_enabled = true
		tm.clearcoat = 0.62
		tm.clearcoat_roughness = 0.22
	_body_mats.append_array(t_mats)

	# Flowing scalloped cape (.glb)
	cape_pivot = Node3D.new()
	cape_pivot.position = Vector3(0.0, 0.50, -0.14)
	spine_pivot.add_child(cape_pivot)
	var cape_glb := ModelLoader.instantiate_glb("res://resources/models/hero_cape.glb")
	cape_pivot.add_child(cape_glb)
	_body_mats.append_array(ModelLoader.make_unique_materials(cape_glb))

	# Fixed sculpted head + crown hair (.glb) facing straight forward (+Z)
	head_pivot = Node3D.new()
	head_pivot.position = Vector3(0.0, 0.85, 0.02)
	spine_pivot.add_child(head_pivot)
	var head_glb := ModelLoader.instantiate_glb("res://resources/models/hero_head.glb")
	head_pivot.add_child(head_glb)
	_body_mats.append_array(ModelLoader.make_unique_materials(head_glb))

	# Organic tapered legs + rounded cuffed adventurer boots (.glb!)
	left_leg = Node3D.new()
	left_leg.position = Vector3(-0.14, -0.16, 0.0)
	body_pivot.add_child(left_leg)
	var ll_u := ModelLoader.instantiate_glb("res://resources/models/hero_limb.glb")
	ll_u.scale = Vector3(1.18, 1.12, 1.18)
	left_leg.add_child(ll_u)
	var ll_b := ModelLoader.instantiate_glb("res://resources/models/hero_limb.glb")
	ll_b.position = Vector3(0, -0.30, 0.02)
	ll_b.scale = Vector3(1.08, 1.06, 1.16)
	left_leg.add_child(ll_b)
	var lboot := ModelLoader.instantiate_glb("res://resources/models/hero_boot.glb")
	lboot.position = Vector3(0, -0.74, 0.02)
	left_leg.add_child(lboot)

	right_leg = Node3D.new()
	right_leg.position = Vector3(0.14, -0.16, 0.0)
	body_pivot.add_child(right_leg)
	var rl_u := ModelLoader.instantiate_glb("res://resources/models/hero_limb.glb")
	rl_u.scale = Vector3(1.18, 1.12, 1.18)
	right_leg.add_child(rl_u)
	var rl_b := ModelLoader.instantiate_glb("res://resources/models/hero_limb.glb")
	rl_b.position = Vector3(0, -0.30, 0.02)
	rl_b.scale = Vector3(1.08, 1.06, 1.16)
	right_leg.add_child(rl_b)
	var rboot := ModelLoader.instantiate_glb("res://resources/models/hero_boot.glb")
	rboot.position = Vector3(0, -0.74, 0.02)
	right_leg.add_child(rboot)

	# Smooth organic arms & forearms (.glb)
	left_arm = Node3D.new()
	left_arm.position = Vector3(-0.34, 0.46, 0.0)
	spine_pivot.add_child(left_arm)
	var la_u := ModelLoader.instantiate_glb("res://resources/models/hero_limb.glb")
	la_u.scale = Vector3(0.95, 0.96, 0.95)
	left_arm.add_child(la_u)
	left_forearm = Node3D.new()
	left_forearm.position = Vector3(0.0, -0.28, 0.0)
	left_arm.add_child(left_forearm)
	var la_f := ModelLoader.instantiate_glb("res://resources/models/hero_limb.glb")
	la_f.scale = Vector3(0.86, 0.92, 0.86)
	left_forearm.add_child(la_f)
	var lhand := MeshInstance3D.new(); var lhs := SphereMesh.new(); lhs.radius = 0.082; lhs.height = 0.164
	lhand.mesh = lhs; lhand.position = Vector3(0, -0.29, 0); lhand.material_override = skin_mat
	left_forearm.add_child(lhand)

	right_arm = Node3D.new()
	right_arm.position = Vector3(0.34, 0.46, 0.0)
	spine_pivot.add_child(right_arm)
	var ra_u := ModelLoader.instantiate_glb("res://resources/models/hero_limb.glb")
	ra_u.scale = Vector3(0.95, 0.96, 0.95)
	right_arm.add_child(ra_u)
	right_forearm = Node3D.new()
	right_forearm.position = Vector3(0.0, -0.28, 0.0)
	right_arm.add_child(right_forearm)
	var ra_f := ModelLoader.instantiate_glb("res://resources/models/hero_limb.glb")
	ra_f.scale = Vector3(0.86, 0.92, 0.86)
	right_forearm.add_child(ra_f)
	var rhand := MeshInstance3D.new(); var rhs := SphereMesh.new(); rhs.radius = 0.082; rhs.height = 0.164
	rhand.mesh = rhs; rhand.position = Vector3(0, -0.29, 0); rhand.material_override = skin_mat
	right_forearm.add_child(rhand)

	sword_pivot = Node3D.new()
	sword_pivot.position = Vector3(0.0, -0.28, 0.03)
	right_forearm.add_child(sword_pivot)

	# Wrapped hilt, pommel, sculpted flared crossguard
	_add_box(sword_pivot, Vector3(0.075, 0.28, 0.075), Vector3(0, -0.02, 0), belt_mat)
	var pommel := MeshInstance3D.new(); var pms := SphereMesh.new(); pms.radius = 0.072; pms.height = 0.144
	pommel.mesh = pms; pommel.position = Vector3(0, -0.17, 0); pommel.material_override = _trim_mat
	sword_pivot.add_child(pommel)
	_add_box(sword_pivot, Vector3(0.44, 0.075, 0.13), Vector3(0, 0.13, 0), _trim_mat)
	_add_box(sword_pivot, Vector3(0.085, 0.13, 0.085), Vector3(-0.23, 0.15, 0), _trim_mat)
	_add_box(sword_pivot, Vector3(0.085, 0.13, 0.085), Vector3(0.23, 0.15, 0), _trim_mat)

	_blade_mat = StandardMaterial3D.new()
	_blade_mat.albedo_color = Color(0.88, 0.93, 0.98)
	_blade_mat.metallic = 0.94
	_blade_mat.roughness = 0.12
	_blade_mat.clearcoat_enabled = true
	_blade_mat.clearcoat = 0.92
	_blade_mat.clearcoat_roughness = 0.08

	_glow_mat = StandardMaterial3D.new()
	_glow_mat.albedo_color = Color(0.55, 0.92, 1.0, 0.34)
	_glow_mat.emission_enabled = true
	_glow_mat.emission = Color(0.55, 0.92, 1.0)
	_glow_mat.emission_energy_multiplier = 2.0
	_glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glow_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD

	var sculpted := _build_sculpted_blade()
	sword_blade = MeshInstance3D.new()
	sword_blade.mesh = sculpted
	sword_blade.material_override = _blade_mat
	sword_pivot.add_child(sword_blade)

	sword_glow = MeshInstance3D.new()
	sword_glow.mesh = sculpted
	sword_glow.scale = Vector3(1.36, 1.04, 1.38)
	sword_glow.material_override = _glow_mat
	sword_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sword_pivot.add_child(sword_glow)

	# Orbiting elemental crest wisp
	wisp_pivot = Node3D.new()
	wisp_pivot.position = Vector3(0.0, 1.25, 0.0)
	add_child(wisp_pivot)
	wisp_mesh = MeshInstance3D.new()
	var ws := SphereMesh.new(); ws.radius = 0.12; ws.height = 0.24
	wisp_mesh.mesh = ws; wisp_mesh.position = Vector3(0.85, 0.2, 0.15)
	wisp_mesh.visible = false
	wisp_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wisp_pivot.add_child(wisp_mesh)


func _apply_heroic_idle_pose() -> void:
	# Right-hand-rule verified: rx=-0.38 tilts arm slightly forward; sx=+0.78 holds blade proudly up-forward!
	spine_pivot.rotation = Vector3(0.03, 0.08, 0.0)
	right_arm.rotation = Vector3(-0.36, -0.06, -0.14)
	right_forearm.rotation = Vector3(-0.56, 0.0, 0.0)
	sword_pivot.rotation = Vector3(1.22, 0.0, 0.0) # net blade pitch ~+0.30 rad (up & proudly forward!)
	left_arm.rotation = Vector3(0.12, 0.0, 0.14)
	left_forearm.rotation = Vector3(-0.32, 0.0, 0.0)
	cape_pivot.rotation = Vector3(0.14, 0.0, 0.0)


func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new(); b.size = size
	m.mesh = b; m.position = pos; m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(m)
	return m


func refresh_equipment() -> void:
	if _blade_mat == null:
		return
	var w := GameData.get_weapon(GameState.equipped_weapon)
	var a := GameData.get_armor(GameState.equipped_armor)
	var bc := GameData.parse_color(str(w.get("color", "#cfd8dc")))
	var gc := GameData.parse_color(str(w.get("glow", "#64d8ff")))
	var reach := float(w.get("reach", 1.65))
	var scale_len := clampf(reach / 1.65, 0.96, 1.48)
	var scale_w := 1.0 + float(w.get("tier", 1) - 1) * 0.12
	sword_blade.scale = Vector3(scale_w, scale_len, 1.0)
	sword_glow.scale = Vector3(scale_w * 1.36, scale_len * 1.04, 1.38)
	_blade_mat.albedo_color = bc
	_glow_mat.albedo_color = Color(gc.r, gc.g, gc.b, 0.36)
	_glow_mat.emission = gc
	_slash_mat.albedo_color = Color(gc.r, gc.g, gc.b, _slash_mat.albedo_color.a)

	_tunic_mat.albedo_color = GameData.parse_color(str(a.get("color", "#2b5876")))
	_trim_mat.albedo_color = GameData.parse_color(str(a.get("trim", "#d4af37")))
	if _body_mats.size() >= 1:
		var tier := int(a.get("tier", 1))
		_body_mats[0].albedo_color = Color.WHITE if tier == 1 else GameData.parse_color(str(a.get("color", "#546e7a"))).lightened(0.32)

	if GameState.weapon_crest != "":
		var cc := GameData.parse_color(str(GameData.get_crest(GameState.weapon_crest).get("color", "#ff7043")))
		wisp_mesh.visible = true
		wisp_mesh.material_override = ProceduralTextures.get_emissive_material(cc, 2.2)
		_glow_mat.emission = gc.lerp(cc, 0.5)
		_slash_mat.albedo_color = Color(gc.lerp(cc, 0.5).r, gc.lerp(cc, 0.5).g, gc.lerp(cc, 0.5).b, _slash_mat.albedo_color.a)
	else:
		wisp_mesh.visible = false


func trigger_swing(kind: int, duration: float = 0.31) -> void:
	_swing_kind = kind
	_swing_time = 0.0
	_swing_dur = duration
	slash_arc.visible = true


func trigger_hurt_flash() -> void:
	_flash_timer = 0.18


func update_pose(delta: float, vel: Vector3, on_ground: bool, facing: float, is_casting: bool, is_dead: bool, invuln: float, double_jump_spin: float) -> void:
	_anim_time += delta
	var target_yaw := PI * 0.5 if facing >= 0.0 else -PI * 0.5
	root_pivot.rotation.y = lerp_angle(root_pivot.rotation.y, target_yaw, minf(1.0, delta * 22.0))

	if _flash_timer > 0.0:
		_flash_timer -= delta
		if not _flash_on:
			_flash_on = true
			ModelLoader.set_flash(_body_mats, true, Color(1.0, 0.25, 0.25), 1.5)
	elif _flash_on:
		_flash_on = false
		ModelLoader.set_flash(_body_mats, false)
	root_pivot.visible = true if invuln <= 0.0 or is_dead else (int(_anim_time * 24.0) % 2 == 0)

	if wisp_mesh.visible:
		wisp_pivot.rotation.y += delta * 2.8
		wisp_mesh.position.y = 0.2 + sin(_anim_time * 4.5) * 0.14

	if is_dead:
		body_pivot.rotation.x = lerpf(body_pivot.rotation.x, -PI * 0.48, delta * 8.0)
		body_pivot.position.y = lerpf(body_pivot.position.y, 0.34, delta * 8.0)
		slash_arc.visible = false
		return

	var spd := absf(vel.x)
	var run_ratio := clampf(spd / 8.4, 0.0, 1.35)

	if double_jump_spin > 0.0:
		body_pivot.rotation.x = double_jump_spin * TAU
	else:
		body_pivot.rotation.x = lerpf(body_pivot.rotation.x, run_ratio * 0.12 if on_ground else clampf(-vel.y * 0.02, -0.2, 0.2), delta * 14.0)

	if on_ground and spd > 0.6:
		var cycle := _anim_time * 14.2 * clampf(run_ratio, 0.65, 1.35)
		left_leg.rotation.x = sin(cycle) * 0.80 * run_ratio
		right_leg.rotation.x = -sin(cycle) * 0.80 * run_ratio
		body_pivot.position.y = 0.9 + absf(cos(cycle)) * 0.08 * run_ratio
		cape_pivot.rotation.x = lerpf(cape_pivot.rotation.x, 0.64 * run_ratio + sin(cycle * 2.0) * 0.09, delta * 14.0)
		_step_accum += delta * spd
		if _step_accum >= 2.75:
			_step_accum = 0.0
			AudioManager.play_sfx("step", 0.14)
	elif on_ground:
		var breath := sin(_anim_time * 2.6)
		left_leg.rotation.x = lerpf(left_leg.rotation.x, -0.18 if _swing_kind > 0 else -0.05, delta * 16.0)
		right_leg.rotation.x = lerpf(right_leg.rotation.x, 0.24 if _swing_kind > 0 else 0.08, delta * 16.0)
		body_pivot.position.y = 0.9 + breath * 0.022
		cape_pivot.rotation.x = lerpf(cape_pivot.rotation.x, 0.16 + breath * 0.05, delta * 10.0)
	else:
		left_leg.rotation.x = lerpf(left_leg.rotation.x, -0.45 if vel.y > 0.0 else 0.28, delta * 12.0)
		right_leg.rotation.x = lerpf(right_leg.rotation.x, 0.36 if vel.y > 0.0 else -0.22, delta * 12.0)
		body_pivot.position.y = lerpf(body_pivot.position.y, 0.95, delta * 12.0)
		cape_pivot.rotation.x = lerpf(cape_pivot.rotation.x, 0.9 if vel.y < 0.0 else 0.4, delta * 12.0)

	# Upper body multi-joint sword choreography (right-hand-rule verified so blade sweeps prominently IN FRONT!)
	if _swing_kind > 0:
		_swing_time += delta
		var p := clampf(_swing_time / _swing_dur, 0.0, 1.0)
		var whip := 0.0
		if p < 0.16:
			whip = -0.18 * (p / 0.16)
		elif p < 0.58:
			var t := (p - 0.16) / 0.42
			whip = lerpf(-0.18, 1.06, 1.0 - pow(1.0 - t, 3.0))
		else:
			var t := (p - 0.58) / 0.42
			whip = lerpf(1.06, 0.94, t)

		var arc_alpha := 0.0
		if p >= 0.10 and p <= 0.78:
			arc_alpha = sin(((p - 0.10) / 0.68) * PI)

		var w_reach := float(GameData.get_weapon(GameState.equipped_weapon).get("reach", 1.65))
		var arc_s := clampf(w_reach / 1.65, 0.96, 1.48)
		slash_arc.position = Vector3(facing * 0.46, 1.05, 0.28)

		if _swing_kind == 1:
			# Combo 1: High overhead -> bold forward diagonal cleave (blade extends straight into blazing cyan crescent!)
			spine_pivot.rotation = Vector3(lerpf(-0.14, 0.22, whip), lerpf(-0.35, 0.42, whip), 0.0)
			right_arm.rotation = Vector3(lerpf(-2.65, -0.82, whip), lerpf(-0.15, 0.22, whip), -0.16)
			right_forearm.rotation = Vector3(lerpf(-0.55, -0.05, whip), 0.0, 0.0)
			sword_pivot.rotation = Vector3(lerpf(2.25, 2.72, whip), 0.0, 0.0)
			left_arm.rotation = Vector3(lerpf(-0.4, 0.55, whip), 0.0, 0.22)
			left_forearm.rotation = Vector3(-0.35, 0.0, 0.0)
			cape_pivot.rotation.y = lerpf(0.24, -0.36, whip)
			slash_arc.scale = Vector3(facing * arc_s, arc_s, 1.0)
			slash_arc.rotation = Vector3(0.0, 0.0, facing * lerpf(0.32, -0.38, whip))
		elif _swing_kind == 2:
			# Combo 2: Low forward sweep -> soaring rising cleave!
			spine_pivot.rotation = Vector3(lerpf(0.18, -0.14, whip), lerpf(0.45, -0.38, whip), 0.0)
			right_arm.rotation = Vector3(lerpf(-0.52, -2.25, whip), lerpf(0.28, -0.18, whip), -0.18)
			right_forearm.rotation = Vector3(lerpf(-0.1, -0.32, whip), 0.0, 0.0)
			sword_pivot.rotation = Vector3(lerpf(2.65, 2.55, whip), 0.0, 0.0)
			left_arm.rotation = Vector3(lerpf(0.55, -0.42, whip), 0.0, 0.20)
			left_forearm.rotation = Vector3(-0.25, 0.0, 0.0)
			cape_pivot.rotation.y = lerpf(-0.36, 0.30, whip)
			slash_arc.scale = Vector3(facing * arc_s * 1.12, -arc_s * 1.06, 1.0)
			slash_arc.rotation = Vector3(0.0, 0.0, facing * lerpf(-0.30, 0.36, whip))
		elif _swing_kind == 3:
			# Combo 3: Heroic leaping finisher cleave with HUGE blazing crescent!
			spine_pivot.rotation = Vector3(lerpf(-0.28, 0.32, whip), lerpf(-0.52, 0.55, whip), 0.0)
			right_arm.rotation = Vector3(lerpf(-2.85, -0.68, whip), lerpf(-0.18, 0.25, whip), -0.20)
			right_forearm.rotation = Vector3(lerpf(-0.62, 0.0, whip), 0.0, 0.0)
			sword_pivot.rotation = Vector3(lerpf(2.35, 2.75, whip), 0.0, 0.0)
			left_arm.rotation = Vector3(lerpf(-0.6, 0.72, whip), 0.0, 0.26)
			left_forearm.rotation = Vector3(-0.2, 0.0, 0.0)
			slash_arc.scale = Vector3(facing * arc_s * 1.32, arc_s * 1.28, 1.0)
			slash_arc.rotation = Vector3(0.0, 0.0, facing * lerpf(0.38, -0.46, whip))
		else:
			# Air Slash
			spine_pivot.rotation = Vector3(lerpf(-0.12, 0.22, whip), lerpf(-0.32, 0.42, whip), 0.0)
			right_arm.rotation = Vector3(lerpf(-2.55, -0.78, whip), 0.14, -0.16)
			right_forearm.rotation = Vector3(lerpf(-0.48, 0.0, whip), 0.0, 0.0)
			sword_pivot.rotation = Vector3(lerpf(2.35, 2.72, whip), 0.0, 0.0)
			left_arm.rotation = Vector3(-0.55, 0.0, 0.22)
			slash_arc.scale = Vector3(facing * arc_s * 1.12, arc_s * 1.10, 1.0)
			slash_arc.rotation = Vector3(0.0, 0.0, facing * lerpf(0.28, -0.42, whip))

		_slash_mat.albedo_color.a = clampf(arc_alpha * 1.15, 0.0, 1.0)
		_slash_core_mat.albedo_color.a = clampf(arc_alpha * 0.95, 0.0, 1.0)
		slash_arc.visible = arc_alpha > 0.02
		if _swing_time >= _swing_dur:
			_swing_kind = 0
			slash_arc.visible = false
	elif is_casting:
		spine_pivot.rotation = spine_pivot.rotation.lerp(Vector3(0.08, 0.20, 0.0), delta * 14.0)
		right_arm.rotation = right_arm.rotation.lerp(Vector3(-1.45, 0.0, -0.14), delta * 18.0)
		right_forearm.rotation = right_forearm.rotation.lerp(Vector3(-0.22, 0.0, 0.0), delta * 16.0)
		left_arm.rotation = left_arm.rotation.lerp(Vector3(-1.25, 0.0, 0.14), delta * 16.0)
		sword_pivot.rotation = sword_pivot.rotation.lerp(Vector3(1.6, 0.0, 0.0), delta * 16.0)
		slash_arc.visible = false
	else:
		var swing_cycle := sin(_anim_time * 14.2 * clampf(run_ratio, 0.65, 1.35)) * run_ratio if (on_ground and spd > 0.6) else 0.0
		var idle_bob := sin(_anim_time * 2.6) * 0.04
		spine_pivot.rotation = spine_pivot.rotation.lerp(Vector3(0.06 * run_ratio + idle_bob * 0.3, 0.08 + swing_cycle * 0.1, 0.0), delta * 12.0)
		# Heroic battle-ready guard: blade clearly held UP & FORWARD (never poking sideways through waist!)
		right_arm.rotation = right_arm.rotation.lerp(Vector3(-0.36 + swing_cycle * 0.36 + idle_bob, -0.06, -0.14), delta * 12.0)
		right_forearm.rotation = right_forearm.rotation.lerp(Vector3(-0.56, 0.0, 0.0), delta * 12.0)
		sword_pivot.rotation = sword_pivot.rotation.lerp(Vector3(1.22 if spd < 0.6 else 1.48, 0.0, 0.0), delta * 12.0)
		left_arm.rotation = left_arm.rotation.lerp(Vector3((0.12 - swing_cycle * 0.50) if on_ground else -0.50, 0.0, 0.14), delta * 12.0)
		left_forearm.rotation = left_forearm.rotation.lerp(Vector3(-0.32, 0.0, 0.0), delta * 12.0)
		cape_pivot.rotation.y = lerpf(cape_pivot.rotation.y, 0.0, delta * 10.0)
		slash_arc.visible = false
