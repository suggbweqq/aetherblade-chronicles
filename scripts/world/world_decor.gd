class_name WorldDecor
extends RefCounted
## Rich 2.5D environmental dressing: cottages, trees, stone arches, crystals, gravestones, lanterns & ambient particles.


static func add_cottage(parent: Node3D, pos: Vector3, wall_col: Color, roof_col: Color, width: float = 5.4, height: float = 3.8) -> void:
	var root := Node3D.new()
	root.position = Vector3(pos.x, pos.y, -2.2)
	var wm := ProceduralTextures.get_simple_material(wall_col, 0.85)
	var rm := ProceduralTextures.get_simple_material(roof_col, 0.72)
	var tm := ProceduralTextures.get_simple_material(Color(0.28, 0.19, 0.12), 0.85)
	var win := ProceduralTextures.get_emissive_material(Color(1.0, 0.82, 0.42), 1.35)

	var body := MeshInstance3D.new(); var bb := BoxMesh.new(); bb.size = Vector3(width, height, 3.0)
	body.mesh = bb; body.position.y = height * 0.5; body.material_override = wm; root.add_child(body)

	var roof := MeshInstance3D.new(); var pm := PrismMesh.new(); pm.size = Vector3(width + 1.2, 2.2, 3.8)
	roof.mesh = pm; roof.position.y = height + 1.0; roof.material_override = rm; root.add_child(roof)

	# Glowing windows
	for wx in [-width * 0.28, width * 0.28]:
		var w := MeshInstance3D.new(); var wb := BoxMesh.new(); wb.size = Vector3(0.85, 0.9, 0.15)
		w.mesh = wb; w.position = Vector3(wx, height * 0.58, 1.5); w.material_override = win; root.add_child(w)

	# Timber door frame
	var d := MeshInstance3D.new(); var db := BoxMesh.new(); db.size = Vector3(1.25, 2.0, 0.22)
	d.mesh = db; d.position = Vector3(0, 1.0, 1.52); d.material_override = tm; root.add_child(d)
	parent.add_child(root)


static func add_tree(parent: Node3D, pos: Vector3, scale_v: float = 1.0, foliage_col: Color = Color(0.16, 0.46, 0.24), z_off: float = -2.4) -> void:
	var root := Node3D.new()
	root.position = Vector3(pos.x, pos.y, z_off)
	root.scale = Vector3.ONE * scale_v
	var trunk := MeshInstance3D.new(); var tc := CylinderMesh.new(); tc.top_radius = 0.22; tc.bottom_radius = 0.36; tc.height = 3.2
	trunk.mesh = tc; trunk.position.y = 1.6; trunk.material_override = ProceduralTextures.get_simple_material(Color(0.32, 0.21, 0.13), 0.9); root.add_child(trunk)
	var c1 := MeshInstance3D.new(); var s1 := SphereMesh.new(); s1.radius = 1.55; s1.height = 2.8
	c1.mesh = s1; c1.position = Vector3(0, 3.6, 0); c1.material_override = ProceduralTextures.get_simple_material(foliage_col, 0.85); root.add_child(c1)
	var c2 := MeshInstance3D.new(); var s2 := SphereMesh.new(); s2.radius = 1.1; s2.height = 2.0
	c2.mesh = s2; c2.position = Vector3(0.85, 3.1, 0.1); c2.material_override = ProceduralTextures.get_simple_material(foliage_col.lightened(0.12), 0.85); root.add_child(c2)
	parent.add_child(root)


static func add_stone_arch(parent: Node3D, pos: Vector3, col: Color = Color(0.36, 0.38, 0.36), width: float = 4.2, height: float = 4.6) -> void:
	var root := Node3D.new()
	root.position = Vector3(pos.x, pos.y, -1.8)
	var mat := ProceduralTextures.get_simple_material(col, 0.88)
	for sx in [-width * 0.5, width * 0.5]:
		var p := MeshInstance3D.new(); var pb := BoxMesh.new(); pb.size = Vector3(0.75, height, 1.0)
		p.mesh = pb; p.position = Vector3(sx, height * 0.5, 0); p.material_override = mat; root.add_child(p)
	var top := MeshInstance3D.new(); var tb := BoxMesh.new(); tb.size = Vector3(width + 1.2, 0.8, 1.2)
	top.mesh = tb; top.position = Vector3(0, height + 0.35, 0); top.material_override = mat; root.add_child(top)
	parent.add_child(root)


static func add_crystal_cluster(parent: Node3D, pos: Vector3, color: Color = Color(0.35, 0.88, 1.0), z_off: float = -1.6) -> void:
	var root := Node3D.new(); root.position = Vector3(pos.x, pos.y, z_off)
	var mat := ProceduralTextures.get_emissive_material(color, 1.55, 0.92)
	for cfg in [[0.0, 1.1, 0.0], [0.42, 0.72, -0.22], [-0.38, 0.82, 0.2]]:
		var m := MeshInstance3D.new(); var cm := PrismMesh.new(); cm.size = Vector3(0.45, cfg[1] * 1.4, 0.45)
		m.mesh = cm; m.position = Vector3(cfg[0], cfg[1] * 0.65, 0); m.rotation.z = cfg[2]
		m.material_override = mat; root.add_child(m)
	parent.add_child(root)


static func add_gravestone(parent: Node3D, pos: Vector3, z_off: float = -1.4) -> void:
	var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.8, 1.35, 0.26)
	m.mesh = bm; m.position = Vector3(pos.x, pos.y + 0.68, z_off)
	m.material_override = ProceduralTextures.get_simple_material(Color(0.34, 0.33, 0.4), 0.92)
	parent.add_child(m)


static func add_signpost(parent: Node3D, pos: Vector3, text_val: String) -> void:
	var root := Node3D.new(); root.position = Vector3(pos.x, pos.y, -1.2)
	var post := MeshInstance3D.new(); var pb := BoxMesh.new(); pb.size = Vector3(0.18, 1.6, 0.18)
	post.mesh = pb; post.position.y = 0.8; post.material_override = ProceduralTextures.get_simple_material(Color(0.36, 0.24, 0.14)); root.add_child(post)
	var board := MeshInstance3D.new(); var bb := BoxMesh.new(); bb.size = Vector3(1.5, 0.55, 0.14)
	board.mesh = bb; board.position.y = 1.4; board.material_override = ProceduralTextures.get_simple_material(Color(0.48, 0.32, 0.18)); root.add_child(board)
	var lbl := Label3D.new(); lbl.text = text_val; lbl.position = Vector3(0, 1.4, 0.1); lbl.font_size = 24; lbl.pixel_size = 0.008; lbl.outline_size = 6; lbl.modulate = Color(1.0, 0.94, 0.8)
	root.add_child(lbl)
	parent.add_child(root)


static func add_ambient_particles(parent: Node3D, center: Vector3, theme: String) -> void:
	var cp := CPUParticles3D.new()
	cp.position = center
	cp.amount = int(round(36.0 * GraphicsManager.particles_multiplier()))
	cp.lifetime = 5.0
	cp.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	cp.emission_box_extents = Vector3(26.0, 9.0, 6.0)
	var sm := BoxMesh.new(); sm.size = Vector3(0.12, 0.12, 0.12)
	cp.mesh = sm
	var col := Color(0.95, 0.92, 0.65, 0.65)
	var grav := Vector3(0.0, -0.35, 0.0)
	match theme:
		"snow", "ice_castle": col = Color(0.92, 0.97, 1.0, 0.8); grav = Vector3(-0.6, -2.2, 0.0)
		"castle": col = Color(1.0, 0.48, 0.2, 0.78); grav = Vector3(0.2, 1.1, 0.0)
		"cave": col = Color(0.45, 0.9, 1.0, 0.62); grav = Vector3(0.0, 0.18, 0.0)
		"sanctum": col = Color(0.85, 0.58, 1.0, 0.72); grav = Vector3(0.0, 0.35, 0.0)
		"graveyard": col = Color(0.72, 0.68, 0.95, 0.5); grav = Vector3(0.3, 0.15, 0.0)
	cp.material_override = ProceduralTextures.get_emissive_material(col, 1.4, col.a)
	cp.gravity = grav
	cp.initial_velocity_min = 0.2
	cp.initial_velocity_max = 0.8
	cp.emitting = true
	parent.add_child(cp)
