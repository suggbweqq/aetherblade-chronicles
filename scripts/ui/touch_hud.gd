extends CanvasLayer
## Multi-touch Android HUD with explicit viewport-computed layout (guaranteed visible on all ratios).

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

# Explicit full-screen touch controls container & buttons
var _touch_root: Control
var _left_btn: TouchPadButton
var _right_btn: TouchPadButton
var _attack_btn: TouchPadButton
var _jump_btn: TouchPadButton
var _magic_btn: TouchPadButton
var _swap_btn: TouchPadButton
var _potion_btn: TouchPadButton
var _interact_btn: TouchPadButton

var _left_held: bool = false
var _right_held: bool = false
var _dpad_touch_id: int = -1
var _dpad_rect: Rect2 = Rect2()
var _dpad_center_x: float = 0.0


func _ready() -> void:
	layer = 10
	_build_hud()
	_connect_signals()
	_on_health(GameState.health, GameState.get_max_health())
	_on_mana(GameState.mana, GameState.get_max_mana())
	_on_xp(GameState.xp, GameState.xp_required_for_level(GameState.level), GameState.level)
	_on_spell(GameState.active_spell)
	_refresh_stats()
	_apply_touch_prefs()
	layout_controls()
	call_deferred("layout_controls")


func _connect_signals() -> void:
	GameState.health_changed.connect(_on_health)
	GameState.mana_changed.connect(_on_mana)
	GameState.xp_changed.connect(_on_xp)
	GameState.coins_changed.connect(_on_coins_changed)
	GameState.stats_changed.connect(_refresh_stats)
	GameState.spell_changed.connect(_on_spell)
	GameState.boss_bar_changed.connect(_on_boss_bar)
	GameState.notification_requested.connect(_on_notify)
	GameState.settings_changed.connect(_apply_touch_prefs)
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(layout_controls):
		vp.size_changed.connect(layout_controls)


func _on_coins_changed(_c: int) -> void:
	_refresh_stats()


func set_zone_banner(name_text: String) -> void:
	if _zone_lbl != null:
		_zone_lbl.text = name_text


func set_controls_visible(vis: bool) -> void:
	if _touch_root != null:
		_touch_root.visible = vis
	if not vis:
		_left_held = false
		_right_held = false
		_dpad_touch_id = -1
		for btn in _all_touch_buttons():
			if btn != null:
				btn.force_release()


func _all_touch_buttons() -> Array[TouchPadButton]:
	return [_left_btn, _right_btn, _attack_btn, _jump_btn, _magic_btn, _swap_btn, _potion_btn]


func get_touch_buttons() -> Dictionary:
	return {
		"left": _left_btn,
		"right": _right_btn,
		"attack": _attack_btn,
		"jump": _jump_btn,
		"magic": _magic_btn,
		"swap": _swap_btn,
		"potion": _potion_btn
	}


func _process(delta: float) -> void:
	if player != null and is_instance_valid(player):
		var axis := 0.0
		if _left_held:
			axis -= 1.0
		if _right_held:
			axis += 1.0
		player.touch_move_x = axis
	if _notify_timer > 0.0:
		_notify_timer -= delta
		if _notify_timer <= 0.0 and _notify_lbl != null:
			_notify_lbl.visible = false
	if _fps_lbl != null:
		_fps_lbl.visible = GameState.show_fps
		if _fps_lbl.visible:
			_fps_lbl.text = "FPS: %d" % Engine.get_frames_per_second()
	if _interact_btn != null:
		var has_it := GameState.has_meta("nearby_interact") and _touch_root.visible
		_interact_btn.visible = has_it
		if has_it:
			_interact_btn.set_label(str(GameState.get_meta("nearby_label", "USE")))


func _input(event: InputEvent) -> void:
	# Seamless thumb-slide support between Left & Right buttons
	if _touch_root == null or not _touch_root.visible:
		return
	if event is InputEventScreenTouch:
		var te := event as InputEventScreenTouch
		if te.pressed and _dpad_touch_id == -1 and _dpad_rect.has_point(te.position):
			_dpad_touch_id = te.index
			_update_dpad_from_x(te.position.x)
		elif not te.pressed and te.index == _dpad_touch_id:
			_dpad_touch_id = -1
			_left_held = false
			_right_held = false
			_left_btn.is_down = false
			_right_btn.is_down = false
			_left_btn.queue_redraw()
			_right_btn.queue_redraw()
	elif event is InputEventScreenDrag:
		var de := event as InputEventScreenDrag
		if de.index == _dpad_touch_id:
			_update_dpad_from_x(de.position.x)


func _update_dpad_from_x(x: float) -> void:
	var go_left := x < _dpad_center_x
	_left_held = go_left
	_right_held = not go_left
	_left_btn.is_down = go_left
	_right_btn.is_down = not go_left
	_left_btn.queue_redraw()
	_right_btn.queue_redraw()


func _build_hud() -> void:
	# Top HUD bar
	var top_margin := MarginContainer.new()
	top_margin.name = "TopBar"
	top_margin.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_margin.add_theme_constant_override("margin_left", 24)
	top_margin.add_theme_constant_override("margin_right", 24)
	top_margin.add_theme_constant_override("margin_top", 16)
	add_child(top_margin)

	var top_row := HBoxContainer.new()
	top_margin.add_child(top_row)

	var status := VBoxContainer.new()
	status.custom_minimum_size = Vector2(230, 0)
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

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(spacer)

	_zone_lbl = Label.new()
	_zone_lbl.add_theme_font_size_override("font_size", 18)
	_zone_lbl.add_theme_color_override("font_color", Color(0.88, 0.95, 1.0))
	top_row.add_child(_zone_lbl)

	var spacer2 := Control.new()
	spacer2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(spacer2)

	var tr := HBoxContainer.new()
	tr.add_theme_constant_override("separation", 8)
	top_row.add_child(tr)

	_fps_lbl = Label.new()
	_fps_lbl.visible = false
	tr.add_child(_fps_lbl)

	var b_gear := _make_top_btn("GEAR")
	b_gear.pressed.connect(_on_gear_pressed)
	tr.add_child(b_gear)

	var b_map := _make_top_btn("MAP")
	b_map.pressed.connect(_on_map_pressed)
	tr.add_child(b_map)

	var b_pause := _make_top_btn("II")
	b_pause.pressed.connect(_on_pause_pressed)
	tr.add_child(b_pause)

	# Boss bar
	_boss_box = VBoxContainer.new()
	_boss_box.visible = false
	_boss_box.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_boss_box.offset_left = 260
	_boss_box.offset_right = -260
	_boss_box.offset_top = 74
	_boss_box.offset_bottom = 122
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
	_notify_lbl.offset_left = -280
	_notify_lbl.offset_right = 280
	_notify_lbl.offset_top = 128
	_notify_lbl.offset_bottom = 166
	_notify_lbl.add_theme_font_size_override("font_size", 20)
	_notify_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_notify_lbl.add_theme_constant_override("outline_size", 6)
	add_child(_notify_lbl)

	# Full-rect touch controls overlay — positioned explicitly in layout_controls()
	_touch_root = Control.new()
	_touch_root.name = "TouchControlsRoot"
	_touch_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_touch_root)
	_touch_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_left_btn = TouchPadButton.new()
	_left_btn.name = "BtnLeft"
	_left_btn.setup("<", Color(0.45, 0.78, 1.0))
	_left_btn.pressed.connect(_on_left_down)
	_left_btn.released.connect(_on_left_up)
	_touch_root.add_child(_left_btn)

	_right_btn = TouchPadButton.new()
	_right_btn.name = "BtnRight"
	_right_btn.setup(">", Color(0.45, 0.78, 1.0))
	_right_btn.pressed.connect(_on_right_down)
	_right_btn.released.connect(_on_right_up)
	_touch_root.add_child(_right_btn)

	_attack_btn = TouchPadButton.new()
	_attack_btn.name = "BtnAttack"
	_attack_btn.setup("HIT", Color(1.0, 0.36, 0.38))
	_attack_btn.pressed.connect(_on_attack_down)
	_touch_root.add_child(_attack_btn)

	_jump_btn = TouchPadButton.new()
	_jump_btn.name = "BtnJump"
	_jump_btn.setup("JUMP", Color(0.32, 0.92, 0.62))
	_jump_btn.pressed.connect(_on_jump_down)
	_jump_btn.released.connect(_on_jump_up)
	_touch_root.add_child(_jump_btn)

	_magic_btn = TouchPadButton.new()
	_magic_btn.name = "BtnMagic"
	_magic_btn.setup("MAGIC", Color(0.42, 0.72, 1.0))
	_magic_btn.pressed.connect(_on_magic_down)
	_touch_root.add_child(_magic_btn)

	_swap_btn = TouchPadButton.new()
	_swap_btn.name = "BtnSwap"
	_swap_btn.setup("SWAP", Color(0.72, 0.56, 1.0))
	_swap_btn.pressed.connect(_on_swap_down)
	_touch_root.add_child(_swap_btn)

	_potion_btn = TouchPadButton.new()
	_potion_btn.name = "BtnPotion"
	_potion_btn.setup("POT", Color(1.0, 0.52, 0.66), str(GameState.potions))
	_potion_btn.pressed.connect(_on_potion_down)
	_touch_root.add_child(_potion_btn)

	_interact_btn = TouchPadButton.new()
	_interact_btn.name = "BtnInteract"
	_interact_btn.visible = false
	_interact_btn.setup("TALK", Color(1.0, 0.85, 0.35))
	_interact_btn.pressed.connect(_on_interact_down)
	_touch_root.add_child(_interact_btn)


func layout_controls(override_size: Vector2 = Vector2.ZERO) -> void:
	if _touch_root == null:
		return
	var vp_size := override_size
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		var vp := get_viewport()
		vp_size = vp.get_visible_rect().size if vp != null else Vector2(1280.0, 720.0)
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		vp_size = Vector2(1280.0, 720.0)

	_touch_root.position = Vector2.ZERO
	_touch_root.size = vp_size

	var s := clampf(GameState.touch_scale, 0.75, 1.35)
	var pad_x := 28.0
	var pad_y := maxf(24.0, 28.0 - GameState.touch_y_offset)

	# Bottom-left movement cluster (guaranteed inside viewport)
	var move_sz := Vector2(106.0, 106.0) * s
	var move_gap := 18.0 * s
	var base_y := vp_size.y - pad_y - move_sz.y
	_left_btn.position = Vector2(pad_x, base_y)
	_left_btn.size = move_sz
	_right_btn.position = Vector2(pad_x + move_sz.x + move_gap, base_y)
	_right_btn.size = move_sz

	# Compute combined thumb-slide D-pad zone
	_dpad_rect = Rect2(
		Vector2(maxf(0.0, pad_x - 16.0), base_y - 18.0),
		Vector2(move_sz.x * 2.0 + move_gap + 32.0, move_sz.y + 36.0)
	)
	_dpad_center_x = _left_btn.position.x + move_sz.x + move_gap * 0.5

	# Bottom-right combat/action arc cluster
	var rx := vp_size.x - pad_x
	var by := vp_size.y - pad_y

	var jump_sz := Vector2(104.0, 104.0) * s
	_jump_btn.size = jump_sz
	_jump_btn.position = Vector2(rx - jump_sz.x, by - jump_sz.y - 38.0 * s)

	var atk_sz := Vector2(110.0, 110.0) * s
	_attack_btn.size = atk_sz
	_attack_btn.position = Vector2(rx - jump_sz.x - atk_sz.x - 16.0 * s, by - atk_sz.y)

	var mag_sz := Vector2(90.0, 90.0) * s
	_magic_btn.size = mag_sz
	_magic_btn.position = Vector2(rx - jump_sz.x - atk_sz.x - mag_sz.x - 28.0 * s, by - mag_sz.y - 10.0 * s)

	var swap_sz := Vector2(72.0, 72.0) * s
	_swap_btn.size = swap_sz
	_swap_btn.position = Vector2(_magic_btn.position.x + 12.0 * s, _magic_btn.position.y - swap_sz.y - 12.0 * s)

	var pot_sz := Vector2(72.0, 72.0) * s
	_potion_btn.size = pot_sz
	_potion_btn.position = Vector2(rx - pot_sz.x - 6.0 * s, _jump_btn.position.y - pot_sz.y - 12.0 * s)

	var int_sz := Vector2(88.0, 88.0) * s
	_interact_btn.size = int_sz
	_interact_btn.position = Vector2(_attack_btn.position.x + 12.0 * s, _attack_btn.position.y - int_sz.y - 22.0 * s)


func _on_gear_pressed() -> void:
	menu_requested.emit("gear")


func _on_map_pressed() -> void:
	menu_requested.emit("map")


func _on_pause_pressed() -> void:
	pause_requested.emit()


func _on_left_down() -> void:
	_left_held = true


func _on_left_up() -> void:
	_left_held = false


func _on_right_down() -> void:
	_right_held = true


func _on_right_up() -> void:
	_right_held = false


func _on_attack_down() -> void:
	if player != null and is_instance_valid(player):
		player.press_attack()


func _on_jump_down() -> void:
	if player != null and is_instance_valid(player):
		player.press_jump()


func _on_jump_up() -> void:
	if player != null and is_instance_valid(player):
		player.release_jump()


func _on_magic_down() -> void:
	if player != null and is_instance_valid(player):
		player.press_magic()


func _on_swap_down() -> void:
	GameState.cycle_spell()


func _on_potion_down() -> void:
	GameState.use_potion()


func _on_interact_down() -> void:
	if player != null and is_instance_valid(player):
		player.press_interact()


func _make_bar(fill_col: Color, h: int) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(215, h)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.08, 0.1, 0.15, 0.85)
	bg.corner_radius_top_left = 4
	bg.corner_radius_top_right = 4
	bg.corner_radius_bottom_left = 4
	bg.corner_radius_bottom_right = 4
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill_col
	fg.corner_radius_top_left = 4
	fg.corner_radius_top_right = 4
	fg.corner_radius_bottom_left = 4
	fg.corner_radius_bottom_right = 4
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", fg)
	return b


func _make_top_btn(txt: String) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(68, 42)
	b.focus_mode = Control.FOCUS_NONE
	return b


func _apply_touch_prefs() -> void:
	if _touch_root != null:
		_touch_root.modulate.a = clampf(GameState.touch_opacity, 0.45, 1.0)
	layout_controls()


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
		_potion_btn.set_label("POT", str(GameState.potions))


func _on_spell(id: String) -> void:
	if _magic_btn == null:
		return
	if id == "":
		_magic_btn.set_label("MAGIC", "LOCKED")
	else:
		var short_name := str(GameData.get_spell(id).get("name", id)).split(" ")[0].to_upper()
		var cost := int(round(GameState.get_spell_mana_cost(id)))
		_magic_btn.set_label(short_name, "%dMP" % cost)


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
