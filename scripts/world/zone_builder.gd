class_name ZoneBuilder
extends RefCounted
## Builds 11 handcrafted, multi-exit, vertically layered 2.5D zones (furnished interiors + village hub + 7 biomes).

const ZONE_SPAWNS := {
	"hero_cottage": {"spawn_bed": Vector3(0.4, 0.02, 0.0), "from_hamlet": Vector3(6.4, 0.02, 0.0)},
	"elder_hall": {"from_hamlet": Vector3(0.4, 0.02, 0.0)},
	"healer_sanctuary": {"from_hamlet": Vector3(0.4, 0.02, 0.0)},
	"sunvale_hamlet": {
		"spawn_center": Vector3(12.0, 0.02, 0.0),
		"from_cottage": Vector3(4.0, 0.02, 0.0),
		"from_elder": Vector3(15.0, 0.02, 0.0),
		"from_healer": Vector3(26.0, 0.02, 0.0),
		"from_caves": Vector3(51.5, 0.02, 0.0)
	},
	"whispering_caves": {"from_forest": Vector3(2.0, 0.02, 0.0), "from_ruins": Vector3(54.0, 0.02, 0.0)},
	"sunken_ruins": {"from_caves": Vector3(2.0, 0.02, 0.0), "from_graveyard": Vector3(60.5, 0.02, 0.0)},
	"ashen_graveyard": {"from_ruins": Vector3(2.0, 0.02, 0.0), "from_snow": Vector3(55.5, 0.02, 0.0)},
	"frostpeak_pass": {"from_graveyard": Vector3(2.0, 0.02, 0.0), "from_citadel": Vector3(54.5, 4.02, 0.0)},
	"frost_citadel": {"from_snow": Vector3(2.0, 0.02, 0.0), "from_keep": Vector3(58.5, 0.02, 0.0)},
	"eclipse_keep": {"from_citadel": Vector3(2.0, 0.02, 0.0), "from_sanctum": Vector3(56.5, 0.02, 0.0)},
	"aether_sanctum": {"from_keep": Vector3(2.0, 0.02, 0.0)},
}


static func get_spawn_pos(zone_id: String, spawn_id: String) -> Vector3:
	var z: Dictionary = ZONE_SPAWNS.get(zone_id, {})
	if z.has(spawn_id):
		return z[spawn_id]
	if not z.is_empty():
		return z.values()[0]
	return Vector3(0.0, 0.2, 0.0)


static func build_zone(root: Node3D, zone_id: String, vfx: VFXManager, proj_parent: Node3D, pickups_parent: Node3D) -> Dictionary:
	var zdef := GameData.get_zone(zone_id)
	var theme := str(zdef.get("theme", "forest"))
	_setup_environment(root, zdef)
	if theme != "interior":
		_build_parallax(root, theme, -26.0, 92.0)

	var spawns: Dictionary = ZONE_SPAWNS.get(zone_id, {})
	var bounds := {"min": Vector2(-4.0, 0.5), "max": Vector2(62.0, 12.0)}

	match zone_id:
		"hero_cottage": bounds = _build_hero_cottage(root, theme, vfx)
		"elder_hall": bounds = _build_elder_hall(root, theme, vfx)
		"healer_sanctuary": bounds = _build_healer_sanctuary(root, theme, vfx)
		"sunvale_hamlet", "sunvale_forest": bounds = _build_sunvale_hamlet(root, theme, vfx, proj_parent, pickups_parent)
		"whispering_caves": bounds = _build_whispering_caves(root, theme, vfx, proj_parent, pickups_parent)
		"sunken_ruins": bounds = _build_sunken_ruins(root, theme, vfx, proj_parent, pickups_parent)
		"ashen_graveyard": bounds = _build_ashen_graveyard(root, theme, vfx, proj_parent, pickups_parent)
		"frostpeak_pass": bounds = _build_frostpeak_pass(root, theme, vfx, proj_parent, pickups_parent)
		"frost_citadel": bounds = _build_frost_citadel(root, theme, vfx, proj_parent, pickups_parent)
		"eclipse_keep": bounds = _build_eclipse_keep(root, theme, vfx, proj_parent, pickups_parent)
		"aether_sanctum": bounds = _build_aether_sanctum(root, theme, vfx, proj_parent, pickups_parent)

	return {"bounds_min": bounds["min"], "bounds_max": bounds["max"], "spawns": spawns, "music": str(zdef.get("music", "forest")), "theme": theme}


static func _setup_environment(root: Node3D, zdef: Dictionary) -> void:
	var theme := str(zdef.get("theme", "forest"))
	var sky_top := GameData.parse_color(str(zdef.get("sky_top", "#1c3b4d")))
	var sky_bot := GameData.parse_color(str(zdef.get("sky_bottom", "#53867b")))
	var sun_col := GameData.parse_color(str(zdef.get("sun_color", "#fff2cf")))

	var env := Environment.new()
	# HDRI equirectangular sky panorama (4)
	var sky := Sky.new()
	var pmat := PanoramaSkyMaterial.new()
	pmat.panorama = ProceduralTextures.get_hdri_sky_texture(theme, sky_top, sky_bot, sun_col)
	sky.sky_material = pmat
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = GameData.parse_color(str(zdef.get("ambient_color", "#6b9987")))
	env.ambient_light_energy = float(zdef.get("ambient_energy", 0.58))
	env.fog_enabled = true
	env.fog_light_color = GameData.parse_color(str(zdef.get("fog_color", "#2f5750")))
	env.fog_density = float(zdef.get("fog_density", 0.013))
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = GraphicsManager.current_preset >= GraphicsManager.PRESET_MEDIUM
	env.glow_intensity = 0.52
	env.glow_bloom = 0.14
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT

	# Color Grading (10): per-biome ACES + brightness / contrast / saturation
	env.adjustment_enabled = true
	match theme:
		"interior": env.adjustment_brightness = 1.04; env.adjustment_contrast = 1.06; env.adjustment_saturation = 1.08
		"forest": env.adjustment_brightness = 1.02; env.adjustment_contrast = 1.07; env.adjustment_saturation = 1.12
		"cave": env.adjustment_brightness = 1.16; env.adjustment_contrast = 1.06; env.adjustment_saturation = 1.16
		"ruins": env.adjustment_brightness = 1.02; env.adjustment_contrast = 1.08; env.adjustment_saturation = 1.04
		"graveyard": env.adjustment_brightness = 1.06; env.adjustment_contrast = 1.08; env.adjustment_saturation = 1.06
		"snow": env.adjustment_brightness = 0.98; env.adjustment_contrast = 1.06; env.adjustment_saturation = 1.02
		"ice_castle": env.adjustment_brightness = 0.98; env.adjustment_contrast = 1.08; env.adjustment_saturation = 1.10
		"castle": env.adjustment_brightness = 1.10; env.adjustment_contrast = 1.09; env.adjustment_saturation = 1.12
		"sanctum": env.adjustment_brightness = 1.06; env.adjustment_contrast = 1.12; env.adjustment_saturation = 1.24
		_: env.adjustment_brightness = 1.02; env.adjustment_contrast = 1.06; env.adjustment_saturation = 1.08

	# Native SSAO (3) & Volumetric Fog (8) on Forward+ High builds (guarded for Mobile/WebGL2 compatibility)
	if GraphicsManager.current_preset >= GraphicsManager.PRESET_HIGH and not OS.has_feature("web") and RenderingServer.get_current_rendering_method() == "forward_plus":
		env.ssao_enabled = true
		env.ssao_radius = 1.4
		env.ssao_intensity = 1.8
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = 0.018
		env.volumetric_fog_albedo = env.fog_light_color.lightened(0.25)

	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.light_color = sun_col
	sun.light_energy = float(zdef.get("sun_energy", 1.25))
	sun.rotation_degrees = Vector3(-42.0, -28.0, 0.0)
	sun.shadow_enabled = GraphicsManager.shadows_enabled()
	# Single orthogonal cascade cuts Android Mobile shadow-pass cost by ~2-3x with sharper hero shadows!
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 36.0
	root.add_child(sun)


static func _add_block(root: Node3D, pos: Vector3, size: Vector3, theme: String, is_top: bool = true) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1; body.collision_mask = 0
	body.position = Vector3(pos.x, pos.y, 0.0)
	var col := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = size; col.shape = bs
	body.add_child(col)

	# Main rock/brick/wood slab with uniform world-space UV tiling for crisp Displacement/Parallax & AO!
	var m := MeshInstance3D.new(); m.mesh = ProceduralTextures.make_tiled_box_mesh(size, 3.2)
	m.material_override = ProceduralTextures.get_ground_material(theme, false)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if GraphicsManager.shadows_enabled() else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(m)

	# Separate overhanging grass/snow/moss/plank cap slab strictly on the top surface!
	if is_top:
		var cap_h := 0.24 if theme != "interior" else 0.14
		var cap := MeshInstance3D.new()
		var cbm := BoxMesh.new()
		cbm.size = Vector3(size.x + 0.16, cap_h, size.z + 0.22)
		cap.mesh = cbm
		cap.position.y = size.y * 0.5 - cap_h * 0.36
		cap.material_override = ProceduralTextures.get_cap_material(theme)
		cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(cap)
	root.add_child(body)
	return body


static func _add_back_wall(root: Node3D, size: Vector3, pos: Vector3, col: Color) -> void:
	var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = size; m.mesh = bm
	m.position = pos; m.material_override = ProceduralTextures.get_simple_material(col, 0.88)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(m)


static func _add_timber_interior_shell(root: Node3D, width: float, cx: float, wall_col: Color) -> void:
	var tm := ProceduralTextures.get_simple_material(Color(0.24, 0.14, 0.08), 0.86)
	var back_h := 9.2
	_add_back_wall(root, Vector3(width + 2.0, back_h, 0.4), Vector3(cx, back_h * 0.5 - 0.2, -2.2), wall_col)
	# Vertical timber wall beams
	var bx := cx - width * 0.45
	while bx <= cx + width * 0.46:
		var b := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.26, back_h, 0.22)
		b.mesh = bm; b.position = Vector3(bx, back_h * 0.5 - 0.2, -1.96); b.material_override = tm; root.add_child(b)
		bx += 3.6
	# Baseboard wainscot & upper crown beam
	var base := MeshInstance3D.new(); var bbm := BoxMesh.new(); bbm.size = Vector3(width + 1.5, 0.72, 0.20)
	base.mesh = bbm; base.position = Vector3(cx, 0.36, -1.98); base.material_override = ProceduralTextures.get_simple_material(Color(0.30, 0.19, 0.11), 0.84); root.add_child(base)
	var top := MeshInstance3D.new(); var tbm := BoxMesh.new(); tbm.size = Vector3(width + 1.5, 0.34, 0.28)
	top.mesh = tbm; top.position = Vector3(cx, 5.2, -1.94); top.material_override = tm; root.add_child(top)
	# Overhead rafters
	var rx := cx - width * 0.42
	while rx <= cx + width * 0.43:
		var raf := MeshInstance3D.new(); var rm := BoxMesh.new(); rm.size = Vector3(0.24, 0.30, 4.2)
		raf.mesh = rm; raf.position = Vector3(rx, 5.45, -0.1); raf.material_override = tm; root.add_child(raf)
		rx += 3.2


static func _add_moonlit_window(root: Node3D, pos: Vector3, pane_col: Color = Color(0.48, 0.72, 0.96)) -> void:
	var tm := ProceduralTextures.get_simple_material(Color(0.24, 0.14, 0.08), 0.84)
	var frame := MeshInstance3D.new(); var fm := BoxMesh.new(); fm.size = Vector3(1.65, 1.95, 0.16)
	frame.mesh = fm; frame.position = pos; frame.material_override = tm; root.add_child(frame)
	var glass := MeshInstance3D.new(); var gm := BoxMesh.new(); gm.size = Vector3(1.38, 1.68, 0.10)
	glass.mesh = gm; glass.position = pos + Vector3(0, 0, 0.05)
	glass.material_override = ProceduralTextures.get_emissive_material(pane_col, 1.15)
	root.add_child(glass)
	var mv := MeshInstance3D.new(); var mvm := BoxMesh.new(); mvm.size = Vector3(0.08, 1.72, 0.14)
	mv.mesh = mvm; mv.position = pos + Vector3(0, 0, 0.09); mv.material_override = tm; root.add_child(mv)
	var mh := MeshInstance3D.new(); var mhm := BoxMesh.new(); mhm.size = Vector3(1.42, 0.08, 0.14)
	mh.mesh = mhm; mh.position = pos + Vector3(0, 0, 0.09); mh.material_override = tm; root.add_child(mh)


static func _add_rug(root: Node3D, pos: Vector3, width: float, col: Color) -> void:
	var rug := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(width, 0.04, 1.9)
	rug.mesh = bm; rug.position = Vector3(pos.x, 0.02, pos.z)
	rug.material_override = ProceduralTextures.get_simple_material(col, 0.92); root.add_child(rug)
	var trim := MeshInstance3D.new(); var tbm := BoxMesh.new(); tbm.size = Vector3(width + 0.18, 0.03, 2.08)
	trim.mesh = tbm; trim.position = Vector3(pos.x, 0.015, pos.z)
	trim.material_override = ProceduralTextures.get_simple_material(Color(0.86, 0.70, 0.28), 0.76); root.add_child(trim)


static func _add_water_pool(root: Node3D, pos: Vector3, size: Vector3, shallow_col: Color = Color(0.11, 0.50, 0.68, 0.72), reflect_col: Color = Color(0.72, 0.90, 1.0, 0.92), wave_speed: float = 1.5, gloss: float = 0.07) -> void:
	var surface := PlanarWater.create_surface(size, shallow_col, reflect_col, wave_speed, gloss)
	surface.position = Vector3(pos.x, pos.y + size.y * 0.5, -0.25)
	root.add_child(surface)
	if size.y > 0.25:
		var bed := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(size.x, size.y, size.z)
		bed.mesh = bm; bed.position = Vector3(pos.x, pos.y - 0.04, -0.25)
		bed.material_override = ProceduralTextures.get_simple_material(shallow_col.darkened(0.62), 0.92)
		bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(bed)


static func _add_lamp(root: Node3D, pos: Vector3, color: Color, energy: float = 1.65, rng: float = 9.0) -> void:
	WorldDecor.add_lantern(root, pos, color, energy, rng)


static func _build_parallax(root: Node3D, theme: String, start_x: float, end_x: float) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = theme.hash()
	var mid_col := Color(0.15, 0.28, 0.23); var far_col := Color(0.09, 0.17, 0.23)
	var use_pine := true
	match theme:
		"cave": mid_col = Color(0.12, 0.21, 0.32); far_col = Color(0.06, 0.11, 0.20); use_pine = false
		"ruins": mid_col = Color(0.24, 0.31, 0.24); far_col = Color(0.13, 0.18, 0.16); use_pine = false
		"graveyard": mid_col = Color(0.18, 0.15, 0.29); far_col = Color(0.09, 0.08, 0.17)
		"snow": mid_col = Color(0.56, 0.74, 0.88); far_col = Color(0.32, 0.48, 0.68)
		"ice_castle": mid_col = Color(0.22, 0.44, 0.66); far_col = Color(0.10, 0.22, 0.38); use_pine = false
		"castle": mid_col = Color(0.26, 0.14, 0.20); far_col = Color(0.12, 0.07, 0.11); use_pine = false
		"sanctum": mid_col = Color(0.26, 0.18, 0.50); far_col = Color(0.10, 0.07, 0.25); use_pine = false
	var m_mat := ProceduralTextures.get_simple_material(mid_col, 0.92)
	var f_mat := ProceduralTextures.get_simple_material(far_col, 0.95)
	var x := start_x
	while x < end_x:
		# Sculpted tapered mountain peaks (NO floating skyscraper boxes!)
		var fr := rng.randf_range(6.5, 12.5); var fh := rng.randf_range(16.0, 29.0)
		var peak := MeshInstance3D.new()
		var cm := CylinderMesh.new(); cm.top_radius = 0.22; cm.bottom_radius = fr; cm.height = fh; cm.radial_segments = 6
		peak.mesh = cm; peak.position = Vector3(x, fh * 0.35 - 5.0, -25.0)
		peak.material_override = f_mat; peak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(peak)

		var mr := rng.randf_range(4.0, 7.2); var mh := rng.randf_range(8.5, 15.5)
		var hill := MeshInstance3D.new()
		var hm := CylinderMesh.new(); hm.top_radius = 0.35; hm.bottom_radius = mr; hm.height = mh; hm.radial_segments = 7
		hill.mesh = hm; hill.position = Vector3(x + rng.randf_range(-2.5, 2.5), mh * 0.28 - 4.0, -13.0)
		hill.material_override = m_mat; hill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(hill)

		# Silhouetted background pines rooted deep below horizon line (never floating over gaps!)
		if use_pine and rng.randf() > 0.25:
			WorldDecor.add_tree(root, Vector3(x + rng.randf_range(-2.0, 2.0), -1.8, 0), rng.randf_range(1.25, 1.72), mid_col.lightened(0.08), -7.2, true)
		x += rng.randf_range(7.2, 11.2)


static func _spawn_enemy(root: Node3D, arch: String, pos: Vector3, scale_mult: float, vfx: VFXManager, proj_parent: Node3D, pickups_parent: Node3D) -> EnemyBase:
	var e := EnemyBase.new()
	e.configure(arch, scale_mult)
	e.vfx = vfx; e.projectiles_parent = proj_parent; e.pickups_parent = pickups_parent
	root.add_child(e)
	e.global_position = Vector3(pos.x, pos.y, 0.0)
	return e


static func _spawn_boss(root: Node3D, boss_id: String, pos: Vector3, vfx: VFXManager, proj_parent: Node3D, pickups_parent: Node3D) -> BossBase:
	if GameState.defeated_bosses.has(boss_id):
		return null
	var b := BossBase.new()
	b.setup(boss_id, pos)
	b.vfx = vfx; b.projectiles_parent = proj_parent; b.pickups_parent = pickups_parent
	root.add_child(b)
	b.global_position = Vector3(pos.x, pos.y, 0.0)
	return b


# --- Cozy Furnished Village Interiors & Prologue Story ---

static func _build_hero_cottage(root: Node3D, theme: String, vfx: VFXManager) -> Dictionary:
	_add_block(root, Vector3(3.0, -1.0, 0), Vector3(15.0, 2.0, 4.6), theme)
	_add_block(root, Vector3(-4.5, 3.0, 0), Vector3(2.0, 10.0, 5.0), theme, false)
	_add_block(root, Vector3(10.5, 3.0, 0), Vector3(2.0, 10.0, 5.0), theme, false)
	_add_timber_interior_shell(root, 14.0, 3.0, Color(0.32, 0.22, 0.14))

	# Rich cozy bedroom/living furnishings
	_add_rug(root, Vector3(2.4, 0.0, -0.4), 5.6, Color(0.56, 0.18, 0.20))
	WorldDecor.add_prop_model(root, "prop_bed.glb", Vector3(-1.35, 0.0, -1.35), Vector3.ONE * 1.05)
	WorldDecor.add_prop_model(root, "prop_bookshelf.glb", Vector3(0.95, 0.0, -1.78), Vector3.ONE * 0.95)
	WorldDecor.add_prop_model(root, "prop_fireplace.glb", Vector3(3.25, 0.0, -1.72), Vector3.ONE * 1.05)
	WorldDecor.add_prop_model(root, "prop_table.glb", Vector3(5.05, 0.0, -1.38), Vector3.ONE * 0.85)
	_add_moonlit_window(root, Vector3(5.15, 3.2, -1.96), Color(0.46, 0.72, 0.98))
	WorldDecor.add_volumetric_shafts(root, 4.4, 5.2, 4.6, Color(0.64, 0.84, 1.0, 0.14), 1, -30.0, 6.4)

	# Warm hearth glow + ambient floating dust motes!
	if GraphicsManager.current_preset >= GraphicsManager.PRESET_MEDIUM:
		var fire_lt := OmniLight3D.new()
		fire_lt.position = Vector3(3.25, 1.15, -0.95)
		fire_lt.light_color = Color(1.0, 0.62, 0.24)
		fire_lt.light_energy = 2.6
		fire_lt.omni_range = 10.5
		root.add_child(fire_lt)
	WorldDecor.add_ambient_particles(root, Vector3(3.0, 2.5, -0.4), "interior")

	WorldDecor.add_signpost(root, Vector3(5.35, 0.0, 0), "East: Village")
	WorldProps.add_chest(root, Vector3(-2.6, 0.0, 0), "chest_cottage_gold", {"kind": "coins", "amount": 40}, vfx)
	WorldProps.add_door_portal(root, Vector3(7.0, 0.0, 0), "sunvale_hamlet", "from_cottage", "Sunvale Hamlet")
	if not GameState.world_flags.get("intro_shown", false):
		GameState.world_flags["intro_shown"] = true
		GameState.notify("The Sunspire shattered in the night... Leave your cottage and speak to the Elder!", Color(1.0, 0.9, 0.55))
	return {"min": Vector2(1.5, 2.0), "max": Vector2(4.6, 4.0)}


static func _build_elder_hall(root: Node3D, theme: String, _vfx: VFXManager) -> Dictionary:
	_add_block(root, Vector3(4.0, -1.0, 0), Vector3(16.0, 2.0, 4.6), theme)
	_add_block(root, Vector3(-4.5, 3.0, 0), Vector3(2.0, 10.0, 5.0), theme, false)
	_add_block(root, Vector3(12.5, 3.0, 0), Vector3(2.0, 10.0, 5.0), theme, false)
	_add_timber_interior_shell(root, 16.0, 4.0, Color(0.24, 0.21, 0.34))
	_add_rug(root, Vector3(4.2, 0.0, -0.4), 7.8, Color(0.32, 0.24, 0.52))
	WorldDecor.add_prop_model(root, "prop_bookshelf.glb", Vector3(2.4, 0.0, -1.78), Vector3.ONE * 1.08)
	WorldDecor.add_prop_model(root, "prop_bookshelf.glb", Vector3(9.0, 0.0, -1.78), Vector3.ONE * 1.08)
	WorldDecor.add_prop_model(root, "prop_table.glb", Vector3(5.6, 0.0, -1.35))
	_add_moonlit_window(root, Vector3(5.6, 3.3, -1.96), Color(0.68, 0.62, 1.0))
	_add_lamp(root, Vector3(3.6, 0.0, -1.4), Color(1.0, 0.85, 0.45), 2.2, 12.0)
	WorldDecor.add_ambient_particles(root, Vector3(4.0, 2.6, -0.4), "interior")

	var elder_lines: Array[String] = [
		"Kael! The Eclipse Wardens have broken the Sunspire.",
		"Seek the Arcane Bolt shrine inside Whispering Caves to the east.",
		"Recover all 3 Aether Relics to reforge the legendary Aetherblade!"
	]
	if GameState.defeated_bosses.has("elderroot_colossus"):
		elder_lines = ["You felled the Elderroot Colossus! Now brave Ashen Graveyard and Frost Citadel."]
	WorldProps.add_npc(root, Vector3(7.0, 0.0, 0), "Elder Orin", Color(0.42, 0.34, 0.62), elder_lines)
	WorldProps.add_door_portal(root, Vector3(0.0, 0.0, 0), "sunvale_hamlet", "from_elder", "Exit Village")
	return {"min": Vector2(1.5, 2.0), "max": Vector2(6.5, 4.0)}


static func _build_healer_sanctuary(root: Node3D, theme: String, _vfx: VFXManager) -> Dictionary:
	_add_block(root, Vector3(3.5, -1.0, 0), Vector3(14.0, 2.0, 4.6), theme)
	_add_block(root, Vector3(-4.0, 3.0, 0), Vector3(2.0, 10.0, 5.0), theme, false)
	_add_block(root, Vector3(11.0, 3.0, 0), Vector3(2.0, 10.0, 5.0), theme, false)
	_add_timber_interior_shell(root, 14.0, 3.5, Color(0.16, 0.28, 0.24))
	_add_rug(root, Vector3(3.8, 0.0, -0.4), 6.4, Color(0.18, 0.50, 0.42))
	WorldDecor.add_prop_model(root, "prop_bookshelf.glb", Vector3(2.2, 0.0, -1.78), Vector3.ONE * 0.96)
	WorldDecor.add_crystal_cluster(root, Vector3(7.6, 0.0, -1.45), Color(0.42, 1.0, 0.78))
	_add_moonlit_window(root, Vector3(4.5, 3.2, -1.96), Color(0.48, 0.98, 0.80))
	_add_lamp(root, Vector3(3.8, 0.0, -1.4), Color(0.48, 1.0, 0.78), 2.3, 12.0)
	WorldDecor.add_ambient_particles(root, Vector3(3.5, 2.5, -0.4), "cave")

	var h_lines: Array[String] = ["Rest a moment, young Warden. Your vitality and mana are restored!"]
	WorldProps.add_npc(root, Vector3(6.0, 0.0, 0), "Healer Lyra", Color(0.24, 0.66, 0.52), h_lines, func(_n: NpcActor) -> void:
		GameState.restore_full()
		AudioManager.play_sfx("pickup_heart")
		GameState.notify("Vitality & Mana Fully Restored!", Color(0.48, 1.0, 0.76))
	)
	WorldProps.add_door_portal(root, Vector3(0.0, 0.0, 0), "sunvale_hamlet", "from_healer", "Exit Village")
	return {"min": Vector2(1.5, 2.0), "max": Vector2(5.5, 4.0)}


# --- Main Village Hub (5 Exits, Timbered Cottages, Waystone, Sculpted Trees, NPCs!) ---

static func _build_sunvale_hamlet(root: Node3D, theme: String, vfx: VFXManager, proj: Node3D, pick: Node3D) -> Dictionary:
	_add_block(root, Vector3(12.5, -2, 0), Vector3(35, 4, 4.6), theme)
	_add_block(root, Vector3(48, -2, 0), Vector3(20, 4, 4.6), theme)
	_add_block(root, Vector3(34, 1.4, 0), Vector3(6.2, 0.9, 3.6), theme)
	_add_block(root, Vector3(20, 4.6, 0), Vector3(7.0, 0.85, 3.6), theme)
	_add_block(root, Vector3(9.5, 6.9, 0), Vector3(5.5, 0.85, 3.6), theme)
	_add_block(root, Vector3(-5.5, 4, 0), Vector3(3, 16, 5), theme, false)
	_add_block(root, Vector3(60, 4, 0), Vector3(3, 16, 5), theme, false)
	_add_water_pool(root, Vector3(34, -0.85, 0), Vector3(8.6, 1.2, 4.2))
	WorldDecor.add_volumetric_shafts(root, 8.0, 48.0, 11.2, Color(1.0, 0.95, 0.78, 0.14), 4, -22.0, 14.0)

	WorldDecor.add_cottage(root, Vector3(4.0, 0.0, 0), Color(0.68, 0.56, 0.42), Color(0.58, 0.23, 0.18), 5.2, 3.6)
	WorldDecor.add_cottage(root, Vector3(15.0, 0.0, 0), Color(0.52, 0.52, 0.62), Color(0.28, 0.24, 0.48), 6.2, 4.2)
	WorldDecor.add_cottage(root, Vector3(26.0, 0.0, 0), Color(0.48, 0.60, 0.52), Color(0.18, 0.44, 0.34), 5.4, 3.8)
	for tx in [-1.5, 9.8, 21.0, 32.0, 43.0, 49.5]:
		WorldDecor.add_tree(root, Vector3(tx, 0.0, 0), 0.85 + fmod(absf(tx), 0.35), Color(0.18, 0.50, 0.24), -2.55, tx == -1.5 or tx == 43.0)
	WorldDecor.add_stone_arch(root, Vector3(55.5, 0.0, 0), Color(0.36, 0.4, 0.38))
	WorldDecor.add_signpost(root, Vector3(31.0, 0.0, 0), "East: Caves")
	WorldDecor.add_ambient_particles(root, Vector3(28.0, 4.5, 0.0), "forest")

	_add_lamp(root, Vector3(7.4, 0.0, -1.0), Color(1.0, 0.82, 0.38))
	_add_lamp(root, Vector3(19.4, 0.0, -1.0), Color(1.0, 0.82, 0.38))
	_add_lamp(root, Vector3(29.4, 0.0, -1.0), Color(0.50, 1.0, 0.78))
	_add_lamp(root, Vector3(52.0, 0.0, -1.0), Color(1.0, 0.80, 0.38))

	WorldProps.add_door_portal(root, Vector3(4.0, 0.0, 0), "hero_cottage", "from_hamlet", "Kael's Cottage")
	WorldProps.add_door_portal(root, Vector3(15.0, 0.0, 0), "elder_hall", "from_hamlet", "Elder's Hall")
	WorldProps.add_door_portal(root, Vector3(26.0, 0.0, 0), "healer_sanctuary", "from_hamlet", "Healer")
	WorldProps.add_checkpoint(root, Vector3(11.0, 0.0, 0), "sunvale_hamlet", "spawn_center", vfx)
	WorldProps.add_chest(root, Vector3(9.5, 7.35, 0), "chest_hamlet_secret", {"kind": "coins", "amount": 110}, vfx)
	WorldProps.add_breakable_urn(root, Vector3(18.5, 0, 0), vfx, pick)
	WorldProps.add_breakable_urn(root, Vector3(19.6, 0, 0), vfx, pick)
	var guard_lines: Array[String] = ["Monsters prowl beyond the bridge, Kael.", "Practice your 3-hit sword combo before entering Whispering Caves!"]
	WorldProps.add_npc(root, Vector3(48.0, 0.0, 0), "Warden Bran", Color(0.32, 0.4, 0.56), guard_lines)
	_spawn_enemy(root, "mossling", Vector3(41.5, 0.2, 0), 1.0, vfx, proj, pick)
	WorldProps.add_portal(root, Vector3(55.5, 0.0, 0), "whispering_caves", "from_forest", "Whispering Caves")
	return {"min": Vector2(2.0, 2.0), "max": Vector2(53.0, 9.5)}


static func _build_whispering_caves(root: Node3D, theme: String, vfx: VFXManager, proj: Node3D, pick: Node3D) -> Dictionary:
	_add_block(root, Vector3(10, -2, 0), Vector3(28, 4, 4.5), theme)
	_add_block(root, Vector3(34, -3.5, 0), Vector3(14, 4, 4.5), theme)
	_add_block(root, Vector3(52, -2, 0), Vector3(18, 4, 4.5), theme)
	_add_block(root, Vector3(27, 2.2, 0), Vector3(5.0, 0.9, 3.6), theme)
	_add_block(root, Vector3(39, 4.6, 0), Vector3(7.0, 0.9, 3.6), theme)
	_add_block(root, Vector3(-5.5, 4, 0), Vector3(3, 16, 5), theme, false)
	_add_block(root, Vector3(62, 4, 0), Vector3(3, 16, 5), theme, false)
	# Underground stalactite ceiling & sculpted crystal formations!
	WorldDecor.add_stalactites(root, -2.0, 60.0, 10.6)
	for cx in [6, 17, 29, 44, 54]:
		WorldDecor.add_crystal_cluster(root, Vector3(cx, 0.0 if cx != 29 else -1.5, 0), Color(0.30, 0.86, 1.0), -1.7, 1.12 if cx % 2 == 0 else 0.92)
	WorldDecor.add_stone_arch(root, Vector3(12, 0.0, 0), Color(0.24, 0.34, 0.44), 5.6, 5.4, "cave")
	WorldDecor.add_stone_arch(root, Vector3(51, 0.0, 0), Color(0.24, 0.34, 0.44), 5.2, 5.2, "cave")
	WorldDecor.add_ambient_particles(root, Vector3(28, 5, 0), "cave")
	WorldDecor.add_volumetric_shafts(root, 8.0, 50.0, 10.6, Color(0.38, 0.88, 1.0, 0.19), 4, -18.0, 13.5)
	_add_water_pool(root, Vector3(34, -1.52, 0), Vector3(12.2, 0.9, 3.6), Color(0.08, 0.56, 0.78, 0.78), Color(0.56, 0.96, 1.0, 0.95), 1.9, 0.05)
	WorldProps.add_moving_platform(root, Vector3(18, 0.0, 0), Vector3(18, 3.8, 0), Vector3(4.2, 0.8, 3.4), theme, 0.65)
	WorldProps.add_hazard(root, Vector3(34, -1.2, 0), Vector3(12, 0.5, 3.2), Color(0.25, 0.82, 1.0), 14.0)
	_add_lamp(root, Vector3(12, 0.0, -1.2), Color(0.42, 0.90, 1.0), 1.9, 10.0)
	_add_lamp(root, Vector3(39, 5.05, -1.4), Color(0.45, 0.92, 1.0), 2.1, 10.5)

	WorldProps.add_portal(root, Vector3(-1.5, 0, 0), "sunvale_hamlet", "from_caves", "Sunvale Hamlet")
	WorldProps.add_checkpoint(root, Vector3(4.0, 0, 0), "whispering_caves", "from_forest", vfx)
	WorldProps.add_spell_shrine(root, Vector3(39, 5.05, 0), "arcane_bolt", vfx)
	WorldProps.add_cracked_wall(root, Vector3(45, 2.2, 0), "wall_cave_secret", Vector3(1.2, 4.4, 3.6), vfx)
	WorldProps.add_chest(root, Vector3(48, 0, 0), "chest_cave_gale", {"kind": "weapon", "id": "gale_blade"}, vfx)
	_spawn_enemy(root, "gloom_bat", Vector3(14, 3.4, 0), 1.1, vfx, proj, pick)
	_spawn_enemy(root, "horn_charger", Vector3(33, 0.0, 0), 1.0, vfx, proj, pick)
	_spawn_enemy(root, "wisp_caster", Vector3(48, 3.0, 0), 1.0, vfx, proj, pick)
	WorldProps.add_portal(root, Vector3(58, 0, 0), "sunken_ruins", "from_caves", "Sunken Ruins")
	return {"min": Vector2(2.0, 2.0), "max": Vector2(54.0, 9.0)}


static func _build_sunken_ruins(root: Node3D, theme: String, vfx: VFXManager, proj: Node3D, pick: Node3D) -> Dictionary:
	_add_block(root, Vector3(14, -2, 0), Vector3(36, 4, 4.5), theme)
	_add_block(root, Vector3(48, -2, 0), Vector3(38, 4, 4.5), theme)
	_add_block(root, Vector3(22, 2.8, 0), Vector3(6.5, 0.9, 3.6), theme)
	_add_block(root, Vector3(-5.5, 4, 0), Vector3(3, 16, 5), theme, false)
	_add_block(root, Vector3(68, 4, 0), Vector3(3, 16, 5), theme, false)
	for ax in [8, 22, 39, 57]:
		WorldDecor.add_stone_arch(root, Vector3(ax, 0.0, 0), Color(0.38, 0.42, 0.36), 4.8, 5.2, "ruins")
	for cx in [14, 28, 35, 53, 61]:
		WorldDecor.add_column(root, Vector3(cx, 0.0, 0), 5.6 if cx % 2 == 0 else 3.2, "ruins", cx % 2 != 0)
	for bx in [10, 27, 42, 54]:
		WorldDecor.add_brazier(root, Vector3(bx, 0.0, -1.5), Color(1.0, 0.62, 0.22), 2.1)
	for tx in [4, 16, 44, 60]:
		WorldDecor.add_tree(root, Vector3(tx, 0.0, 0), 1.05, Color(0.16, 0.42, 0.26), -3.2, false)
	WorldDecor.add_ambient_particles(root, Vector3(32, 5, 0), "ruins")
	WorldDecor.add_volumetric_shafts(root, 10.0, 54.0, 11.4, Color(0.88, 0.98, 0.76, 0.12), 4, -24.0, 14.0)
	WorldProps.add_locked_door_with_switch(root, Vector3(30, 2.1, 0), Vector3(22, 3.3, 0), "door_ruins_boss", vfx)

	WorldProps.add_portal(root, Vector3(-1.5, 0, 0), "whispering_caves", "from_ruins", "Whispering Caves")
	WorldProps.add_checkpoint(root, Vector3(3.5, 0, 0), "sunken_ruins", "from_caves", vfx)
	WorldProps.add_spell_shrine(root, Vector3(12, 0, 0), "cinder_bomb", vfx)
	WorldProps.add_chest(root, Vector3(24, 3.25, 0), "chest_ruins_ember", {"kind": "crest", "id": "ember_crest"}, vfx)
	WorldProps.add_chest(root, Vector3(56, 0, 0), "chest_ruins_claymore", {"kind": "weapon", "id": "runed_claymore"}, vfx)
	_spawn_enemy(root, "bramble_snap", Vector3(18, 0.2, 0), 1.15, vfx, proj, pick)
	_spawn_enemy(root, "mossling", Vector3(26, 0.2, 0), 1.2, vfx, proj, pick)
	_spawn_boss(root, "elderroot_colossus", Vector3(48, 0.2, 0), vfx, proj, pick)
	WorldProps.add_portal(root, Vector3(64.5, 0, 0), "ashen_graveyard", "from_ruins", "Ashen Graveyard", "elderroot_colossus", vfx)
	return {"min": Vector2(2.0, 2.0), "max": Vector2(61.0, 10.0)}


static func _build_ashen_graveyard(root: Node3D, theme: String, vfx: VFXManager, proj: Node3D, pick: Node3D) -> Dictionary:
	_add_block(root, Vector3(12, -2, 0), Vector3(30, 4, 4.5), theme)
	_add_block(root, Vector3(38, -2, 0), Vector3(16, 4, 4.5), theme)
	_add_block(root, Vector3(56, -2, 0), Vector3(14, 4, 4.5), theme)
	_add_block(root, Vector3(24, 3.6, 0), Vector3(5.0, 0.9, 3.6), theme)
	_add_block(root, Vector3(-5.5, 4, 0), Vector3(3, 16, 5), theme, false)
	_add_block(root, Vector3(64, 4, 0), Vector3(3, 16, 5), theme, false)
	WorldDecor.add_celestial_orb(root, Vector3(32, 9.6, -22.0), 3.2, Color(0.76, 0.72, 0.94))
	WorldDecor.add_fence_row(root, -2.0, 25.0, 0.0, -1.9)
	WorldDecor.add_fence_row(root, 32.0, 45.0, 0.0, -1.9)
	WorldDecor.add_mausoleum(root, Vector3(21, 0.0, 0), -3.2)
	WorldDecor.add_mausoleum(root, Vector3(51, 0.0, 0), -3.2)
	for tx in [7, 17, 36, 49]:
		WorldDecor.add_dead_tree(root, Vector3(tx, 0.0, 0), 1.05 + fmod(tx, 0.3), -2.5)
	for gx in [6, 11, 18, 34, 42, 53]:
		WorldDecor.add_gravestone(root, Vector3(gx, 0.0, 0))
	WorldDecor.add_ambient_particles(root, Vector3(28, 5, 0), "graveyard")
	WorldProps.add_grapple_anchor(root, Vector3(28, 5.2, 0))
	WorldProps.add_grapple_anchor(root, Vector3(47, 5.0, 0))
	WorldProps.add_hazard(root, Vector3(28.5, -2.5, 0), Vector3(5.0, 0.6, 3.4), Color(0.58, 0.30, 0.92), 16.0)
	_add_lamp(root, Vector3(10, 0.0, -1.1), Color(0.75, 0.62, 1.0), 2.0, 10.0)
	_add_lamp(root, Vector3(39, 0.0, -1.1), Color(0.75, 0.62, 1.0), 2.0, 10.0)

	WorldProps.add_portal(root, Vector3(-1.5, 0, 0), "sunken_ruins", "from_graveyard", "Sunken Ruins")
	WorldProps.add_checkpoint(root, Vector3(4.0, 0, 0), "ashen_graveyard", "from_ruins", vfx)
	WorldProps.add_spell_shrine(root, Vector3(14, 0, 0), "zephyr_grasp", vfx)
	WorldProps.add_chest(root, Vector3(33.5, 0, 0), "chest_grave_plate", {"kind": "armor", "id": "steel_plate"}, vfx)
	_spawn_enemy(root, "wisp_caster", Vector3(20, 2.8, 0), 1.3, vfx, proj, pick)
	_spawn_enemy(root, "hollow_knight", Vector3(40.5, 0.3, 0), 1.0, vfx, proj, pick)
	_spawn_enemy(root, "gloom_bat", Vector3(52, 3.6, 0), 1.4, vfx, proj, pick)
	WorldProps.add_portal(root, Vector3(59.5, 0, 0), "frostpeak_pass", "from_graveyard", "Frostpeak Pass")
	return {"min": Vector2(2.0, 2.0), "max": Vector2(56.0, 10.0)}


static func _build_frostpeak_pass(root: Node3D, theme: String, vfx: VFXManager, proj: Node3D, pick: Node3D) -> Dictionary:
	_add_block(root, Vector3(8, -2, 0), Vector3(24, 4, 4.5), theme)
	_add_block(root, Vector3(28, 0, 0), Vector3(14, 4, 4.5), theme)
	_add_block(root, Vector3(48, 2, 0), Vector3(26, 4, 4.5), theme)
	_add_block(root, Vector3(-5.5, 4, 0), Vector3(3, 18, 5), theme, false)
	_add_block(root, Vector3(63, 6, 0), Vector3(3, 18, 5), theme, false)
	for tx in [4, 14, 41, 49, 55]:
		WorldDecor.add_tree(root, Vector3(tx, 0.0 if tx < 20 else 4.0, 0), 1.08, Color(0.76, 0.90, 0.98), -2.5, true)
	for cx in [10, 26, 44, 52]:
		WorldDecor.add_crystal_cluster(root, Vector3(cx, 0.0 if cx < 20 else (2.0 if cx < 36 else 4.0), 0), Color(0.68, 0.94, 1.0), -1.8, 0.95)
	WorldDecor.add_brazier(root, Vector3(8, 0.0, -1.4), Color(1.0, 0.62, 0.24), 2.4)
	WorldDecor.add_brazier(root, Vector3(46, 4.0, -1.4), Color(1.0, 0.62, 0.24), 2.4)
	WorldDecor.add_ambient_particles(root, Vector3(28, 7, 0), "snow")
	WorldProps.add_moving_platform(root, Vector3(19, 1.8, 0), Vector3(24, 3.8, 0), Vector3(4.5, 0.8, 3.4), theme, 0.7)
	WorldProps.add_grapple_anchor(root, Vector3(37, 6.2, 0))

	WorldProps.add_portal(root, Vector3(-1.5, 0, 0), "ashen_graveyard", "from_snow", "Ashen Graveyard")
	WorldProps.add_checkpoint(root, Vector3(3.5, 0, 0), "frostpeak_pass", "from_graveyard", vfx)
	WorldProps.add_chest(root, Vector3(24.5, 2.0, 0), "chest_frost_sword", {"kind": "weapon", "id": "frostfang"}, vfx)
	_spawn_enemy(root, "horn_charger", Vector3(31.0, 2.3, 0), 1.45, vfx, proj, pick)
	_spawn_enemy(root, "hollow_knight", Vector3(46, 4.3, 0), 1.15, vfx, proj, pick)
	_spawn_enemy(root, "wisp_caster", Vector3(52, 6.8, 0), 1.35, vfx, proj, pick)
	WorldProps.add_portal(root, Vector3(58.5, 4.0, 0), "frost_citadel", "from_snow", "Frost Citadel")
	return {"min": Vector2(2.0, 2.0), "max": Vector2(56.0, 12.0)}


static func _build_frost_citadel(root: Node3D, theme: String, vfx: VFXManager, proj: Node3D, pick: Node3D) -> Dictionary:
	_add_block(root, Vector3(12, -2, 0), Vector3(32, 4, 4.5), theme)
	_add_block(root, Vector3(46, -2, 0), Vector3(38, 4, 4.5), theme)
	_add_block(root, Vector3(-5.5, 4, 0), Vector3(3, 18, 5), theme, false)
	_add_block(root, Vector3(66, 4, 0), Vector3(3, 18, 5), theme, false)
	WorldDecor.add_icicles(root, Vector3(28, 9.6, 0), 58.0, Color(0.72, 0.96, 1.0))
	for cx in [8, 20, 34, 58]:
		WorldDecor.add_crystal_cluster(root, Vector3(cx, 0.0, 0), Color(0.60, 0.95, 1.0), -1.7, 1.35)
	for px in [12, 24, 38, 54]:
		WorldDecor.add_column(root, Vector3(px, 0.0, 0), 7.8, "ice_castle", false, -2.6)
		WorldDecor.add_banner(root, Vector3(px, 1.6, 0), Color(0.18, 0.44, 0.72), Color(0.76, 0.94, 1.0), -2.0)
	WorldDecor.add_stone_arch(root, Vector3(28, 0.0, 0), Color(0.32, 0.56, 0.74), 5.6, 6.0, "ice_castle")
	WorldDecor.add_ambient_particles(root, Vector3(32, 6, 0), "ice_castle")
	WorldDecor.add_volumetric_shafts(root, 8.0, 54.0, 10.4, Color(0.68, 0.92, 1.0, 0.18), 5, -20.0, 13.2)
	# Mirror-like glossy planar ice reflection strips along the citadel hall floor!
	var ice_r1 := PlanarWater.create_surface(Vector3(30.0, 0.0, 4.1), Color(0.18, 0.44, 0.66, 0.34), Color(0.80, 0.96, 1.0, 0.88), 0.25, 0.03)
	ice_r1.position = Vector3(12.0, 0.04, 0.0)
	root.add_child(ice_r1)
	var ice_r2 := PlanarWater.create_surface(Vector3(36.0, 0.0, 4.1), Color(0.18, 0.44, 0.66, 0.34), Color(0.80, 0.96, 1.0, 0.88), 0.25, 0.03)
	ice_r2.position = Vector3(46.0, 0.04, 0.0)
	root.add_child(ice_r2)
	_add_lamp(root, Vector3(18, 0.0, -1.2), Color(0.55, 0.92, 1.0), 2.2, 12.0)
	_add_lamp(root, Vector3(46, 0.0, -1.2), Color(0.65, 0.96, 1.0), 2.4, 14.0)

	WorldProps.add_portal(root, Vector3(-1.5, 0, 0), "frostpeak_pass", "from_citadel", "Frostpeak Pass")
	WorldProps.add_checkpoint(root, Vector3(3.5, 0, 0), "frost_citadel", "from_snow", vfx)
	WorldProps.add_spell_shrine(root, Vector3(14, 0, 0), "phase_shift", vfx)
	WorldProps.add_chest(root, Vector3(22, 0, 0), "chest_citadel_frost", {"kind": "crest", "id": "frost_crest"}, vfx)
	_spawn_boss(root, "glacier_warden", Vector3(46, 0.3, 0), vfx, proj, pick)
	WorldProps.add_portal(root, Vector3(62.5, 0, 0), "eclipse_keep", "from_citadel", "Eclipse Keep", "glacier_warden", vfx)
	return {"min": Vector2(2.0, 2.0), "max": Vector2(60.0, 11.0)}


static func _build_eclipse_keep(root: Node3D, theme: String, vfx: VFXManager, proj: Node3D, pick: Node3D) -> Dictionary:
	_add_block(root, Vector3(10.5, -2, 0), Vector3(27, 4, 4.5), theme)
	_add_block(root, Vector3(46.5, -2, 0), Vector3(31, 4, 4.5), theme)
	_add_block(root, Vector3(-5.5, 4, 0), Vector3(3, 18, 5), theme, false)
	_add_block(root, Vector3(64, 4, 0), Vector3(3, 18, 5), theme, false)
	WorldDecor.add_celestial_orb(root, Vector3(30, 9.6, -22.0), 3.6, Color(0.95, 0.28, 0.16), Color(1.0, 0.56, 0.22, 0.78), true)
	for ax in [8, 22, 42, 56]:
		WorldDecor.add_stone_arch(root, Vector3(ax, 0.0, 0), Color(0.32, 0.2, 0.24), 5.0, 5.8, "castle")
	for bx in [14, 34, 49]:
		WorldDecor.add_brazier(root, Vector3(bx, 0.0, -1.4), Color(1.0, 0.42, 0.16), 2.5)
	for ax in [8, 22, 42, 56]:
		WorldDecor.add_banner(root, Vector3(ax, 1.8, 0), Color(0.56, 0.12, 0.18), Color(0.92, 0.72, 0.28), -2.2)
	WorldDecor.add_ambient_particles(root, Vector3(30, 4, 0), "castle")
	WorldDecor.add_volumetric_shafts(root, 8.0, 52.0, 11.2, Color(1.0, 0.46, 0.22, 0.18), 4, -26.0, 14.0)
	# Flush bridge-height Phase Shift bridge cleanly spanning the lava chasm (24.0..31.0)
	WorldProps.add_phase_platform(root, Vector3(27.5, -0.35, 0), Vector3(6.8, 0.7, 3.6))
	WorldProps.add_hazard(root, Vector3(27.5, -2.5, 0), Vector3(8.5, 0.6, 3.4), Color(1.0, 0.30, 0.12), 18.0)

	WorldProps.add_portal(root, Vector3(-1.5, 0, 0), "frost_citadel", "from_keep", "Frost Citadel")
	WorldProps.add_checkpoint(root, Vector3(3.5, 0, 0), "eclipse_keep", "from_citadel", vfx)
	WorldProps.add_chest(root, Vector3(20, 0, 0), "chest_keep_mail", {"kind": "armor", "id": "aether_mail"}, vfx)
	WorldProps.add_chest(root, Vector3(52, 0, 0), "chest_keep_void", {"kind": "crest", "id": "void_crest"}, vfx)
	_spawn_enemy(root, "hollow_knight", Vector3(39, 0.3, 0), 1.35, vfx, proj, pick)
	_spawn_enemy(root, "wisp_caster", Vector3(46, 3.0, 0), 1.5, vfx, proj, pick)
	_spawn_enemy(root, "horn_charger", Vector3(53, 0.3, 0), 1.55, vfx, proj, pick)
	WorldProps.add_portal(root, Vector3(60.5, 0, 0), "aether_sanctum", "from_keep", "Aether Sanctum")
	return {"min": Vector2(2.0, 2.0), "max": Vector2(58.0, 10.0)}


static func _build_aether_sanctum(root: Node3D, theme: String, vfx: VFXManager, proj: Node3D, pick: Node3D) -> Dictionary:
	_add_block(root, Vector3(24, -2, 0), Vector3(56, 4, 4.5), theme)
	_add_block(root, Vector3(-5.5, 4, 0), Vector3(3, 18, 5), theme, false)
	_add_block(root, Vector3(54, 4, 0), Vector3(3, 18, 5), theme, false)
	# Grand cosmic boss sanctuary — rotating golden astral rings, floating monoliths & ringed eclipse planet!
	WorldDecor.add_celestial_orb(root, Vector3(28, 7.6, -20.0), 4.2, Color(0.28, 0.14, 0.56), Color(0.96, 0.72, 1.0, 0.88))
	WorldDecor.add_astral_rings(root, Vector3(28, 5.2, -5.8))
	for mx in [10, 20, 36, 46]:
		WorldDecor.add_floating_monolith(root, Vector3(mx, 4.2 if mx % 20 == 0 else 6.0, -4.6), 4.8, Color(0.84, 0.56, 1.0))
	for cx in [12, 29, 44]:
		WorldDecor.add_crystal_cluster(root, Vector3(cx, 0.0, -1.7), Color(0.76, 0.44, 0.98), -1.7, 1.2)
	WorldDecor.add_ambient_particles(root, Vector3(26, 6, 0), "sanctum")
	WorldDecor.add_volumetric_shafts(root, 10.0, 44.0, 11.8, Color(0.88, 0.62, 1.0, 0.19), 5, -16.0, 14.8)
	WorldProps.add_phase_platform(root, Vector3(18, 3.4, 0), Vector3(6.5, 0.9, 3.6))
	WorldProps.add_phase_platform(root, Vector3(34, 3.4, 0), Vector3(6.5, 0.9, 3.6))
	_add_lamp(root, Vector3(17.5, 0.0, -1.4), Color(0.86, 0.58, 1.0), 2.5, 16.0)
	_add_lamp(root, Vector3(37.5, 0.0, -1.4), Color(0.86, 0.58, 1.0), 2.5, 16.0)

	WorldProps.add_portal(root, Vector3(-1.5, 0, 0), "eclipse_keep", "from_sanctum", "Eclipse Keep")
	WorldProps.add_checkpoint(root, Vector3(3.5, 0, 0), "aether_sanctum", "from_keep", vfx)
	_spawn_boss(root, "eclipse_sovereign", Vector3(28, 3.6, 0), vfx, proj, pick)
	return {"min": Vector2(2.0, 2.0), "max": Vector2(48.0, 12.0)}
