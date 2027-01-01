class_name ZoneBuilder
extends RefCounted
## Builds 11 handcrafted, multi-exit, vertically layered 2.5D zones (village hub + 3 enterable interiors + 7 biomes).

const ZONE_SPAWNS := {
	"hero_cottage": {"spawn_bed": Vector3(0.0, 0.2, 0.0), "from_hamlet": Vector3(6.5, 0.2, 0.0)},
	"elder_hall": {"from_hamlet": Vector3(0.0, 0.2, 0.0)},
	"healer_sanctuary": {"from_hamlet": Vector3(0.0, 0.2, 0.0)},
	"sunvale_hamlet": {
		"spawn_center": Vector3(12.0, 0.2, 0.0),
		"from_cottage": Vector3(4.0, 0.2, 0.0),
		"from_elder": Vector3(15.0, 0.2, 0.0),
		"from_healer": Vector3(26.0, 0.2, 0.0),
		"from_caves": Vector3(54.0, 0.2, 0.0)
	},
	"whispering_caves": {"from_forest": Vector3(0.0, 0.2, 0.0), "from_ruins": Vector3(56.0, 0.2, 0.0)},
	"sunken_ruins": {"from_caves": Vector3(0.0, 0.2, 0.0), "from_graveyard": Vector3(64.0, 0.2, 0.0)},
	"ashen_graveyard": {"from_ruins": Vector3(0.0, 0.2, 0.0), "from_snow": Vector3(58.0, 0.2, 0.0)},
	"frostpeak_pass": {"from_graveyard": Vector3(0.0, 0.2, 0.0), "from_citadel": Vector3(58.0, 4.4, 0.0)},
	"frost_citadel": {"from_snow": Vector3(0.0, 0.2, 0.0), "from_keep": Vector3(62.0, 0.2, 0.0)},
	"eclipse_keep": {"from_citadel": Vector3(0.0, 0.2, 0.0), "from_sanctum": Vector3(60.0, 0.2, 0.0)},
	"aether_sanctum": {"from_keep": Vector3(0.0, 0.2, 0.0)},
}


static func get_spawn_pos(zone_id: String, spawn_id: String) -> Vector3:
	var z: Dictionary = ZONE_SPAWNS.get(zone_id, {})
	if z.has(spawn_id):
		return z[spawn_id]
	if not z.is_empty():
		return z.values()[0]
	return Vector3(0.0, 0.5, 0.0)


static func build_zone(root: Node3D, zone_id: String, vfx: VFXManager, proj_parent: Node3D, pickups_parent: Node3D) -> Dictionary:
	var zdef := GameData.get_zone(zone_id)
	var theme := str(zdef.get("theme", "forest"))
	_setup_environment(root, zdef)
	if theme != "interior":
		_build_parallax(root, theme, -24.0, 88.0)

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
	var env := Environment.new()
	var sky := Sky.new()
	var smat := ProceduralSkyMaterial.new()
	smat.sky_top_color = GameData.parse_color(str(zdef.get("sky_top", "#1c3b4d")))
	smat.sky_horizon_color = GameData.parse_color(str(zdef.get("sky_bottom", "#53867b")))
	smat.ground_bottom_color = smat.sky_top_color.darkened(0.4)
	smat.ground_horizon_color = smat.sky_horizon_color.darkened(0.2)
	sky.sky_material = smat
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = GameData.parse_color(str(zdef.get("ambient_color", "#6b9987")))
	env.ambient_light_energy = float(zdef.get("ambient_energy", 0.55))
	env.fog_enabled = true
	env.fog_light_color = GameData.parse_color(str(zdef.get("fog_color", "#2f5750")))
	env.fog_density = float(zdef.get("fog_density", 0.015))
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC

	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.light_color = GameData.parse_color(str(zdef.get("sun_color", "#fff2cf")))
	sun.light_energy = float(zdef.get("sun_energy", 1.2))
	sun.rotation_degrees = Vector3(-42.0, -28.0, 0.0)
	sun.shadow_enabled = GraphicsManager.shadows_enabled()
	sun.directional_shadow_max_distance = 55.0
	root.add_child(sun)


static func _add_block(root: Node3D, pos: Vector3, size: Vector3, theme: String, is_top: bool = true) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1; body.collision_mask = 0
	body.position = Vector3(pos.x, pos.y, 0.0)
	var col := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = size; col.shape = bs
	body.add_child(col)
	var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = size; m.mesh = bm
	m.material_override = ProceduralTextures.get_ground_material(theme, is_top)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if GraphicsManager.shadows_enabled() else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(m)
	root.add_child(body)
	return body


static func _add_back_wall(root: Node3D, size: Vector3, pos: Vector3, col: Color) -> void:
	var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = size; m.mesh = bm
	m.position = pos; m.material_override = ProceduralTextures.get_simple_material(col, 0.88)
	root.add_child(m)


static func _add_water_pool(root: Node3D, pos: Vector3, size: Vector3, color: Color = Color(0.14, 0.52, 0.68, 0.58)) -> void:
	var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = size; m.mesh = bm
	m.position = Vector3(pos.x, pos.y, -0.2)
	m.material_override = ProceduralTextures.get_emissive_material(color, 0.35, color.a)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(m)


static func _add_lamp(root: Node3D, pos: Vector3, color: Color, energy: float = 1.6, rng: float = 8.5) -> void:
	var post := MeshInstance3D.new(); var pc := CylinderMesh.new(); pc.top_radius = 0.08; pc.bottom_radius = 0.1; pc.height = maxf(0.4, pos.y)
	post.mesh = pc; post.position = Vector3(pos.x, pos.y * 0.5, pos.z); post.material_override = ProceduralTextures.get_simple_material(Color(0.22, 0.18, 0.16), 0.7)
	root.add_child(post)
	var orb := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.24; sm.height = 0.48
	orb.mesh = sm; orb.position = pos; orb.material_override = ProceduralTextures.get_emissive_material(color, 2.3)
	orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(orb)
	if GraphicsManager.current_preset >= GraphicsManager.PRESET_MEDIUM:
		var lt := OmniLight3D.new()
		lt.position = pos; lt.light_color = color; lt.light_energy = energy; lt.omni_range = rng
		root.add_child(lt)


static func _build_parallax(root: Node3D, theme: String, start_x: float, end_x: float) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = theme.hash()
	var mid_col := Color(0.14, 0.25, 0.2); var far_col := Color(0.08, 0.15, 0.2)
	match theme:
		"cave": mid_col = Color(0.12, 0.2, 0.3); far_col = Color(0.06, 0.1, 0.18)
		"ruins": mid_col = Color(0.24, 0.3, 0.23); far_col = Color(0.12, 0.17, 0.14)
		"graveyard": mid_col = Color(0.18, 0.15, 0.28); far_col = Color(0.09, 0.08, 0.16)
		"snow": mid_col = Color(0.56, 0.74, 0.88); far_col = Color(0.32, 0.48, 0.68)
		"ice_castle": mid_col = Color(0.22, 0.44, 0.66); far_col = Color(0.1, 0.22, 0.38)
		"castle": mid_col = Color(0.26, 0.14, 0.2); far_col = Color(0.12, 0.07, 0.1)
		"sanctum": mid_col = Color(0.26, 0.18, 0.5); far_col = Color(0.1, 0.07, 0.25)
	var m_mat := ProceduralTextures.get_simple_material(mid_col, 0.92)
	var f_mat := ProceduralTextures.get_simple_material(far_col, 0.95)
	var x := start_x
	while x < end_x:
		var fw := rng.randf_range(7.0, 14.0); var fh := rng.randf_range(14.0, 28.0)
		var fm := MeshInstance3D.new(); var fb := BoxMesh.new(); fb.size = Vector3(fw, fh, 3.0)
		fm.mesh = fb; fm.position = Vector3(x, fh * 0.3 - 4.0, -24.0)
		fm.material_override = f_mat; fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(fm)
		var mw := rng.randf_range(2.2, 5.2); var mh := rng.randf_range(6.0, 16.0)
		var mm := MeshInstance3D.new(); var mb := BoxMesh.new(); mb.size = Vector3(mw, mh, 1.8)
		mm.mesh = mb; mm.position = Vector3(x + rng.randf_range(-2.0, 2.0), mh * 0.38 - 2.5, -10.5)
		mm.material_override = m_mat; mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mm)
		x += rng.randf_range(6.5, 10.5)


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


# --- Cozy Village Interiors & Prologue Story ---

static func _build_hero_cottage(root: Node3D, theme: String, vfx: VFXManager) -> Dictionary:
	_add_block(root, Vector3(3.0, -1.0, 0), Vector3(14.0, 2.0, 4.5), theme)
	_add_block(root, Vector3(-4.5, 3.0, 0), Vector3(2.0, 9.0, 5.0), theme, false)
	_add_block(root, Vector3(10.5, 3.0, 0), Vector3(2.0, 9.0, 5.0), theme, false)
	_add_back_wall(root, Vector3(15.0, 7.5, 0.5), Vector3(3.0, 3.7, -2.1), Color(0.28, 0.2, 0.14))
	_add_lamp(root, Vector3(2.5, 3.2, -1.4), Color(1.0, 0.78, 0.38), 2.2, 10.0)
	WorldDecor.add_signpost(root, Vector3(0.0, 0.0, 0), "Awaken, Kael")
	WorldProps.add_chest(root, Vector3(-1.5, 0.0, 0), "chest_cottage_gold", {"kind": "coins", "amount": 40}, vfx)
	WorldProps.add_door_portal(root, Vector3(6.8, 0.0, 0), "sunvale_hamlet", "from_cottage", "Sunvale Hamlet")
	if not GameState.world_flags.get("intro_shown", false):
		GameState.world_flags["intro_shown"] = true
		GameState.notify("The Sunspire shattered in the night... Leave your cottage and speak to the Elder!", Color(1.0, 0.9, 0.55))
	return {"min": Vector2(1.5, 1.5), "max": Vector2(4.5, 4.0)}


static func _build_elder_hall(root: Node3D, theme: String, _vfx: VFXManager) -> Dictionary:
	_add_block(root, Vector3(4.0, -1.0, 0), Vector3(16.0, 2.0, 4.5), theme)
	_add_block(root, Vector3(-4.5, 3.0, 0), Vector3(2.0, 9.0, 5.0), theme, false)
	_add_block(root, Vector3(12.5, 3.0, 0), Vector3(2.0, 9.0, 5.0), theme, false)
	_add_back_wall(root, Vector3(17.0, 7.8, 0.5), Vector3(4.0, 3.8, -2.1), Color(0.24, 0.22, 0.34))
	_add_lamp(root, Vector3(4.0, 3.5, -1.4), Color(1.0, 0.85, 0.45), 2.4, 12.0)

	var elder_lines: Array[String] = [
		"Kael! The Eclipse Wardens have broken the Sunspire.",
		"Seek the Arcane Bolt shrine inside Whispering Caves to the east.",
		"Recover all 3 Aether Relics to reforge the legendary Aetherblade!"
	]
	if GameState.defeated_bosses.has("elderroot_colossus"):
		elder_lines = ["You felled the Elderroot Colossus! Now brave Ashen Graveyard and Frost Citadel."]
	WorldProps.add_npc(root, Vector3(6.8, 0.0, 0), "Elder Orin", Color(0.42, 0.34, 0.62), elder_lines)
	WorldProps.add_door_portal(root, Vector3(0.0, 0.0, 0), "sunvale_hamlet", "from_elder", "Exit Village")
	return {"min": Vector2(1.5, 1.5), "max": Vector2(6.5, 4.0)}


static func _build_healer_sanctuary(root: Node3D, theme: String, _vfx: VFXManager) -> Dictionary:
	_add_block(root, Vector3(3.5, -1.0, 0), Vector3(14.0, 2.0, 4.5), theme)
	_add_block(root, Vector3(-4.0, 3.0, 0), Vector3(2.0, 9.0, 5.0), theme, false)
	_add_block(root, Vector3(11.0, 3.0, 0), Vector3(2.0, 9.0, 5.0), theme, false)
	_add_back_wall(root, Vector3(15.0, 7.6, 0.5), Vector3(3.5, 3.8, -2.1), Color(0.16, 0.3, 0.26))
	_add_lamp(root, Vector3(4.2, 3.4, -1.4), Color(0.48, 1.0, 0.78), 2.4, 12.0)

	var h_lines: Array[String] = ["Rest a moment, young Warden. Your vitality and mana are restored!"]
	WorldProps.add_npc(root, Vector3(6.0, 0.0, 0), "Healer Lyra", Color(0.24, 0.66, 0.52), h_lines, func(_n: NpcActor) -> void:
		GameState.restore_full()
		AudioManager.play_sfx("pickup_heart")
		GameState.notify("Vitality & Mana Fully Restored!", Color(0.48, 1.0, 0.76))
	)
	WorldProps.add_door_portal(root, Vector3(0.0, 0.0, 0), "sunvale_hamlet", "from_healer", "Exit Village")
	return {"min": Vector2(1.5, 1.5), "max": Vector2(5.5, 4.0)}


# --- Main Village Hub (5 Exits, Cottages, NPCs, Secret Rooftop Ledge!) ---

static func _build_sunvale_hamlet(root: Node3D, theme: String, vfx: VFXManager, proj: Node3D, pick: Node3D) -> Dictionary:
	_add_block(root, Vector3(14, -2, 0), Vector3(38, 4, 4.6), theme)
	_add_block(root, Vector3(45, -2, 0), Vector3(26, 4, 4.6), theme)
	_add_block(root, Vector3(35, 1.4, 0), Vector3(5.2, 0.9, 3.6), theme)
	_add_block(root, Vector3(20, 4.6, 0), Vector3(7.0, 0.85, 3.6), theme) # upper secret balcony
	_add_block(root, Vector3(9.5, 6.9, 0), Vector3(5.5, 0.85, 3.6), theme) # treetop chest ledge
	_add_block(root, Vector3(-5.5, 4, 0), Vector3(3, 16, 5), theme, false)
	_add_block(root, Vector3(60, 4, 0), Vector3(3, 16, 5), theme, false)
	_add_water_pool(root, Vector3(35, -2.5, 0), Vector3(10, 2.5, 3.4))

	# Handcrafted village architecture & lush dressing
	WorldDecor.add_cottage(root, Vector3(4.0, 0.0, 0), Color(0.58, 0.48, 0.36), Color(0.56, 0.24, 0.2), 5.2, 3.6)
	WorldDecor.add_cottage(root, Vector3(15.0, 0.0, 0), Color(0.46, 0.46, 0.56), Color(0.28, 0.24, 0.46), 6.2, 4.2)
	WorldDecor.add_cottage(root, Vector3(26.0, 0.0, 0), Color(0.44, 0.56, 0.48), Color(0.18, 0.42, 0.34), 5.4, 3.8)
	for tx in [-1.5, 9.8, 21.0, 32.0, 43.0, 49.5]:
		WorldDecor.add_tree(root, Vector3(tx, 0.0, 0), 0.95 + fmod(absf(tx), 0.4), Color(0.16, 0.48, 0.24))
	WorldDecor.add_stone_arch(root, Vector3(55.5, 0.0, 0), Color(0.36, 0.4, 0.38))
	WorldDecor.add_signpost(root, Vector3(31.0, 0.0, 0), "East: Caves")
	WorldDecor.add_ambient_particles(root, Vector3(28.0, 5.0, 0.0), "forest")

	_add_lamp(root, Vector3(7.0, 3.1, -1.0), Color(1.0, 0.85, 0.45))
	_add_lamp(root, Vector3(19.0, 3.1, -1.0), Color(1.0, 0.85, 0.45))
	_add_lamp(root, Vector3(29.0, 3.1, -1.0), Color(0.52, 1.0, 0.78))
	_add_lamp(root, Vector3(52.0, 3.2, -1.0), Color(1.0, 0.8, 0.4))

	WorldProps.add_door_portal(root, Vector3(4.0, 0.0, 0), "hero_cottage", "from_hamlet", "Kael's Cottage")
	WorldProps.add_door_portal(root, Vector3(15.0, 0.0, 0), "elder_hall", "from_hamlet", "Elder's Hall")
	WorldProps.add_door_portal(root, Vector3(26.0, 0.0, 0), "healer_sanctuary", "from_hamlet", "Healer")
	WorldProps.add_checkpoint(root, Vector3(11.5, 0.0, 0), "sunvale_hamlet", "spawn_center", vfx)
	WorldProps.add_chest(root, Vector3(9.5, 7.35, 0), "chest_hamlet_secret", {"kind": "coins", "amount": 110}, vfx)
	WorldProps.add_breakable_urn(root, Vector3(18.5, 0, 0), vfx, pick)
	WorldProps.add_breakable_urn(root, Vector3(19.6, 0, 0), vfx, pick)
	var guard_lines: Array[String] = ["Monsters prowl beyond the bridge, Kael.", "Practice your 3-hit sword combo before entering Whispering Caves!"]
	WorldProps.add_npc(root, Vector3(48.0, 0.0, 0), "Warden Bran", Color(0.32, 0.4, 0.56), guard_lines)
	_spawn_enemy(root, "mossling", Vector3(41.5, 0.4, 0), 1.0, vfx, proj, pick)
	WorldProps.add_portal(root, Vector3(55.5, 0.0, 0), "whispering_caves", "from_forest", "Whispering Caves")
	return {"min": Vector2(2.0, 1.5), "max": Vector2(53.0, 9.5)}


static func _build_whispering_caves(root: Node3D, theme: String, vfx: VFXManager, proj: Node3D, pick: Node3D) -> Dictionary:
	_add_block(root, Vector3(10, -2, 0), Vector3(28, 4, 4.5), theme)
	_add_block(root, Vector3(34, -3.5, 0), Vector3(14, 4, 4.5), theme)
	_add_block(root, Vector3(52, -2, 0), Vector3(18, 4, 4.5), theme)
	_add_block(root, Vector3(27, 2.2, 0), Vector3(5.0, 0.9, 3.6), theme)
	_add_block(root, Vector3(39, 4.6, 0), Vector3(7.0, 0.9, 3.6), theme)
	_add_block(root, Vector3(-5.5, 4, 0), Vector3(3, 16, 5), theme, false)
	_add_block(root, Vector3(62, 4, 0), Vector3(3, 16, 5), theme, false)
	for cx in [6, 15, 29, 44, 54]:
		WorldDecor.add_crystal_cluster(root, Vector3(cx, 0.0 if cx != 29 else -1.5, 0), Color(0.35, 0.88, 1.0))
	WorldDecor.add_ambient_particles(root, Vector3(28, 5, 0), "cave")
	WorldProps.add_moving_platform(root, Vector3(18, 0.0, 0), Vector3(18, 3.8, 0), Vector3(4.2, 0.8, 3.4), theme, 0.65)
	WorldProps.add_hazard(root, Vector3(34, -1.2, 0), Vector3(12, 0.5, 3.2), Color(0.25, 0.8, 1.0), 14.0)
	_add_lamp(root, Vector3(12, 3.5, -1), Color(0.45, 0.88, 1.0), 1.8)
	_add_lamp(root, Vector3(39, 7.2, -1), Color(0.45, 0.88, 1.0), 2.0)

	WorldProps.add_portal(root, Vector3(-1.5, 0, 0), "sunvale_hamlet", "from_caves", "Sunvale Hamlet")
	WorldProps.add_checkpoint(root, Vector3(4.0, 0, 0), "whispering_caves", "from_forest", vfx)
	WorldProps.add_spell_shrine(root, Vector3(39, 5.05, 0), "arcane_bolt", vfx)
	WorldProps.add_cracked_wall(root, Vector3(45, 2.2, 0), "wall_cave_secret", Vector3(1.2, 4.4, 3.6), vfx)
	WorldProps.add_chest(root, Vector3(48, 0, 0), "chest_cave_gale", {"kind": "weapon", "id": "gale_blade"}, vfx)
	_spawn_enemy(root, "gloom_bat", Vector3(14, 3.4, 0), 1.1, vfx, proj, pick)
	_spawn_enemy(root, "horn_charger", Vector3(33, 0.0, 0), 1.0, vfx, proj, pick)
	_spawn_enemy(root, "wisp_caster", Vector3(48, 3.0, 0), 1.0, vfx, proj, pick)
	WorldProps.add_portal(root, Vector3(58, 0, 0), "sunken_ruins", "from_caves", "Sunken Ruins")
	return {"min": Vector2(2.0, 1.5), "max": Vector2(54.0, 9.0)}


static func _build_sunken_ruins(root: Node3D, theme: String, vfx: VFXManager, proj: Node3D, pick: Node3D) -> Dictionary:
	_add_block(root, Vector3(14, -2, 0), Vector3(36, 4, 4.5), theme)
	_add_block(root, Vector3(48, -2, 0), Vector3(38, 4, 4.5), theme)
	_add_block(root, Vector3(22, 2.8, 0), Vector3(6.5, 0.9, 3.6), theme)
	_add_block(root, Vector3(-5.5, 4, 0), Vector3(3, 16, 5), theme, false)
	_add_block(root, Vector3(68, 4, 0), Vector3(3, 16, 5), theme, false)
	for ax in [8, 22, 39, 57]:
		WorldDecor.add_stone_arch(root, Vector3(ax, 0.0, 0), Color(0.38, 0.42, 0.36))
	WorldDecor.add_ambient_particles(root, Vector3(32, 5, 0), "ruins")
	WorldProps.add_locked_door_with_switch(root, Vector3(30, 2.1, 0), Vector3(22, 3.3, 0), "door_ruins_boss", vfx)
	_add_lamp(root, Vector3(22, 5.2, -1), Color(1.0, 0.85, 0.45))
	_add_lamp(root, Vector3(48, 4.2, -1), Color(0.6, 1.0, 0.52), 2.0, 12.0)

	WorldProps.add_portal(root, Vector3(-1.5, 0, 0), "whispering_caves", "from_ruins", "Whispering Caves")
	WorldProps.add_checkpoint(root, Vector3(3.5, 0, 0), "sunken_ruins", "from_caves", vfx)
	WorldProps.add_spell_shrine(root, Vector3(12, 0, 0), "cinder_bomb", vfx)
	WorldProps.add_chest(root, Vector3(24, 3.25, 0), "chest_ruins_ember", {"kind": "crest", "id": "ember_crest"}, vfx)
	WorldProps.add_chest(root, Vector3(56, 0, 0), "chest_ruins_claymore", {"kind": "weapon", "id": "runed_claymore"}, vfx)
	_spawn_enemy(root, "bramble_snap", Vector3(18, 0.2, 0), 1.15, vfx, proj, pick)
	_spawn_enemy(root, "mossling", Vector3(26, 0.2, 0), 1.2, vfx, proj, pick)
	_spawn_boss(root, "elderroot_colossus", Vector3(48, 0.2, 0), vfx, proj, pick)
	WorldProps.add_portal(root, Vector3(64.5, 0, 0), "ashen_graveyard", "from_ruins", "Ashen Graveyard")
	return {"min": Vector2(2.0, 1.5), "max": Vector2(61.0, 10.0)}


static func _build_ashen_graveyard(root: Node3D, theme: String, vfx: VFXManager, proj: Node3D, pick: Node3D) -> Dictionary:
	_add_block(root, Vector3(12, -2, 0), Vector3(30, 4, 4.5), theme)
	_add_block(root, Vector3(38, -2, 0), Vector3(16, 4, 4.5), theme)
	_add_block(root, Vector3(56, -2, 0), Vector3(14, 4, 4.5), theme)
	_add_block(root, Vector3(24, 3.6, 0), Vector3(5.0, 0.9, 3.6), theme)
	_add_block(root, Vector3(-5.5, 4, 0), Vector3(3, 16, 5), theme, false)
	_add_block(root, Vector3(64, 4, 0), Vector3(3, 16, 5), theme, false)
	for gx in [6, 11, 18, 34, 42, 53]:
		WorldDecor.add_gravestone(root, Vector3(gx, 0.0, 0))
	WorldDecor.add_ambient_particles(root, Vector3(28, 5, 0), "graveyard")
	WorldProps.add_grapple_anchor(root, Vector3(28, 5.2, 0))
	WorldProps.add_grapple_anchor(root, Vector3(47, 5.0, 0))
	WorldProps.add_hazard(root, Vector3(28.5, -2.5, 0), Vector3(5.0, 0.6, 3.4), Color(0.55, 0.28, 0.85), 16.0)
	_add_lamp(root, Vector3(10, 3.0, -1), Color(0.75, 0.62, 1.0))

	WorldProps.add_portal(root, Vector3(-1.5, 0, 0), "sunken_ruins", "from_graveyard", "Sunken Ruins")
	WorldProps.add_checkpoint(root, Vector3(4.0, 0, 0), "ashen_graveyard", "from_ruins", vfx)
	WorldProps.add_spell_shrine(root, Vector3(14, 0, 0), "zephyr_grasp", vfx)
	WorldProps.add_chest(root, Vector3(38, 0, 0), "chest_grave_plate", {"kind": "armor", "id": "steel_plate"}, vfx)
	_spawn_enemy(root, "wisp_caster", Vector3(20, 2.8, 0), 1.3, vfx, proj, pick)
	_spawn_enemy(root, "hollow_knight", Vector3(38, 0.3, 0), 1.0, vfx, proj, pick)
	_spawn_enemy(root, "gloom_bat", Vector3(52, 3.6, 0), 1.4, vfx, proj, pick)
	WorldProps.add_portal(root, Vector3(59.5, 0, 0), "frostpeak_pass", "from_graveyard", "Frostpeak Pass")
	return {"min": Vector2(2.0, 1.5), "max": Vector2(56.0, 10.0)}


static func _build_frostpeak_pass(root: Node3D, theme: String, vfx: VFXManager, proj: Node3D, pick: Node3D) -> Dictionary:
	_add_block(root, Vector3(8, -2, 0), Vector3(24, 4, 4.5), theme)
	_add_block(root, Vector3(28, 0, 0), Vector3(14, 4, 4.5), theme)
	_add_block(root, Vector3(48, 2, 0), Vector3(26, 4, 4.5), theme)
	_add_block(root, Vector3(-5.5, 4, 0), Vector3(3, 18, 5), theme, false)
	_add_block(root, Vector3(63, 6, 0), Vector3(3, 18, 5), theme, false)
	for tx in [4, 14, 44, 54]:
		WorldDecor.add_tree(root, Vector3(tx, 0.0 if tx < 20 else 4.0, 0), 1.05, Color(0.68, 0.86, 0.94))
	WorldDecor.add_ambient_particles(root, Vector3(28, 7, 0), "snow")
	WorldProps.add_moving_platform(root, Vector3(19, 1.8, 0), Vector3(24, 3.8, 0), Vector3(4.5, 0.8, 3.4), theme, 0.7)
	WorldProps.add_grapple_anchor(root, Vector3(37, 6.2, 0))
	_add_lamp(root, Vector3(48, 6.8, -1), Color(0.65, 0.92, 1.0))

	WorldProps.add_portal(root, Vector3(-1.5, 0, 0), "ashen_graveyard", "from_snow", "Ashen Graveyard")
	WorldProps.add_checkpoint(root, Vector3(3.5, 0, 0), "frostpeak_pass", "from_graveyard", vfx)
	WorldProps.add_chest(root, Vector3(28, 2.0, 0), "chest_frost_sword", {"kind": "weapon", "id": "frostfang"}, vfx)
	_spawn_enemy(root, "horn_charger", Vector3(28, 2.3, 0), 1.45, vfx, proj, pick)
	_spawn_enemy(root, "hollow_knight", Vector3(46, 4.3, 0), 1.15, vfx, proj, pick)
	_spawn_enemy(root, "wisp_caster", Vector3(52, 6.8, 0), 1.35, vfx, proj, pick)
	WorldProps.add_portal(root, Vector3(58.5, 4.0, 0), "frost_citadel", "from_snow", "Frost Citadel")
	return {"min": Vector2(2.0, 2.0), "max": Vector2(56.0, 12.0)}


static func _build_frost_citadel(root: Node3D, theme: String, vfx: VFXManager, proj: Node3D, pick: Node3D) -> Dictionary:
	_add_block(root, Vector3(12, -2, 0), Vector3(32, 4, 4.5), theme)
	_add_block(root, Vector3(46, -2, 0), Vector3(38, 4, 4.5), theme)
	_add_block(root, Vector3(-5.5, 4, 0), Vector3(3, 18, 5), theme, false)
	_add_block(root, Vector3(66, 4, 0), Vector3(3, 18, 5), theme, false)
	for cx in [8, 20, 34, 58]:
		WorldDecor.add_crystal_cluster(root, Vector3(cx, 0.0, 0), Color(0.6, 0.94, 1.0))
	WorldDecor.add_stone_arch(root, Vector3(28, 0.0, 0), Color(0.32, 0.56, 0.74), 5.0, 5.4)
	WorldDecor.add_ambient_particles(root, Vector3(32, 6, 0), "ice_castle")
	_add_lamp(root, Vector3(18, 4.0, -1), Color(0.55, 0.9, 1.0), 2.0)
	_add_lamp(root, Vector3(46, 4.8, -1), Color(0.65, 0.95, 1.0), 2.2, 14.0)

	WorldProps.add_portal(root, Vector3(-1.5, 0, 0), "frostpeak_pass", "from_citadel", "Frostpeak Pass")
	WorldProps.add_checkpoint(root, Vector3(3.5, 0, 0), "frost_citadel", "from_snow", vfx)
	WorldProps.add_spell_shrine(root, Vector3(14, 0, 0), "phase_shift", vfx)
	WorldProps.add_chest(root, Vector3(22, 0, 0), "chest_citadel_frost", {"kind": "crest", "id": "frost_crest"}, vfx)
	_spawn_boss(root, "glacier_warden", Vector3(46, 0.3, 0), vfx, proj, pick)
	WorldProps.add_portal(root, Vector3(62.5, 0, 0), "eclipse_keep", "from_citadel", "Eclipse Keep")
	return {"min": Vector2(2.0, 1.5), "max": Vector2(60.0, 11.0)}


static func _build_eclipse_keep(root: Node3D, theme: String, vfx: VFXManager, proj: Node3D, pick: Node3D) -> Dictionary:
	_add_block(root, Vector3(12, -2, 0), Vector3(30, 4, 4.5), theme)
	_add_block(root, Vector3(46, -2, 0), Vector3(32, 4, 4.5), theme)
	_add_block(root, Vector3(-5.5, 4, 0), Vector3(3, 18, 5), theme, false)
	_add_block(root, Vector3(64, 4, 0), Vector3(3, 18, 5), theme, false)
	for ax in [8, 22, 42, 56]:
		WorldDecor.add_stone_arch(root, Vector3(ax, 0.0, 0), Color(0.32, 0.2, 0.24), 4.6, 5.2)
	WorldDecor.add_ambient_particles(root, Vector3(30, 4, 0), "castle")
	WorldProps.add_phase_platform(root, Vector3(28.5, 1.2, 0), Vector3(6.5, 0.9, 3.6))
	WorldProps.add_hazard(root, Vector3(28.5, -2.5, 0), Vector3(9.0, 0.6, 3.4), Color(1.0, 0.32, 0.14), 18.0)
	_add_lamp(root, Vector3(12, 3.8, -1), Color(1.0, 0.45, 0.32), 2.0)
	_add_lamp(root, Vector3(48, 3.8, -1), Color(1.0, 0.45, 0.32), 2.0)

	WorldProps.add_portal(root, Vector3(-1.5, 0, 0), "frost_citadel", "from_keep", "Frost Citadel")
	WorldProps.add_checkpoint(root, Vector3(3.5, 0, 0), "eclipse_keep", "from_citadel", vfx)
	WorldProps.add_chest(root, Vector3(20, 0, 0), "chest_keep_mail", {"kind": "armor", "id": "aether_mail"}, vfx)
	WorldProps.add_chest(root, Vector3(52, 0, 0), "chest_keep_void", {"kind": "crest", "id": "void_crest"}, vfx)
	_spawn_enemy(root, "hollow_knight", Vector3(39, 0.3, 0), 1.35, vfx, proj, pick)
	_spawn_enemy(root, "wisp_caster", Vector3(46, 3.0, 0), 1.5, vfx, proj, pick)
	_spawn_enemy(root, "horn_charger", Vector3(53, 0.3, 0), 1.55, vfx, proj, pick)
	WorldProps.add_portal(root, Vector3(60.5, 0, 0), "aether_sanctum", "from_keep", "Aether Sanctum")
	return {"min": Vector2(2.0, 1.5), "max": Vector2(58.0, 10.0)}


static func _build_aether_sanctum(root: Node3D, theme: String, vfx: VFXManager, proj: Node3D, pick: Node3D) -> Dictionary:
	_add_block(root, Vector3(24, -2, 0), Vector3(56, 4, 4.5), theme)
	_add_block(root, Vector3(-5.5, 4, 0), Vector3(3, 18, 5), theme, false)
	_add_block(root, Vector3(54, 4, 0), Vector3(3, 18, 5), theme, false)
	for cx in [12, 26, 40]:
		WorldDecor.add_crystal_cluster(root, Vector3(cx, 0.0, -0.4), Color(0.84, 0.56, 1.0))
	WorldDecor.add_ambient_particles(root, Vector3(26, 6, 0), "sanctum")
	WorldProps.add_phase_platform(root, Vector3(18, 3.4, 0), Vector3(6.5, 0.9, 3.6))
	WorldProps.add_phase_platform(root, Vector3(34, 3.4, 0), Vector3(6.5, 0.9, 3.6))
	_add_lamp(root, Vector3(26, 6.2, -1), Color(0.84, 0.56, 1.0), 2.5, 18.0)

	WorldProps.add_portal(root, Vector3(-1.5, 0, 0), "eclipse_keep", "from_sanctum", "Eclipse Keep")
	WorldProps.add_checkpoint(root, Vector3(3.5, 0, 0), "aether_sanctum", "from_keep", vfx)
	_spawn_boss(root, "eclipse_sovereign", Vector3(28, 3.6, 0), vfx, proj, pick)
	return {"min": Vector2(2.0, 2.0), "max": Vector2(48.0, 12.0)}
