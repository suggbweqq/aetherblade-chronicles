extends Control
## Premium 3D-backdrop Main Menu with New Game, Continue, Settings, and Quit (hidden on Web).

var _diorama_hero: Node3D
var _settings_panel: PanelContainer
var _status_label: Label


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
	var smat := ProceduralSkyMaterial.new()
	smat.sky_top_color = Color(0.05, 0.08, 0.19)
	smat.sky_horizon_color = Color(0.16, 0.34, 0.44)
	sky.sky_material = smat
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.65, 0.78)
	env.ambient_light_energy = 0.7
	var we := WorldEnvironment.new(); we.environment = env
	world.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -30, 0)
	sun.light_color = Color(0.95, 0.92, 0.8)
	sun.light_energy = 1.4
	world.add_child(sun)

	var plinth := MeshInstance3D.new()
	var pm := CylinderMesh.new(); pm.top_radius = 2.4; pm.bottom_radius = 2.8; pm.height = 0.6
	plinth.mesh = pm; plinth.position = Vector3(1.8, -0.3, 0)
	plinth.material_override = ProceduralTextures.get_ground_material("sanctum", true)
	world.add_child(plinth)

	_diorama_hero = PlayerModel.new()
	_diorama_hero.position = Vector3(1.8, 0.0, 0.0)
	world.add_child(_diorama_hero)

	var cam := Camera3D.new()
	cam.position = Vector3(0.4, 1.85, 6.2)
	cam.look_at_from_position(cam.position, Vector3(1.5, 1.1, 0.0), Vector3.UP)
	cam.current = true
	world.add_child(cam)


func _process(delta: float) -> void:
	if _diorama_hero != null:
		_diorama_hero.rotation.y += delta * 0.35


func _build_ui() -> void:
	var grad := ColorRect.new()
	grad.set_anchors_preset(Control.PRESET_FULL_RECT)
	grad.color = Color(0.03, 0.05, 0.1, 0.38)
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
	title.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
	title.add_theme_color_override("font_outline_color", Color(0.05, 0.12, 0.24))
	title.add_theme_constant_override("outline_size", 8)
	col.add_child(title)

	var sub := Label.new()
	sub.text = "A 2.5D Action-Adventure Across Vaeloria"
	sub.add_theme_font_size_override("font_size", 18)
	sub.add_theme_color_override("font_color", Color(0.55, 0.85, 0.96))
	col.add_child(sub)

	var has_save := SaveManager.has_save()
	var btn_cont := _make_btn("CONTINUE", Color(0.18, 0.56, 0.48))
	btn_cont.disabled = not has_save
	btn_cont.pressed.connect(_on_continue)
	col.add_child(btn_cont)

	var btn_new := _make_btn("NEW GAME", Color(0.2, 0.42, 0.72))
	btn_new.pressed.connect(_on_new_game)
	col.add_child(btn_new)

	var btn_set := _make_btn("SETTINGS", Color(0.26, 0.3, 0.42))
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
	_status_label.add_theme_color_override("font_color", Color(0.75, 0.84, 0.94))
	col.add_child(_status_label)

	_build_settings_panel()


func _make_btn(label: String, tint: Color) -> Button:
	var b := Button.new()
	b.text = label
	b.custom_minimum_size = Vector2(290, 52)
	b.add_theme_font_size_override("font_size", 20)
	var sb := StyleBoxFlat.new()
	sb.bg_color = tint
	sb.corner_radius_top_left = 10; sb.corner_radius_top_right = 10
	sb.corner_radius_bottom_left = 10; sb.corner_radius_bottom_right = 10
	sb.border_width_left = 2; sb.border_width_top = 2; sb.border_width_right = 2; sb.border_width_bottom = 2
	sb.border_color = tint.lightened(0.35)
	b.add_theme_stylebox_override("normal", sb)
	return b


func _build_settings_panel() -> void:
	_settings_panel = PanelContainer.new()
	_settings_panel.visible = false
	_settings_panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_settings_panel.offset_left = -430; _settings_panel.offset_right = -60
	_settings_panel.offset_top = -175; _settings_panel.offset_bottom = 175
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
