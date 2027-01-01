class_name WorldDecor
extends RefCounted
## Rich 2.5D architectural & environmental dressing (timbered cottages, sculpted trees, pines, mullioned windows, soft fireflies).


static func add_cottage(parent: Node3D, pos: Vector3, wall_col: Color, roof_col: Color, width: float = 5.4, height: float = 3.8) -> void:
	var root := Node3D.new()
	root.position = Vector3(pos.x, pos.y, -2.15)
	var wm := ProceduralTextures.get_simple_material(wall_col, 0.86)
	var rm := ProceduralTextures.get_simple_material(roof_col, 0.72)
	var tm := ProceduralTextures.get_simple_material(Color(0.24, 0.15, 0.09), 0.86)
	var stone_m := ProceduralTextures.get_ground_material("ruins", false)
	var win_glow := ProceduralTextures.get_emissive_material(Color(1.0, 0.80, 0.38), 1.65)

	# Carved stone foundation plinth
	var found := MeshInstance3D.new(); var fb := BoxMesh.new(); fb.size = Vector3(width + 0.34, 0.56, 3.24)
	found.mesh = fb; found.position.y = 0.28; found.material_override = stone_m; root.add_child(found)

	# Plaster main house body
	var body := MeshInstance3D.new(); var bb := BoxMesh.new(); bb.size = Vector3(width, height, 3.0)
	body.mesh = bb; body.position.y = height * 0.5 + 0.35; body.material_override = wm; root.add_child(body)

	# Timber corner pillars & horizontal cross-beams (medieval Tudor realism!)
	for cx in [-width * 0.5, width * 0.5]:
		var beam := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.24, height + 0.12, 3.16)
		beam.mesh = bm; beam.position = Vector3(cx, height * 0.5 + 0.35, 0.0); beam.material_override = tm; root.add_child(beam)
	for by in [height * 0.98 + 0.35, height * 0.42 + 0.35]:
		var hbeam := MeshInstance3D.new(); var hbm := BoxMesh.new(); hbm.size = Vector3(width + 0.28, 0.18, 3.16)
		hbeam.mesh = hbm; hbeam.position = Vector3(0.0, by, 0.0); hbeam.material_override = tm; root.add_child(hbeam)

	# Pitched overhanging roof with dark fascia trim & ridge cap + stone chimney!
	var roof := MeshInstance3D.new(); var pm := PrismMesh.new(); pm.size = Vector3(width + 1.55, 2.35, 3.95)
	roof.mesh = pm; roof.position.y = height + 1.46; roof.material_override = rm; root.add_child(roof)

	var eave := MeshInstance3D.new(); var em := BoxMesh.new(); em.size = Vector3(width + 1.65, 0.18, 4.02)
	eave.mesh = em; eave.position.y = height + 0.36; eave.material_override = tm; root.add_child(eave)

	var chim := MeshInstance3D.new(); var chm := BoxMesh.new(); chm.size = Vector3(0.76, 2.2, 0.76)
	chim.mesh = chm; chim.position = Vector3(-width * 0.28, height + 1.85, -0.55); chim.material_override = stone_m; root.add_child(chim)
	var chim_cap := MeshInstance3D.new(); var ccm := BoxMesh.new(); ccm.size = Vector3(0.96, 0.16, 0.96)
	chim_cap.mesh = ccm; chim_cap.position = Vector3(-width * 0.28, height + 2.98, -0.55); chim_cap.material_override = stone_m; root.add_child(chim_cap)

	# Recessed mullioned warm glowing windows with wooden frames, sills & shutters!
	for wx in [-width * 0.31, width * 0.31]:
		var wg := MeshInstance3D.new(); var wgm := BoxMesh.new(); wgm.size = Vector3(0.84, 0.96, 0.12)
		wg.mesh = wgm; wg.position = Vector3(wx, height * 0.62 + 0.35, 1.50); wg.material_override = win_glow; root.add_child(wg)
		# Mullion crossbars
		var mv := MeshInstance3D.new(); var mvm := BoxMesh.new(); mvm.size = Vector3(0.08, 1.04, 0.18)
		mv.mesh = mvm; mv.position = Vector3(wx, height * 0.62 + 0.35, 1.53); mv.material_override = tm; root.add_child(mv)
		var mh := MeshInstance3D.new(); var mhm := BoxMesh.new(); mhm.size = Vector3(0.92, 0.08, 0.18)
		mh.mesh = mhm; mh.position = Vector3(wx, height * 0.62 + 0.35, 1.53); mh.material_override = tm; root.add_child(mh)
		# Window sill (exact bottom edge), top lintel & outer shutters!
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


static func add_lantern(parent: Node3D, pos: Vector3, color: Color = Color(1.0, 0.80, 0.36), energy: float = 1.5, rng: float = 8.0) -> void:
	var lt_node := ModelLoader.instantiate_glb("res://resources/models/prop_lantern.glb")
	lt_node.position = Vector3(pos.x, 0.0, pos.z)
	var mats := ModelLoader.make_unique_materials(lt_node)
	if mats.size() >= 2:
		mats[1].albedo_color = color
		mats[1].emission_enabled = true
		mats[1].emission = color
		mats[1].emission_energy_multiplier = 2.4
	parent.add_child(lt_node)
	if GraphicsManager.current_preset >= GraphicsManager.PRESET_MEDIUM:
		var lt := OmniLight3D.new()
		lt.position = Vector3(pos.x, 3.05, pos.z + 0.15)
		lt.light_color = color
		lt.light_energy = energy
		lt.omni_range = rng
		parent.add_child(lt)


static func add_prop_model(parent: Node3D, glb_name: String, pos: Vector3, scale_v: Vector3 = Vector3.ONE, rot_y: float = 0.0) -> Node3D:
	var n := ModelLoader.instantiate_glb("res://resources/models/" + glb_name)
	n.position = pos
	n.scale = scale_v
	n.rotation.y = rot_y
	parent.add_child(n)
	return n


static func add_stone_arch(parent: Node3D, pos: Vector3, col: Color = Color(0.36, 0.38, 0.36), width: float = 4.2, height: float = 4.6) -> void:
	var root := Node3D.new()
	root.position = Vector3(pos.x, pos.y, -1.8)
	var mat := ProceduralTextures.get_ground_material("ruins", false)
	for sx in [-width * 0.5, width * 0.5]:
		var p := MeshInstance3D.new(); var pb := BoxMesh.new(); pb.size = Vector3(0.82, height, 1.05)
		p.mesh = pb; p.position = Vector3(sx, height * 0.5, 0); p.material_override = mat; root.add_child(p)
		var base := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(1.12, 0.45, 1.32)
		base.mesh = bm; base.position = Vector3(sx, 0.22, 0); base.material_override = mat; root.add_child(base)
	var top := MeshInstance3D.new(); var tb := BoxMesh.new(); tb.size = Vector3(width + 1.35, 0.85, 1.30)
	top.mesh = tb; top.position = Vector3(0, height + 0.38, 0); top.material_override = mat; root.add_child(top)
	var _unused := col
	parent.add_child(root)


static func add_crystal_cluster(parent: Node3D, pos: Vector3, color: Color = Color(0.35, 0.88, 1.0), z_off: float = -1.6) -> void:
	var root := Node3D.new(); root.position = Vector3(pos.x, pos.y, z_off)
	var mat := ProceduralTextures.get_emissive_material(color, 1.8, 0.90)
	for cfg in [[0.0, 1.15, 0.0], [0.42, 0.72, -0.24], [-0.38, 0.85, 0.22]]:
		var m := MeshInstance3D.new(); var cm := PrismMesh.new(); cm.size = Vector3(0.45, cfg[1] * 1.4, 0.45)
		m.mesh = cm; m.position = Vector3(cfg[0], cfg[1] * 0.65, 0); m.rotation.z = cfg[2]
		m.material_override = mat; root.add_child(m)
	parent.add_child(root)


static func add_gravestone(parent: Node3D, pos: Vector3, z_off: float = -1.4) -> void:
	var root := Node3D.new(); root.position = Vector3(pos.x, pos.y, z_off)
	var mat := ProceduralTextures.get_ground_material("graveyard", false)
	var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.76, 1.15, 0.24)
	m.mesh = bm; m.position.y = 0.58; m.material_override = mat; root.add_child(m)
	var top := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.38; cm.bottom_radius = 0.38; cm.height = 0.24
	top.mesh = cm; top.position.y = 1.15; top.rotation.x = PI * 0.5; top.material_override = mat; root.add_child(top)
	parent.add_child(root)


static func add_signpost(parent: Node3D, pos: Vector3, text_val: String) -> void:
	var root := Node3D.new(); root.position = Vector3(pos.x, pos.y, -1.05)
	var post := MeshInstance3D.new(); var pb := CylinderMesh.new(); pb.top_radius = 0.08; pb.bottom_radius = 0.11; pb.height = 1.65
	post.mesh = pb; post.position.y = 0.82; post.material_override = ProceduralTextures.get_simple_material(Color(0.32, 0.20, 0.12)); root.add_child(post)
	var board := MeshInstance3D.new(); var bb := BoxMesh.new(); bb.size = Vector3(1.75, 0.56, 0.12)
	board.mesh = bb; board.position.y = 1.42; board.material_override = ProceduralTextures.get_simple_material(Color(0.46, 0.30, 0.17)); root.add_child(board)
	var lbl := Label3D.new(); lbl.text = text_val; lbl.position = Vector3(0, 1.42, 0.09); lbl.font_size = 24; lbl.pixel_size = 0.008; lbl.outline_size = 6; lbl.modulate = Color(1.0, 0.94, 0.80)
	root.add_child(lbl)
	parent.add_child(root)


static func add_ambient_particles(parent: Node3D, center: Vector3, theme: String) -> void:
	var cp := CPUParticles3D.new()
	cp.position = center
	cp.amount = int(round(42.0 * GraphicsManager.particles_multiplier()))
	cp.lifetime = 5.5
	cp.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	cp.emission_box_extents = Vector3(26.0, 9.0, 6.0)
	var qm := QuadMesh.new(); qm.size = Vector2(0.28, 0.28)
	cp.mesh = qm
	var col := Color(1.0, 0.92, 0.56, 0.72)
	var grav := Vector3(0.0, -0.18, 0.0)
	match theme:
		"snow", "ice_castle": col = Color(0.92, 0.97, 1.0, 0.78); grav = Vector3(-0.6, -2.0, 0.0)
		"castle": col = Color(1.0, 0.52, 0.20, 0.82); grav = Vector3(0.2, 1.1, 0.0)
		"cave": col = Color(0.45, 0.92, 1.0, 0.68); grav = Vector3(0.0, 0.16, 0.0)
		"sanctum": col = Color(0.85, 0.58, 1.0, 0.78); grav = Vector3(0.0, 0.32, 0.0)
		"graveyard": col = Color(0.72, 0.68, 0.96, 0.56); grav = Vector3(0.3, 0.14, 0.0)
		"interior": col = Color(1.0, 0.82, 0.44, 0.58); grav = Vector3(0.08, 0.24, 0.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ProceduralTextures.get_glow_dot_texture()
	mat.albedo_color = col
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cp.material_override = mat
	cp.gravity = grav
	cp.initial_velocity_min = 0.15
	cp.initial_velocity_max = 0.65
	cp.scale_amount_min = 0.45
	cp.scale_amount_max = 1.25
	cp.emitting = true
	parent.add_child(cp)
