extends Control
## Atmospheric moonlit ruin-forest 3D diorama Main Menu (v1.3.0).

var _diorama_hero: PlayerModel
var _settings_panel: PanelContainer
var _status_label: Label
var _waystone_ring: MeshInstance3D


func _ready() -> void:
	GameState.is_in_game = false
	GameState.is_paused = false
	AudioManager.play_music("menu")
	_build_3d_backdrop()
	_build_ui()


func _build_3d_backdrop() -> void:
	var svc := SubViewportContainer.new()
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(svc)

	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.own_world_3d = true
	svc.add_child(vp)

	var world := Node3D.new()
	vp.add_child(world)

	var env := Environment.new()
	var sky := Sky.new()
	var pmat := PanoramaSkyMaterial.new()
	pmat.panorama = ProceduralTextures.get_hdri_sky_texture("graveyard", Color(0.03, 0.05, 0.14), Color(0.11, 0.25, 0.36), Color(0.76, 0.90, 1.0))
	sky.sky_material = pmat
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.32, 0.50, 0.68)
	env.ambient_light_energy = 0.62
	env.fog_enabled = true
	env.fog_light_color = Color(0.09, 0.20, 0.30)
	env.fog_density = 0.024
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = GraphicsManager.current_preset >= GraphicsManager.PRESET_MEDIUM
	env.glow_intensity = 0.55
	env.glow_bloom = 0.16
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.05
	env.adjustment_contrast = 1.10
	env.adjustment_saturation = 1.12
	var we := WorldEnvironment.new(); we.environment = env
	world.add_child(we)

	# Moonlight rim + warm lantern key light
	var moon_dir := DirectionalLight3D.new()
	moon_dir.rotation_degrees = Vector3(-28, -36, 0)
	moon_dir.light_color = Color(0.72, 0.86, 1.0)
	moon_dir.light_energy = 1.25
	world.add_child(moon_dir)

	var warm_key := OmniLight3D.new()
	warm_key.position = Vector3(-0.2, 2.2, 2.8)
	warm_key.light_color = Color(1.0, 0.80, 0.48)
	warm_key.light_energy = 2.0
	warm_key.omni_range = 10.0
	world.add_child(warm_key)

	# Soft glowing crescent/full moon positioned cleanly upper-left clear of Kael's head & trees!
	var moon := MeshInstance3D.new()
	var mm := SphereMesh.new(); mm.radius = 2.1; mm.height = 4.2
	moon.mesh = mm; moon.position = Vector3(-0.6, 5.9, -20.5)
	moon.material_override = ProceduralTextures.get_emissive_material(Color(0.86, 0.94, 1.0), 0.98)
	moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(moon)

	# Rolling twilight ground & mossy stone altar plinth (tiled UVs for crisp Displacement & AO!)
	var ground := MeshInstance3D.new()
	ground.mesh = ProceduralTextures.make_tiled_box_mesh(Vector3(48.0, 1.0, 32.0), 3.4)
	ground.position = Vector3(0.0, -0.82, -6.0)
	ground.material_override = ProceduralTextures.get_ground_material("forest", false)
	world.add_child(ground)

	var grass := MeshInstance3D.new()
	var grm := BoxMesh.new(); grm.size = Vector3(48.0, 0.22, 32.0)
	grass.mesh = grm; grass.position = Vector3(0.0, -0.24, -6.0)
	grass.material_override = ProceduralTextures.get_cap_material("forest")
	world.add_child(grass)

	var plinth := MeshInstance3D.new()
	var pm := CylinderMesh.new(); pm.top_radius = 1.95; pm.bottom_radius = 2.35; pm.height = 0.42; pm.radial_segments = 16
	plinth.mesh = pm; plinth.position = Vector3(1.85, -0.02, 0.0)
	plinth.material_override = ProceduralTextures.get_ground_material("ruins", false)
	world.add_child(plinth)

	# Flanking silhouetted stone arch, glowing Waystone, sculpted pine trees & warm lantern
	WorldDecor.add_stone_arch(world, Vector3(1.85, 0.0, -1.6), Color(0.28, 0.34, 0.36), 7.2, 5.4)
	var ws := ModelLoader.instantiate_glb("res://resources/models/prop_waystone.glb")
	ws.position = Vector3(3.75, -0.1, -1.9)
	ws.scale = Vector3.ONE * 1.12
	world.add_child(ws)

	_waystone_ring = MeshInstance3D.new()
	var tm := TorusMesh.new(); tm.inner_radius = 0.48; tm.outer_radius = 0.56
	_waystone_ring.mesh = tm; _waystone_ring.position = Vector3(3.75, 1.80, -1.9)
	_waystone_ring.rotation = Vector3(0.25, 0.0, 0.22)
	_waystone_ring.material_override = ProceduralTextures.get_emissive_material(Color(0.38, 0.92, 1.0), 2.2)
	world.add_child(_waystone_ring)

	WorldDecor.add_lantern(world, Vector3(-0.75, -0.12, -1.4), Color(1.0, 0.78, 0.34), 2.2, 9.0)
	WorldDecor.add_tree(world, Vector3(-3.6, -0.2, 0), 1.35, Color(0.14, 0.36, 0.24), -4.8, true)
	WorldDecor.add_tree(world, Vector3(6.8, -0.2, 0), 1.5, Color(0.14, 0.34, 0.24), -5.4, true)
	WorldDecor.add_tree(world, Vector3(-1.4, -0.2, 0), 1.15, Color(0.12, 0.30, 0.22), -7.6, true)
	WorldDecor.add_tree(world, Vector3(4.2, -0.2, 0), 1.25, Color(0.12, 0.30, 0.22), -8.2, true)
	WorldDecor.add_ambient_particles(world, Vector3(1.8, 2.4, -1.0), "forest")
	WorldDecor.add_volumetric_shafts(world, 0.4, 3.8, 7.6, Color(0.72, 0.88, 1.0, 0.14), 3, -24.0, 9.8)

	# Distant mountain silhouettes
	for cfg in [[-7.0, 12.0, -17.0, 7.5], [1.5, 14.0, -21.0, 9.0], [10.0, 15.0, -19.0, 8.2]]:
		var mtn := MeshInstance3D.new()
		var cm := CylinderMesh.new(); cm.top_radius = 0.8; cm.bottom_radius = cfg[3]; cm.height = cfg[1]; cm.radial_segments = 6
		mtn.mesh = cm; mtn.position = Vector3(cfg[0], cfg[1] * 0.38 - 1.5, cfg[2])
		mtn.material_override = ProceduralTextures.get_simple_material(Color(0.06, 0.12, 0.20), 0.96)
		world.add_child(mtn)

	# Kael in crisp 3/4 heroic stance facing toward the viewer (local +Z -> world -0.42 rad)!
	_diorama_hero = PlayerModel.new()
	_diorama_hero.position = Vector3(1.85, 0.18, 0.0)
	_diorama_hero.rotation.y = -PI * 0.5 - 0.42
	world.add_child(_diorama_hero)

	var cam := Camera3D.new()
	cam.fov = 44.0
	cam.position = Vector3(0.45, 1.85, 5.75)
	cam.look_at_from_position(cam.position, Vector3(1.55, 1.45, -0.4), Vector3.UP)
	cam.current = true
	world.add_child(cam)


func _process(delta: float) -> void:
	if _diorama_hero != null:
		_diorama_hero.update_pose(delta, Vector3.ZERO, true, 1.0, false, false, 0.0, 0.0)
		_diorama_hero.rotation.y = -PI * 0.5 - 0.42 + sin(Time.get_ticks_msec() * 0.00055) * 0.28
	if _waystone_ring != null:
		_waystone_ring.rotation.y += delta * 1.15


func _build_ui() -> void:
	var grad := ColorRect.new()
	grad.set_anchors_preset(Control.PRESET_FULL_RECT)
	grad.color = Color(0.02, 0.04, 0.09, 0.26)
	grad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(grad)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 68)
	margin.add_theme_constant_override("margin_top", 56)
	margin.add_theme_constant_override("margin_bottom", 48)
	add_child(margin)

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 16)
	col.custom_minimum_size = Vector2(400, 0)
	col.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	margin.add_child(col)

	var title := Label.new()
	title.text = "AETHERBLADE\nCHRONICLES"
	title.add_theme_font_size_override("font_size", 52)
	title.add_theme_color_override("font_color", Color(0.94, 0.97, 1.0))
	title.add_theme_color_override("font_outline_color", Color(0.04, 0.10, 0.22))
	title.add_theme_constant_override("outline_size", 9)
	col.add_child(title)

	var sub := Label.new()
	sub.text = "A 2.5D Action-Adventure Across Vaeloria"
	sub.add_theme_font_size_override("font_size", 18)
	sub.add_theme_color_override("font_color", Color(0.55, 0.88, 1.0))
	col.add_child(sub)

	var has_save := SaveManager.has_save()
	var btn_cont := _make_btn("CONTINUE", Color(0.18, 0.56, 0.48))
	btn_cont.disabled = not has_save
	btn_cont.pressed.connect(_on_continue)
	col.add_child(btn_cont)

	var btn_new := _make_btn("NEW GAME", Color(0.2, 0.44, 0.78))
	btn_new.pressed.connect(_on_new_game)
	col.add_child(btn_new)

	var btn_set := _make_btn("SETTINGS", Color(0.24, 0.28, 0.40))
	btn_set.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		_settings_panel.visible = not _settings_panel.visible
	)
	col.add_child(btn_set)

	if not OS.has_feature("web"):
		var btn_quit := _make_btn("QUIT", Color(0.45, 0.2, 0.24))
		btn_quit.pressed.connect(func() -> void: get_tree().quit())
		col.add_child(btn_quit)

	_status_label = Label.new()
	_status_label.text = "Save ready" if has_save else "Ready for a new journey"
	_status_label.add_theme_color_override("font_color", Color(0.78, 0.86, 0.96))
	col.add_child(_status_label)

	_build_settings_panel()


func _make_btn(label: String, tint: Color) -> Button:
	var b := Button.new()
	b.text = label
	b.custom_minimum_size = Vector2(290, 52)
	b.add_theme_font_size_override("font_size", 20)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(tint.r, tint.g, tint.b, 0.92)
	sb.corner_radius_top_left = 10; sb.corner_radius_top_right = 10
	sb.corner_radius_bottom_left = 10; sb.corner_radius_bottom_right = 10
	sb.border_width_left = 2; sb.border_width_top = 2; sb.border_width_right = 2; sb.border_width_bottom = 2
	sb.border_color = tint.lightened(0.38)
	b.add_theme_stylebox_override("normal", sb)
	return b


func _build_settings_panel() -> void:
	_settings_panel = PanelContainer.new()
	_settings_panel.visible = false
	_settings_panel.set_anchors_preset(Control.PRESET_CENTER)
	_settings_panel.offset_left = -190; _settings_panel.offset_right = 190
	_settings_panel.offset_top = -170; _settings_panel.offset_bottom = 170
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.09, 0.16, 0.94)
	sb.corner_radius_top_left = 14; sb.corner_radius_top_right = 14
	sb.corner_radius_bottom_left = 14; sb.corner_radius_bottom_right = 14
	_settings_panel.add_theme_stylebox_override("panel", sb)
	add_child(_settings_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 20); m.add_theme_constant_override("margin_right", 20)
	m.add_theme_constant_override("margin_top", 20); m.add_theme_constant_override("margin_bottom", 20)
	m.add_child(v)
	_settings_panel.add_child(m)

	var h := Label.new(); h.text = "Settings"; h.add_theme_font_size_override("font_size", 24)
	v.add_child(h)

	v.add_child(_make_slider("Music Volume", GameState.music_volume, func(val: float) -> void: GameState.music_volume = val; GameState.settings_changed.emit()))
	v.add_child(_make_slider("SFX Volume", GameState.sfx_volume, func(val: float) -> void: GameState.sfx_volume = val; GameState.settings_changed.emit()))

	var gfx_btn := Button.new()
	gfx_btn.text = "Graphics: %s" % GraphicsManager.preset_name(GameState.graphics_preset)
	gfx_btn.pressed.connect(func() -> void:
		var nxt := (GameState.graphics_preset + 1) % 3
		GraphicsManager.apply_preset(nxt)
		gfx_btn.text = "Graphics: %s" % GraphicsManager.preset_name(nxt)
	)
	v.add_child(gfx_btn)

	var close_btn := Button.new(); close_btn.text = "Close"
	close_btn.pressed.connect(func() -> void: _settings_panel.visible = false)
	v.add_child(close_btn)


func _make_slider(title: String, initial: float, cb: Callable) -> VBoxContainer:
	var box := VBoxContainer.new()
	var lbl := Label.new(); lbl.text = "%s: %d%%" % [title, int(round(initial * 100.0))]
	var sl := HSlider.new(); sl.min_value = 0.0; sl.max_value = 1.0; sl.step = 0.05; sl.value = initial
	sl.value_changed.connect(func(v: float) -> void:
		lbl.text = "%s: %d%%" % [title, int(round(v * 100.0))]
		cb.call(v)
	)
	box.add_child(lbl); box.add_child(sl)
	return box


func _on_new_game() -> void:
	AudioManager.play_sfx("ui_confirm")
	GameState.reset_new_game()
	SaveManager.save_game()
	get_tree().change_scene_to_file("res://scenes/main/game_world.tscn")


func _on_continue() -> void:
	AudioManager.play_sfx("ui_confirm")
	var res := SaveManager.load_game()
	if bool(res.get("ok", false)):
		get_tree().change_scene_to_file("res://scenes/main/game_world.tscn")
	else:
		_status_label.text = "Save corrupt or unreadable. Starting fresh recommended."
