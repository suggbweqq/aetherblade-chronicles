extends CanvasLayer
## Multi-touch Android HUD: movement buttons, Jump, Attack, Magic, Cycle, Potion, Pause, Menu, Boss Bar & Notifications.

signal pause_requested
signal menu_requested(tab: String)

var player: PlayerController = null

var _hp_bar: ProgressBar
var _hp_lbl: Label
var _mana_bar: ProgressBar
var _xp_bar: ProgressBar
var _stats_lbl: Label
var _zone_lbl: Label
var _fps_lbl: Label
var _boss_box: VBoxContainer
var _boss_lbl: Label
var _boss_bar: ProgressBar
var _notify_lbl: Label
var _notify_timer: float = 0.0
var _spell_btn: Button
var _potion_btn: Button
var _left_btn: Button
var _right_btn: Button
var _touch_root: Control
var _left_held: bool = false
var _right_held: bool = false


func _ready() -> void:
	layer = 10
	_build_hud()
	GameState.health_changed.connect(_on_health)
	GameState.mana_changed.connect(_on_mana)
	GameState.xp_changed.connect(_on_xp)
	GameState.coins_changed.connect(func(_c: int) -> void: _refresh_stats())
	GameState.stats_changed.connect(_refresh_stats)
	GameState.spell_changed.connect(_on_spell)
	GameState.boss_bar_changed.connect(_on_boss_bar)
	GameState.notification_requested.connect(_on_notify)
	GameState.settings_changed.connect(_apply_touch_prefs)
	_on_health(GameState.health, GameState.get_max_health())
	_on_mana(GameState.mana, GameState.get_max_mana())
	_on_xp(GameState.xp, GameState.xp_required_for_level(GameState.level), GameState.level)
	_on_spell(GameState.active_spell)
	_refresh_stats()
	_apply_touch_prefs()


func set_zone_banner(name_text: String) -> void:
	if _zone_lbl != null:
		_zone_lbl.text = name_text


func _process(delta: float) -> void:
	if player != null and is_instance_valid(player):
		var axis := 0.0
		if _left_held: axis -= 1.0
		if _right_held: axis += 1.0
		player.touch_move_x = axis
	if _notify_timer > 0.0:
		_notify_timer -= delta
		if _notify_timer <= 0.0:
			_notify_lbl.visible = false
	if _fps_lbl != null:
		_fps_lbl.visible = GameState.show_fps
		if _fps_lbl.visible:
			_fps_lbl.text = "FPS: %d" % Engine.get_frames_per_second()


func _build_hud() -> void:
	# Safe-area margin root
	var top_margin := MarginContainer.new()
	top_margin.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_margin.add_theme_constant_override("margin_left", 22)
	top_margin.add_theme_constant_override("margin_right", 22)
	top_margin.add_theme_constant_override("margin_top", 16)
	add_child(top_margin)

	var top_row := HBoxContainer.new()
	top_margin.add_child(top_row)

	# Top-left status cluster
	var status := VBoxContainer.new()
	status.custom_minimum_size = Vector2(240, 0)
	status.add_theme_constant_override("separation", 4)
	top_row.add_child(status)

	_hp_bar = _make_bar(Color(0.88, 0.22, 0.28), 18)
	status.add_child(_hp_bar)
	_hp_lbl = Label.new()
	_hp_lbl.add_theme_font_size_override("font_size", 12)
	status.add_child(_hp_lbl)

	_mana_bar = _make_bar(Color(0.24, 0.64, 0.96), 12)
	status.add_child(_mana_bar)

	_xp_bar = _make_bar(Color(0.32, 0.9, 0.62), 6)
	status.add_child(_xp_bar)

	_stats_lbl = Label.new()
	_stats_lbl.add_theme_font_size_override("font_size", 14)
	_stats_lbl.add_theme_color_override("font_color", Color(1.0, 0.9, 0.55))
	status.add_child(_stats_lbl)

	var spacer := Control.new(); spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(spacer)

	# Center zone label
	_zone_lbl = Label.new()
	_zone_lbl.add_theme_font_size_override("font_size", 18)
	_zone_lbl.add_theme_color_override("font_color", Color(0.88, 0.95, 1.0))
	top_row.add_child(_zone_lbl)

	var spacer2 := Control.new(); spacer2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(spacer2)

	# Top-right quick buttons
	var tr := HBoxContainer.new()
	tr.add_theme_constant_override("separation", 8)
	top_row.add_child(tr)

	_fps_lbl = Label.new(); _fps_lbl.visible = false
	tr.add_child(_fps_lbl)

	var b_gear := _make_top_btn("GEAR")
	b_gear.pressed.connect(func() -> void: menu_requested.emit("gear"))
	tr.add_child(b_gear)

	var b_map := _make_top_btn("MAP")
	b_map.pressed.connect(func() -> void: menu_requested.emit("map"))
	tr.add_child(b_map)

	var b_pause := _make_top_btn("II")
	b_pause.pressed.connect(func() -> void: pause_requested.emit())
	tr.add_child(b_pause)

	# Boss bar
	_boss_box = VBoxContainer.new()
	_boss_box.visible = false
	_boss_box.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_boss_box.offset_left = 260; _boss_box.offset_right = -260
	_boss_box.offset_top = 74; _boss_box.offset_bottom = 122
	add_child(_boss_box)
	_boss_lbl = Label.new()
	_boss_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_lbl.add_theme_font_size_override("font_size", 18)
	_boss_box.add_child(_boss_lbl)
	_boss_bar = _make_bar(Color(0.86, 0.24, 0.65), 16)
	_boss_box.add_child(_boss_bar)

	# Notification toast
	_notify_lbl = Label.new()
	_notify_lbl.visible = false
	_notify_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notify_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_notify_lbl.offset_left = -280; _notify_lbl.offset_right = 280
	_notify_lbl.offset_top = 128; _notify_lbl.offset_bottom = 166
	_notify_lbl.add_theme_font_size_override("font_size", 20)
	_notify_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_notify_lbl.add_theme_constant_override("outline_size", 6)
	add_child(_notify_lbl)

	# Bottom multi-touch controls root
	_touch_root = Control.new()
	_touch_root.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_touch_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_touch_root)

	# Left movement buttons
	_left_btn = _make_touch_btn("<", Vector2(28, -118), Vector2(86, 86), Color(0.14, 0.2, 0.32, 0.78))
	_left_btn.button_down.connect(func() -> void: _left_held = true)
	_left_btn.button_up.connect(func() -> void: _left_held = false)
	_touch_root.add_child(_left_btn)

	_right_btn = _make_touch_btn(">", Vector2(128, -118), Vector2(86, 86), Color(0.14, 0.2, 0.32, 0.78))
	_right_btn.button_down.connect(func() -> void: _right_held = true)
	_right_btn.button_up.connect(func() -> void: _right_held = false)
	_touch_root.add_child(_right_btn)

	# Right action cluster (anchored bottom-right)
	var right_cluster := Control.new()
	right_cluster.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	right_cluster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_touch_root.add_child(right_cluster)

	var atk := _make_touch_btn("HIT", Vector2(-216, -124), Vector2(92, 92), Color(0.76, 0.24, 0.28, 0.84))
	atk.button_down.connect(func() -> void: if player != null: player.press_attack())
	right_cluster.add_child(atk)

	var jmp := _make_touch_btn("JUMP", Vector2(-112, -162), Vector2(88, 88), Color(0.2, 0.56, 0.44, 0.84))
	jmp.button_down.connect(func() -> void: if player != null: player.press_jump())
	jmp.button_up.connect(func() -> void: if player != null: player.release_jump())
	right_cluster.add_child(jmp)

	_spell_btn = _make_touch_btn("MAGIC", Vector2(-316, -108), Vector2(84, 84), Color(0.28, 0.42, 0.84, 0.84))
	_spell_btn.button_down.connect(func() -> void: if player != null: player.press_magic())
	right_cluster.add_child(_spell_btn)

	var cyc := _make_touch_btn("SWAP", Vector2(-304, -184), Vector2(68, 56), Color(0.32, 0.28, 0.56, 0.82))
	cyc.pressed.connect(func() -> void: GameState.cycle_spell())
	right_cluster.add_child(cyc)

	_potion_btn = _make_touch_btn("POT", Vector2(-108, -66), Vector2(78, 52), Color(0.68, 0.26, 0.46, 0.82))
	_potion_btn.pressed.connect(func() -> void: GameState.use_potion())
	right_cluster.add_child(_potion_btn)


func _make_bar(fill_col: Color, h: int) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(220, h)
	var bg := StyleBoxFlat.new(); bg.bg_color = Color(0.08, 0.1, 0.15, 0.85)
	bg.corner_radius_top_left = 4; bg.corner_radius_top_right = 4
	bg.corner_radius_bottom_left = 4; bg.corner_radius_bottom_right = 4
	var fg := StyleBoxFlat.new(); fg.bg_color = fill_col
	fg.corner_radius_top_left = 4; fg.corner_radius_top_right = 4
	fg.corner_radius_bottom_left = 4; fg.corner_radius_bottom_right = 4
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", fg)
	return b


func _make_top_btn(txt: String) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(66, 38)
	b.focus_mode = Control.FOCUS_NONE
	return b


func _make_touch_btn(txt: String, pos: Vector2, sz: Vector2, col: Color) -> Button:
	var b := Button.new()
	b.text = txt
	b.position = pos
	b.custom_minimum_size = sz
	b.size = sz
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 16)
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.corner_radius_top_left = 22; sb.corner_radius_top_right = 22
	sb.corner_radius_bottom_left = 22; sb.corner_radius_bottom_right = 22
	sb.border_width_left = 2; sb.border_width_top = 2; sb.border_width_right = 2; sb.border_width_bottom = 2
	sb.border_color = col.lightened(0.4)
	b.add_theme_stylebox_override("normal", sb)
	return b


func _apply_touch_prefs() -> void:
	if _touch_root != null:
		_touch_root.modulate.a = GameState.touch_opacity
		_touch_root.scale = Vector2.ONE * GameState.touch_scale
		_touch_root.position.y = GameState.touch_y_offset


func _on_health(cur: float, mx: float) -> void:
	if _hp_bar != null:
		_hp_bar.max_value = maxf(1.0, mx)
		_hp_bar.value = cur
		_hp_lbl.text = "HP %d / %d" % [int(round(cur)), int(round(mx))]


func _on_mana(cur: float, mx: float) -> void:
	if _mana_bar != null:
		_mana_bar.max_value = maxf(1.0, mx)
		_mana_bar.value = cur


func _on_xp(xp_val: int, req: int, _lv: int) -> void:
	if _xp_bar != null:
		_xp_bar.max_value = maxf(1.0, float(req))
		_xp_bar.value = float(xp_val)
	_refresh_stats()


func _refresh_stats() -> void:
	if _stats_lbl != null:
		var pts := "  ★%d" % GameState.attribute_points if GameState.attribute_points > 0 else ""
		_stats_lbl.text = "LV %d   Gold %d   Relics %d/3%s" % [GameState.level, GameState.coins, GameState.relics_collected.size(), pts]
	if _potion_btn != null:
		_potion_btn.text = "POT (%d)" % GameState.potions


func _on_spell(id: String) -> void:
	if _spell_btn == null:
		return
	if id == "":
		_spell_btn.text = "MAGIC"
	else:
		_spell_btn.text = str(GameData.get_spell(id).get("name", id)).split(" ")[0].to_upper()


func _on_boss_bar(vis: bool, boss_name: String, hp: float, max_hp: float, phase: int) -> void:
	if _boss_box == null:
		return
	_boss_box.visible = vis
	if vis:
		_boss_lbl.text = "%s  —  Phase %d" % [boss_name, phase]
		_boss_bar.max_value = maxf(1.0, max_hp)
		_boss_bar.value = hp


func _on_notify(msg: String, accent: Color) -> void:
	if _notify_lbl == null:
		return
	_notify_lbl.text = msg
	_notify_lbl.add_theme_color_override("font_color", accent)
	_notify_lbl.visible = true
	_notify_timer = 2.6
