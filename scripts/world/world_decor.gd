class_name WorldDecor
extends RefCounted
## Rich 2.5D architectural & biome dressing across all 11 zones of Vaeloria.


static func add_cottage(parent: Node3D, pos: Vector3, wall_col: Color, roof_col: Color, width: float = 5.4, height: float = 3.8) -> void:
	var root := Node3D.new()
	root.position = Vector3(pos.x, pos.y, -2.15)
	var wm := ProceduralTextures.get_simple_material(wall_col, 0.86)
	var rm := ProceduralTextures.get_simple_material(roof_col, 0.72)
	var tm := ProceduralTextures.get_simple_material(Color(0.24, 0.15, 0.09), 0.86)
	var stone_m := ProceduralTextures.get_ground_material("ruins", false)
	var win_glow := ProceduralTextures.get_emissive_material(Color(1.0, 0.80, 0.38), 1.65)

	var found := MeshInstance3D.new(); var fb := BoxMesh.new(); fb.size = Vector3(width + 0.34, 0.56, 3.24)
	found.mesh = fb; found.position.y = 0.28; found.material_override = stone_m; root.add_child(found)

	var body := MeshInstance3D.new(); var bb := BoxMesh.new(); bb.size = Vector3(width, height, 3.0)
	body.mesh = bb; body.position.y = height * 0.5 + 0.35; body.material_override = wm; root.add_child(body)

	for cx in [-width * 0.5, width * 0.5]:
		var beam := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.24, height + 0.12, 3.16)
		beam.mesh = bm; beam.position = Vector3(cx, height * 0.5 + 0.35, 0.0); beam.material_override = tm; root.add_child(beam)
	for by in [height * 0.98 + 0.35, height * 0.42 + 0.35]:
		var hbeam := MeshInstance3D.new(); var hbm := BoxMesh.new(); hbm.size = Vector3(width + 0.28, 0.18, 3.16)
		hbeam.mesh = hbm; hbeam.position = Vector3(0.0, by, 0.0); hbeam.material_override = tm; root.add_child(hbeam)

	var roof := MeshInstance3D.new(); var pm := PrismMesh.new(); pm.size = Vector3(width + 1.55, 2.35, 3.95)
	roof.mesh = pm; roof.position.y = height + 1.46; roof.material_override = rm; root.add_child(roof)

	var eave := MeshInstance3D.new(); var em := BoxMesh.new(); em.size = Vector3(width + 1.65, 0.18, 4.02)
	eave.mesh = em; eave.position.y = height + 0.36; eave.material_override = tm; root.add_child(eave)

	var chim := MeshInstance3D.new(); var chm := BoxMesh.new(); chm.size = Vector3(0.76, 2.2, 0.76)
	chim.mesh = chm; chim.position = Vector3(-width * 0.28, height + 1.85, -0.55); chim.material_override = stone_m; root.add_child(chim)
	var chim_cap := MeshInstance3D.new(); var ccm := BoxMesh.new(); ccm.size = Vector3(0.96, 0.16, 0.96)
	chim_cap.mesh = ccm; chim_cap.position = Vector3(-width * 0.28, height + 2.98, -0.55); chim_cap.material_override = stone_m; root.add_child(chim_cap)

	for wx in [-width * 0.31, width * 0.31]:
		var wg := MeshInstance3D.new(); var wgm := BoxMesh.new(); wgm.size = Vector3(0.84, 0.96, 0.12)
		wg.mesh = wgm; wg.position = Vector3(wx, height * 0.62 + 0.35, 1.50); wg.material_override = win_glow; root.add_child(wg)
		var mv := MeshInstance3D.new(); var mvm := BoxMesh.new(); mvm.size = Vector3(0.08, 1.04, 0.18)
		mv.mesh = mvm; mv.position = Vector3(wx, height * 0.62 + 0.35, 1.53); mv.material_override = tm; root.add_child(mv)
		var mh := MeshInstance3D.new(); var mhm := BoxMesh.new(); mhm.size = Vector3(0.92, 0.08, 0.18)
		mh.mesh = mhm; mh.position = Vector3(wx, height * 0.62 + 0.35, 1.53); mh.material_override = tm; root.add_child(mh)
		var sill := MeshInstance3D.new(); var sm := BoxMesh.new(); sm.size = Vector3(1.14, 0.12, 0.32)
		sill.mesh = sm; sill.position = Vector3(wx, height * 0.62 - 0.50 + 0.35, 1.58); sill.material_override = tm; root.add_child(sill)
		var lintel := MeshInstance3D.new(); var lm := BoxMesh.new(); lm.size = Vector3(1.08, 0.11, 0.24)
		lintel.mesh = lm; lintel.position = Vector3(wx, height * 0.62 + 0.50 + 0.35, 1.56); lintel.material_override = tm; root.add_child(lintel)
		for sx in [-0.52, 0.52]:
			var shut := MeshInstance3D.new(); var shm := BoxMesh.new(); shm.size = Vector3(0.24, 1.00, 0.10)
			shut.mesh = shm; shut.position = Vector3(wx + sx, height * 0.62 + 0.35, 1.54); shut.material_override = ProceduralTextures.get_simple_material(roof_col.darkened(0.22), 0.78); root.add_child(shut)

	parent.add_child(root)


static func add_tree(parent: Node3D, pos: Vector3, scale_v: float = 1.0, foliage_col: Color = Color(0.18, 0.50, 0.24), z_off: float = -2.4, use_pine: bool = false) -> void:
	var model_path := "res://resources/models/prop_pine.glb" if use_pine else "res://resources/models/prop_tree.glb"
	var root := ModelLoader.instantiate_glb(model_path)
	root.position = Vector3(pos.x, pos.y, z_off)
	root.scale = Vector3.ONE * scale_v
	if foliage_col != Color(0.18, 0.50, 0.24):
		var mats := ModelLoader.make_unique_materials(root)
		if mats.size() >= 2:
			mats[1].albedo_color = foliage_col.lightened(0.45)
	parent.add_child(root)


static func add_dead_tree(parent: Node3D, pos: Vector3, scale_v: float = 1.0, z_off: float = -2.6) -> void:
	# Gnarled leafless silhouette tree with branches anchored DEEP inside the trunk!
	var root := Node3D.new(); root.position = Vector3(pos.x, pos.y, z_off); root.scale = Vector3.ONE * scale_v
	var mat := ProceduralTextures.get_simple_material(Color(0.20, 0.17, 0.22), 0.92)
	var trunk := MeshInstance3D.new(); var tc := CylinderMesh.new(); tc.top_radius = 0.18; tc.bottom_radius = 0.44; tc.height = 4.0
	trunk.mesh = tc; trunk.position.y = 2.0; trunk.material_override = mat; root.add_child(trunk)
	# (attach_y, angle_z, length) — center computed directly from base on trunk axis so ZERO gaps!
	for cfg in [[2.7, 0.72, 2.3], [2.9, -0.64, 2.1], [3.55, 0.36, 1.6], [3.6, -0.42, 1.5]]:
		var attach_y: float = cfg[0]
		var ang: float = cfg[1]
		var ln: float = cfg[2]
		var br := MeshInstance3D.new(); var bc := CylinderMesh.new(); bc.top_radius = 0.035; bc.bottom_radius = 0.13; bc.height = ln
		br.mesh = bc
		br.position = Vector3(-sin(ang) * ln * 0.46, attach_y + cos(ang) * ln * 0.46, 0.0)
		br.rotation.z = ang; br.material_override = mat; root.add_child(br)
	parent.add_child(root)


static func add_lantern(parent: Node3D, pos: Vector3, color: Color = Color(1.0, 0.80, 0.36), energy: float = 1.5, rng: float = 8.0) -> void:
	var lt_node := ModelLoader.instantiate_glb("res://resources/models/prop_lantern.glb")
	lt_node.position = Vector3(pos.x, pos.y, pos.z)
	var mats := ModelLoader.make_unique_materials(lt_node)
	if mats.size() >= 2:
		mats[1].albedo_color = color
		mats[1].emission_enabled = true
		mats[1].emission = color
		mats[1].emission_energy_multiplier = 2.4
	parent.add_child(lt_node)
	if GraphicsManager.current_preset >= GraphicsManager.PRESET_MEDIUM:
		var lt := OmniLight3D.new()
		lt.position = Vector3(pos.x, pos.y + 3.05, pos.z + 0.15)
		lt.light_color = color
		lt.light_energy = energy
		lt.omni_range = rng
		parent.add_child(lt)


static func add_brazier(parent: Node3D, pos: Vector3, flame_col: Color = Color(1.0, 0.54, 0.16), energy: float = 2.2) -> void:
	var root := Node3D.new(); root.position = Vector3(pos.x, pos.y, pos.z)
	var iron := ProceduralTextures.get_simple_material(Color(0.20, 0.20, 0.24), 0.45, 0.78)
	var ped := MeshInstance3D.new(); var pm := CylinderMesh.new(); pm.top_radius = 0.24; pm.bottom_radius = 0.36; pm.height = 1.25
	ped.mesh = pm; ped.position.y = 0.62; ped.material_override = iron; root.add_child(ped)
	var bowl := MeshInstance3D.new(); var bm := CylinderMesh.new(); bm.top_radius = 0.58; bm.bottom_radius = 0.26; bm.height = 0.36
	bowl.mesh = bm; bowl.position.y = 1.38; bowl.material_override = iron; root.add_child(bowl)
	var fl := MeshInstance3D.new(); var fm := CylinderMesh.new(); fm.top_radius = 0.04; fm.bottom_radius = 0.38; fm.height = 0.92; fm.radial_segments = 7
	fl.mesh = fm; fl.position.y = 1.88; fl.material_override = ProceduralTextures.get_emissive_material(flame_col, 2.5)
	fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(fl)
	var tw := fl.create_tween().set_loops()
	tw.tween_property(fl, "scale", Vector3(1.12, 1.18, 1.12), 0.38).set_trans(Tween.TRANS_SINE)
	tw.tween_property(fl, "scale", Vector3(0.92, 0.88, 0.92), 0.36).set_trans(Tween.TRANS_SINE)
	if GraphicsManager.current_preset >= GraphicsManager.PRESET_MEDIUM:
		var lt := OmniLight3D.new(); lt.position = Vector3(0, 2.25, 0.35); lt.light_color = flame_col; lt.light_energy = energy; lt.omni_range = 10.5
		root.add_child(lt)
	parent.add_child(root)


static func add_prop_model(parent: Node3D, glb_name: String, pos: Vector3, scale_v: Vector3 = Vector3.ONE, rot_y: float = 0.0) -> Node3D:
	var n := ModelLoader.instantiate_glb("res://resources/models/" + glb_name)
	n.position = pos
	n.scale = scale_v
	n.rotation.y = rot_y
	parent.add_child(n)
	return n


static func add_stone_arch(parent: Node3D, pos: Vector3, _col: Color = Color(0.36, 0.38, 0.36), width: float = 4.2, height: float = 4.6, theme: String = "ruins") -> void:
	var root := Node3D.new()
	root.position = Vector3(pos.x, pos.y, -1.8)
	var mat := ProceduralTextures.get_ground_material(theme, false)
	for sx in [-width * 0.5, width * 0.5]:
		var p := MeshInstance3D.new(); p.mesh = ProceduralTextures.make_tiled_box_mesh(Vector3(0.84, height, 1.06), 2.8)
		p.position = Vector3(sx, height * 0.5, 0); p.material_override = mat; root.add_child(p)
		var base := MeshInstance3D.new(); base.mesh = ProceduralTextures.make_tiled_box_mesh(Vector3(1.16, 0.45, 1.36), 2.8)
		base.position = Vector3(sx, 0.22, 0); base.material_override = mat; root.add_child(base)
		var cap := MeshInstance3D.new(); cap.mesh = ProceduralTextures.make_tiled_box_mesh(Vector3(1.08, 0.34, 1.28), 2.8)
		cap.position = Vector3(sx, height - 0.14, 0); cap.material_override = mat; root.add_child(cap)
	var top := MeshInstance3D.new(); top.mesh = ProceduralTextures.make_tiled_box_mesh(Vector3(width + 1.45, 0.85, 1.32), 2.8)
	top.position = Vector3(0, height + 0.38, 0); top.material_override = mat; root.add_child(top)
	parent.add_child(root)


static func add_column(parent: Node3D, pos: Vector3, height: float = 5.4, theme: String = "ruins", broken: bool = false, z_off: float = -2.2) -> void:
	var root := Node3D.new(); root.position = Vector3(pos.x, pos.y, z_off)
	var mat := ProceduralTextures.get_ground_material(theme, false)
	var base := MeshInstance3D.new(); var bb := BoxMesh.new(); bb.size = Vector3(1.25, 0.42, 1.25)
	base.mesh = bb; base.position.y = 0.21; base.material_override = mat; root.add_child(base)
	var col := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.42 if not broken else 0.38; cm.bottom_radius = 0.48; cm.height = height; cm.radial_segments = 12
	col.mesh = cm; col.position.y = height * 0.5 + 0.35; col.material_override = mat; root.add_child(col)
	if not broken:
		var cap := MeshInstance3D.new(); var cb := BoxMesh.new(); cb.size = Vector3(1.32, 0.40, 1.32)
		cap.mesh = cb; cap.position.y = height + 0.48; cap.material_override = mat; root.add_child(cap)
	parent.add_child(root)


static func add_banner(parent: Node3D, pos: Vector3, color: Color = Color(0.68, 0.14, 0.20), trim_col: Color = Color(0.92, 0.74, 0.28), z_off: float = -1.95) -> void:
	var root := Node3D.new(); root.position = Vector3(pos.x, pos.y, z_off)
	var rod := MeshInstance3D.new(); var rm := CylinderMesh.new(); rm.top_radius = 0.06; rm.bottom_radius = 0.06; rm.height = 1.65
	rod.mesh = rm; rod.rotation.z = PI * 0.5; rod.position.y = 3.6; rod.material_override = ProceduralTextures.get_simple_material(trim_col, 0.3, 0.78); root.add_child(rod)
	var cloth := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(1.25, 2.75, 0.06)
	cloth.mesh = bm; cloth.position.y = 2.2; cloth.material_override = ProceduralTextures.get_simple_material(color, 0.8); root.add_child(cloth)
	var stripe := MeshInstance3D.new(); var sm := BoxMesh.new(); sm.size = Vector3(0.22, 2.45, 0.08)
	stripe.mesh = sm; stripe.position.y = 2.25; stripe.material_override = ProceduralTextures.get_simple_material(trim_col, 0.4, 0.6); root.add_child(stripe)
	parent.add_child(root)


static func add_crystal_cluster(parent: Node3D, pos: Vector3, color: Color = Color(0.35, 0.88, 1.0), z_off: float = -1.6, scale_v: float = 1.0) -> void:
	var root := Node3D.new(); root.position = Vector3(pos.x, pos.y, z_off); root.scale = Vector3.ONE * scale_v
	var mat := ProceduralTextures.get_emissive_material(color, 0.72, 0.90)
	for cfg in [[0.0, 1.55, 0.0, 0.32], [0.44, 1.02, -0.28, 0.24], [-0.42, 1.18, 0.25, 0.26], [0.18, 0.72, 0.14, 0.19]]:
		var m := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.02; cm.bottom_radius = cfg[3]; cm.height = cfg[1]; cm.radial_segments = 6
		m.mesh = cm; m.position = Vector3(cfg[0], cfg[1] * 0.48, 0); m.rotation.z = cfg[2]
		m.material_override = mat; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(m)
	parent.add_child(root)


static func add_icicles(parent: Node3D, pos: Vector3, span: float = 10.0, color: Color = Color(0.68, 0.94, 1.0)) -> void:
	var mat := ProceduralTextures.get_emissive_material(color, 0.65, 0.85)
	var rng := RandomNumberGenerator.new(); rng.seed = int(pos.x * 13 + pos.y * 7)
	var x := pos.x - span * 0.5
	while x <= pos.x + span * 0.5:
		var h := rng.randf_range(0.75, 2.2)
		var m := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = rng.randf_range(0.18, 0.34); cm.bottom_radius = 0.02; cm.height = h; cm.radial_segments = 6
		m.mesh = cm; m.position = Vector3(x, pos.y - h * 0.5, rng.randf_range(-1.6, -0.5))
		m.material_override = mat; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; parent.add_child(m)
		x += rng.randf_range(0.85, 1.65)


static func add_stalactites(parent: Node3D, start_x: float, end_x: float, ceil_y: float = 10.6) -> void:
	# Natural dark rocky ceiling slab + hanging jagged cave stalactites (NO floating brick cones!)
	var rock_mat := ProceduralTextures.get_simple_material(Color(0.10, 0.14, 0.22), 0.94)
	var span := (end_x - start_x) + 12.0
	var roof := MeshInstance3D.new(); var rbm := BoxMesh.new(); rbm.size = Vector3(span, 3.6, 8.5)
	roof.mesh = rbm; roof.position = Vector3((start_x + end_x) * 0.5, ceil_y + 1.4, -1.6)
	roof.material_override = rock_mat; roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; parent.add_child(roof)
	var rng := RandomNumberGenerator.new(); rng.seed = int(start_x * 19 + end_x * 5)
	var x := start_x
	while x <= end_x:
		var h := rng.randf_range(1.6, 4.0)
		var m := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = rng.randf_range(0.65, 1.35); cm.bottom_radius = 0.08; cm.height = h; cm.radial_segments = 6
		m.mesh = cm; m.position = Vector3(x, ceil_y - h * 0.5, rng.randf_range(-2.6, -0.8))
		m.material_override = rock_mat; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; parent.add_child(m)
		x += rng.randf_range(2.6, 4.4)


static func add_gravestone(parent: Node3D, pos: Vector3, z_off: float = -1.4) -> void:
	var root := Node3D.new(); root.position = Vector3(pos.x, pos.y, z_off)
	var mat := ProceduralTextures.get_ground_material("graveyard", false)
	var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.76, 1.15, 0.24)
	m.mesh = bm; m.position.y = 0.58; m.material_override = mat; root.add_child(m)
	var top := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.38; cm.bottom_radius = 0.38; cm.height = 0.24
	top.mesh = cm; top.position.y = 1.15; top.rotation.x = PI * 0.5; top.material_override = mat; root.add_child(top)
	parent.add_child(root)


static func add_fence_row(parent: Node3D, start_x: float, end_x: float, y_base: float = 0.0, z_off: float = -1.9) -> void:
	var iron := ProceduralTextures.get_simple_material(Color(0.14, 0.14, 0.18), 0.5, 0.72)
	var len_x := end_x - start_x
	var rail := MeshInstance3D.new(); var rbm := BoxMesh.new(); rbm.size = Vector3(len_x, 0.10, 0.08)
	rail.mesh = rbm; rail.position = Vector3((start_x + end_x) * 0.5, y_base + 1.18, z_off); rail.material_override = iron; parent.add_child(rail)
	var rail2 := MeshInstance3D.new(); rail2.mesh = rbm; rail2.position = Vector3((start_x + end_x) * 0.5, y_base + 0.42, z_off); rail2.material_override = iron; parent.add_child(rail2)
	var x := start_x
	while x <= end_x:
		var post := MeshInstance3D.new(); var pm := CylinderMesh.new(); pm.top_radius = 0.03; pm.bottom_radius = 0.04; pm.height = 1.68
		post.mesh = pm; post.position = Vector3(x, y_base + 0.84, z_off); post.material_override = iron; parent.add_child(post)
		x += 0.65


static func add_mausoleum(parent: Node3D, pos: Vector3, z_off: float = -3.0) -> void:
	var root := Node3D.new(); root.position = Vector3(pos.x, pos.y, z_off)
	var st := ProceduralTextures.get_ground_material("graveyard", false)
	var body := MeshInstance3D.new(); var bb := BoxMesh.new(); bb.size = Vector3(4.2, 3.6, 2.8)
	body.mesh = bb; body.position.y = 1.8; body.material_override = st; root.add_child(body)
	var roof := MeshInstance3D.new(); var pm := PrismMesh.new(); pm.size = Vector3(4.8, 1.85, 3.2)
	roof.mesh = pm; roof.position.y = 4.52; roof.material_override = st; root.add_child(roof)
	var door := MeshInstance3D.new(); var db := BoxMesh.new(); db.size = Vector3(1.3, 2.1, 0.25)
	door.mesh = db; door.position = Vector3(0, 1.05, 1.42); door.material_override = ProceduralTextures.get_simple_material(Color(0.08, 0.06, 0.14)); root.add_child(door)
	var glow := MeshInstance3D.new(); var gm := SphereMesh.new(); gm.radius = 0.22; gm.height = 0.44
	glow.mesh = gm; glow.position = Vector3(0, 2.55, 1.48); glow.material_override = ProceduralTextures.get_emissive_material(Color(0.72, 0.48, 1.0), 2.2); root.add_child(glow)
	parent.add_child(root)


static func add_celestial_orb(parent: Node3D, pos: Vector3, radius: float, color: Color, ring_col: Color = Color(0, 0, 0, 0), is_eclipse: bool = false) -> void:
	var orb := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = radius; sm.height = radius * 2.0
	orb.mesh = sm; orb.position = pos
	orb.material_override = ProceduralTextures.get_emissive_material(color, 1.05)
	orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(orb)
	if is_eclipse:
		var core := MeshInstance3D.new(); var cm := SphereMesh.new(); cm.radius = radius * 0.86; cm.height = radius * 1.72
		core.mesh = cm; core.position = pos + Vector3(0.0, 0.0, radius * 0.36)
		core.material_override = ProceduralTextures.get_simple_material(Color(0.04, 0.02, 0.06), 0.98)
		core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(core)
	if ring_col.a > 0.01:
		var r := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = radius * 1.25; tm.outer_radius = radius * 1.38
		r.mesh = tm; r.position = pos; r.rotation = Vector3(0.32, 0.0, 0.22)
		r.material_override = ProceduralTextures.get_emissive_material(ring_col, 1.35, 0.72)
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(r)


static func add_astral_rings(parent: Node3D, center: Vector3) -> void:
	for cfg in [[6.5, Color(0.95, 0.78, 0.34), 0.16, 18.0], [9.2, Color(0.68, 0.48, 1.0), -0.22, -26.0]]:
		var r := MeshInstance3D.new()
		var tm := TorusMesh.new(); tm.inner_radius = cfg[0] - 0.16; tm.outer_radius = cfg[0]
		r.mesh = tm; r.position = center; r.rotation = Vector3(cfg[2], 0.0, 0.18)
		r.material_override = ProceduralTextures.get_emissive_material(cfg[1], 1.7, 0.85)
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(r)
		var tw := r.create_tween().set_loops()
		tw.tween_property(r, "rotation:z", TAU if cfg[3] > 0 else -TAU, absf(cfg[3])).as_relative()


static func add_floating_monolith(parent: Node3D, pos: Vector3, height: float = 4.6, col: Color = Color(0.82, 0.56, 1.0)) -> void:
	var root := Node3D.new(); root.position = pos
	var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(1.15, height, 1.15)
	m.mesh = bm; m.material_override = ProceduralTextures.get_ground_material("sanctum", false); root.add_child(m)
	var rune := MeshInstance3D.new(); var rm := BoxMesh.new(); rm.size = Vector3(0.24, height * 0.68, 1.24)
	rune.mesh = rm; rune.material_override = ProceduralTextures.get_emissive_material(col, 2.2); root.add_child(rune)
	parent.add_child(root)
	var tw := root.create_tween().set_loops()
	tw.tween_property(root, "position:y", pos.y + 0.65, 2.4).set_trans(Tween.TRANS_SINE)
	tw.tween_property(root, "position:y", pos.y - 0.35, 2.4).set_trans(Tween.TRANS_SINE)


static func add_signpost(parent: Node3D, pos: Vector3, text_val: String) -> void:
	var root := Node3D.new(); root.position = Vector3(pos.x, pos.y, -1.05)
	var post := MeshInstance3D.new(); var pb := CylinderMesh.new(); pb.top_radius = 0.08; pb.bottom_radius = 0.11; pb.height = 1.65
	post.mesh = pb; post.position.y = 0.82; post.material_override = ProceduralTextures.get_simple_material(Color(0.32, 0.20, 0.12)); root.add_child(post)
	var board := MeshInstance3D.new(); var bb := BoxMesh.new(); bb.size = Vector3(1.75, 0.56, 0.12)
	board.mesh = bb; board.position.y = 1.42; board.material_override = ProceduralTextures.get_simple_material(Color(0.46, 0.30, 0.17)); root.add_child(board)
	var lbl := Label3D.new(); lbl.text = text_val; lbl.position = Vector3(0, 1.42, 0.09); lbl.font_size = 24; lbl.pixel_size = 0.008; lbl.outline_size = 6; lbl.modulate = Color(1.0, 0.94, 0.80)
	root.add_child(lbl)
	parent.add_child(root)


const VOLUMETRIC_SHAFT_SHADER := """
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

uniform vec4 shaft_color : source_color = vec4(0.85, 0.94, 1.0, 0.14);
uniform float speed = 0.45;

void fragment() {
	// Soft diagonal beam edge fade + gentle vertical dissipation + animated mist shimmer
	float edge = pow(max(0.0, sin(UV.x * 3.14159)), 2.2);
	float top_fade = smoothstep(0.0, 0.18, UV.y);
	float bot_fade = smoothstep(1.0, 0.12, UV.y);
	float drift = 0.80 + 0.20 * sin(UV.y * 8.0 - TIME * speed + UV.x * 4.5);
	float a = edge * top_fade * bot_fade * drift * shaft_color.a;
	ALBEDO = shaft_color.rgb * (0.9 + 0.25 * drift);
	ALPHA = a;
}
"""


static var _cached_shaft_shader: Shader = null
static var _cached_quad_mote: QuadMesh = null
static var _cached_quad_mist: QuadMesh = null


static func add_volumetric_shafts(parent: Node3D, start_x: float, end_x: float, y_top: float, color: Color, count: int = 4, angle_deg: float = -24.0, height: float = 12.5) -> void:
	if GraphicsManager.current_preset == GraphicsManager.PRESET_LOW or count <= 0:
		return
	if _cached_shaft_shader == null:
		_cached_shaft_shader = Shader.new()
		_cached_shaft_shader.code = VOLUMETRIC_SHAFT_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = _cached_shaft_shader
	mat.set_shader_parameter("shaft_color", color)
	mat.set_shader_parameter("speed", 0.52)

	var span := maxf(1.0, end_x - start_x)
	var step := span / float(maxi(1, count - 1)) if count > 1 else 0.0
	for i in range(count):
		var m := MeshInstance3D.new()
		var qm := QuadMesh.new()
		var w := 2.4 + fmod(float(i) * 0.9, 1.8)
		qm.size = Vector2(w, height)
		m.mesh = qm
		var x := start_x + float(i) * step if count > 1 else (start_x + end_x) * 0.5
		m.position = Vector3(x, y_top - height * 0.42, -1.35 - fmod(float(i) * 0.35, 1.2))
		m.rotation_degrees = Vector3(0.0, 0.0, angle_deg + sin(float(i) * 1.7) * 3.5)
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(m)


static func add_ambient_particles(parent: Node3D, center: Vector3, theme: String) -> void:
	var mult := GraphicsManager.particles_multiplier()
	var col := Color(1.0, 0.92, 0.56, 0.76)
	var mist_col := Color(0.85, 0.95, 0.78, 0.06)
	var grav := Vector3(0.0, -0.18, 0.0)
	var mist_grav := Vector3(0.18, 0.04, 0.0)
	match theme:
		"snow", "ice_castle":
			col = Color(0.92, 0.97, 1.0, 0.86); grav = Vector3(-0.85, -2.25, 0.0)
			mist_col = Color(0.76, 0.92, 1.0, 0.07); mist_grav = Vector3(-0.55, -0.22, 0.0)
		"castle":
			col = Color(1.0, 0.50, 0.18, 0.90); grav = Vector3(0.25, 1.38, 0.0)
			mist_col = Color(1.0, 0.34, 0.14, 0.06); mist_grav = Vector3(0.28, 0.42, 0.0)
		"cave":
			col = Color(0.42, 0.94, 1.0, 0.76); grav = Vector3(0.0, 0.22, 0.0)
			mist_col = Color(0.30, 0.76, 0.95, 0.06); mist_grav = Vector3(0.14, 0.08, 0.0)
		"sanctum":
			col = Color(0.88, 0.62, 1.0, 0.84); grav = Vector3(0.0, 0.38, 0.0)
			mist_col = Color(0.68, 0.42, 1.0, 0.07); mist_grav = Vector3(-0.18, 0.16, 0.0)
		"graveyard":
			col = Color(0.76, 0.68, 1.0, 0.66); grav = Vector3(0.36, 0.16, 0.0)
			mist_col = Color(0.56, 0.50, 0.86, 0.07); mist_grav = Vector3(0.32, 0.06, 0.0)
		"interior":
			col = Color(1.0, 0.84, 0.48, 0.64); grav = Vector3(0.08, 0.26, 0.0)
			mist_col = Color(1.0, 0.78, 0.46, 0.05); mist_grav = Vector3(0.06, 0.12, 0.0)

	# Layer 1: Primary crisp glowing biome motes / embers / snow / fireflies
	if _cached_quad_mote == null:
		_cached_quad_mote = QuadMesh.new(); _cached_quad_mote.size = Vector2(0.24, 0.24)
		_cached_quad_mist = QuadMesh.new(); _cached_quad_mist.size = Vector2(1.5, 1.5)
	var cp := CPUParticles3D.new()
	cp.position = center
	cp.amount = int(round(52.0 * mult))
	cp.lifetime = 5.4
	cp.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	cp.emission_box_extents = Vector3(28.0, 9.5, 6.0)
	cp.mesh = _cached_quad_mote
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ProceduralTextures.get_glow_dot_texture()
	mat.albedo_color = col
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cp.material_override = mat
	cp.gravity = grav
	cp.initial_velocity_min = 0.18
	cp.initial_velocity_max = 0.76
	cp.scale_amount_min = 0.40
	cp.scale_amount_max = 1.05
	cp.emitting = true
	parent.add_child(cp)

	# Layer 2: Soft atmospheric background mist wisps (kept deep behind gameplay plane so no bright orb overlaps Kael!)
	if GraphicsManager.current_preset >= GraphicsManager.PRESET_MEDIUM:
		var mist := CPUParticles3D.new()
		mist.position = center + Vector3(0.0, -0.4, -3.8)
		mist.amount = int(round(16.0 * mult))
		mist.lifetime = 8.4
		mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		mist.emission_box_extents = Vector3(30.0, 6.5, 2.5)
		mist.mesh = _cached_quad_mist
		var mat2 := StandardMaterial3D.new()
		mat2.albedo_texture = ProceduralTextures.get_glow_dot_texture()
		mat2.albedo_color = mist_col
		mat2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat2.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat2.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mist.material_override = mat2
		mist.gravity = mist_grav
		mist.initial_velocity_min = 0.08
		mist.initial_velocity_max = 0.30
		mist.scale_amount_min = 0.75
		mist.scale_amount_max = 1.30
		mist.emitting = true
		parent.add_child(mist)
