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

# Interactive drag & resize Controls Editor state
var _edit_mode: bool = false
var _edit_bar: PanelContainer
var _edit_sel_lbl: Label
var _edit_size_slider: HSlider
var _edit_size_lbl: Label
var _edit_selected_key: String = ""
var _drag_key: String = ""
var _drag_touch_id: int = -1
var _drag_mouse: bool = false
var _drag_offset: Vector2 = Vector2.ZERO
var _suppress_slider_cb: bool = false
var _last_vp_size: Vector2 = Vector2(1280.0, 720.0)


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


func _editable_buttons_map() -> Dictionary:
	return {
		"left": _left_btn,
		"right": _right_btn,
		"attack": _attack_btn,
		"jump": _jump_btn,
		"magic": _magic_btn,
		"swap": _swap_btn,
		"potion": _potion_btn,
		"interact": _interact_btn
	}


func _base_button_size(key: String) -> Vector2:
	match key:
		"left": return Vector2(106.0, 106.0)
		"right": return Vector2(106.0, 106.0)
		"jump": return Vector2(104.0, 104.0)
		"attack": return Vector2(110.0, 110.0)
		"magic": return Vector2(90.0, 90.0)
		"swap": return Vector2(72.0, 72.0)
		"potion": return Vector2(72.0, 72.0)
		"interact": return Vector2(88.0, 88.0)
		_: return Vector2(92.0, 92.0)


func is_edit_mode() -> bool:
	return _edit_mode


func enter_edit_mode() -> void:
	_edit_mode = true
	GameState.is_paused = true
	_left_held = false
	_right_held = false
	_dpad_touch_id = -1
	_drag_key = ""
	_drag_touch_id = -1
	_drag_mouse = false
	if _touch_root != null:
		_touch_root.visible = true
		_touch_root.modulate.a = 1.0
	var bmap := _editable_buttons_map()
	for k in bmap.keys():
		var b: TouchPadButton = bmap[k]
		if b != null:
			b.force_release()
			b.edit_mode = true
			b.edit_selected = (k == "attack")
			b.queue_redraw()
	if _interact_btn != null:
		_interact_btn.visible = true
	_edit_selected_key = "attack"
	_sync_edit_bar()
	if _edit_bar != null:
		_edit_bar.visible = true
	layout_controls()


func exit_edit_mode(save_changes: bool = true) -> void:
	_edit_mode = false
	_drag_key = ""
	_drag_touch_id = -1
	_drag_mouse = false
	var bmap := _editable_buttons_map()
	for k in bmap.keys():
		var b: TouchPadButton = bmap[k]
		if b != null:
			b.edit_mode = false
			b.edit_selected = false
			b.queue_redraw()
	if _interact_btn != null:
		_interact_btn.visible = GameState.has_meta("nearby_interact")
	if _edit_bar != null:
		_edit_bar.visible = false
	_apply_touch_prefs()
	if save_changes:
		SaveManager.save_game()
		GameState.notify("Controls Layout Saved!", Color(0.45, 0.96, 0.72))
	GameState.is_paused = false


func _select_edit_button(key: String) -> void:
	_edit_selected_key = key
	var bmap := _editable_buttons_map()
	for k in bmap.keys():
		var b: TouchPadButton = bmap[k]
		if b != null:
			b.edit_selected = (k == key)
			b.queue_redraw()
	_sync_edit_bar()


func _sync_edit_bar() -> void:
	if _edit_sel_lbl == null or _edit_size_slider == null:
		return
	var nice_name := _edit_selected_key.to_upper()
	var sc := _get_effective_button_scale(_edit_selected_key)
	_edit_sel_lbl.text = "Selected: %s" % nice_name
	_suppress_slider_cb = true
	_edit_size_slider.value = sc
	_edit_size_lbl.text = "%d%%" % int(round(sc * 100.0))
	_suppress_slider_cb = false


func _get_effective_button_scale(key: String) -> float:
	if GameState.custom_touch_layout.has(key):
		return clampf(float(GameState.custom_touch_layout[key].get("scale", GameState.touch_scale)), 0.55, 1.85)
	return clampf(GameState.touch_scale, 0.55, 1.85)


func _on_edit_size_changed(val: float) -> void:
	if _suppress_slider_cb or _edit_selected_key == "":
		return
	var bmap := _editable_buttons_map()
	var b: TouchPadButton = bmap.get(_edit_selected_key)
	if b == null:
		return
	var center := b.position + b.size * 0.5
	var vp := _last_vp_size
	var sc := clampf(val, 0.55, 1.85)
	GameState.set_touch_button_layout(_edit_selected_key, center.x / maxf(1.0, vp.x), center.y / maxf(1.0, vp.y), sc)
	if _edit_size_lbl != null:
		_edit_size_lbl.text = "%d%%" % int(round(sc * 100.0))
	layout_controls()


func _nudge_edit_size(delta_s: float) -> void:
	if _edit_size_slider != null:
		_edit_size_slider.value = clampf(_edit_size_slider.value + delta_s, 0.55, 1.85)


func _hit_test_edit_button(pos: Vector2) -> String:
	var bmap := _editable_buttons_map()
	# Reverse-ish check so smaller utility buttons on top win over large neighbors
	for k in ["swap", "potion", "interact", "magic", "attack", "jump", "left", "right"]:
		var b: TouchPadButton = bmap.get(k)
		if b != null and b.visible and Rect2(b.position, b.size).has_point(pos):
			return k
	return ""


func _apply_drag_position(key: String, pointer_pos: Vector2) -> void:
	var bmap := _editable_buttons_map()
	var b: TouchPadButton = bmap.get(key)
	if b == null:
		return
	var vp := _last_vp_size
	var new_pos := pointer_pos - _drag_offset
	new_pos.x = clampf(new_pos.x, 4.0, maxf(4.0, vp.x - b.size.x - 4.0))
	new_pos.y = clampf(new_pos.y, 4.0, maxf(4.0, vp.y - b.size.y - 4.0))
	b.position = new_pos
	var center := new_pos + b.size * 0.5
	var sc := _get_effective_button_scale(key)
	GameState.set_touch_button_layout(key, center.x / maxf(1.0, vp.x), center.y / maxf(1.0, vp.y), sc)
	_recompute_dpad_zone()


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
	if _interact_btn != null and not _edit_mode:
		var has_it := GameState.has_meta("nearby_interact") and _touch_root.visible
		_interact_btn.visible = has_it
		if has_it:
			_interact_btn.set_label(str(GameState.get_meta("nearby_label", "USE")))


func _input(event: InputEvent) -> void:
	if _touch_root == null or not _touch_root.visible:
		return
	# Interactive Drag & Position Editor (supports both Touch & Mouse!)
	if _edit_mode:
		if _edit_bar != null and _edit_bar.visible:
			var bar_rect := Rect2(_edit_bar.global_position, _edit_bar.size)
			if (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed and bar_rect.has_point((event as InputEventScreenTouch).position)) or (event is InputEventMouseButton and (event as InputEventMouseButton).pressed and bar_rect.has_point((event as InputEventMouseButton).position)):
				return
		if event is InputEventScreenTouch:
			var te := event as InputEventScreenTouch
			if te.pressed and _drag_touch_id == -1:
				var hit := _hit_test_edit_button(te.position)
				if hit != "":
					_drag_touch_id = te.index
					_drag_key = hit
					var b: TouchPadButton = _editable_buttons_map()[hit]
					_drag_offset = te.position - b.position
					_select_edit_button(hit)
					get_viewport().set_input_as_handled()
			elif not te.pressed and te.index == _drag_touch_id:
				_drag_touch_id = -1
				_drag_key = ""
		elif event is InputEventScreenDrag:
			var de := event as InputEventScreenDrag
			if de.index == _drag_touch_id and _drag_key != "":
				_apply_drag_position(_drag_key, de.position)
				get_viewport().set_input_as_handled()
		elif event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT and _drag_touch_id == -1:
				if mb.pressed:
					var hit := _hit_test_edit_button(mb.position)
					if hit != "":
						_drag_mouse = true
						_drag_key = hit
						var b: TouchPadButton = _editable_buttons_map()[hit]
						_drag_offset = mb.position - b.position
						_select_edit_button(hit)
						get_viewport().set_input_as_handled()
				else:
					_drag_mouse = false
					_drag_key = ""
		elif event is InputEventMouseMotion:
			if _drag_mouse and _drag_key != "":
				_apply_drag_position(_drag_key, (event as InputEventMouseMotion).position)
				get_viewport().set_input_as_handled()
		return

	# Seamless thumb-slide support between Left & Right buttons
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
	_touch_root.set_anchors_preset(Control.PRESET_TOP_LEFT)
	add_child(_touch_root)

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

	_build_edit_bar()


func _build_edit_bar() -> void:
	_edit_bar = PanelContainer.new()
	_edit_bar.name = "ControlsEditBar"
	_edit_bar.visible = false
	_edit_bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_edit_bar.offset_left = -230; _edit_bar.offset_right = 230
	_edit_bar.offset_top = 18; _edit_bar.offset_bottom = 148
	_edit_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.09, 0.16, 0.94)
	sb.corner_radius_top_left = 12; sb.corner_radius_top_right = 12
	sb.corner_radius_bottom_left = 12; sb.corner_radius_bottom_right = 12
	sb.border_width_left = 2; sb.border_width_top = 2; sb.border_width_right = 2; sb.border_width_bottom = 2
	sb.border_color = Color(1.0, 0.82, 0.28)
	_edit_bar.add_theme_stylebox_override("panel", sb)
	add_child(_edit_bar)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 16); m.add_theme_constant_override("margin_right", 16)
	m.add_theme_constant_override("margin_top", 10); m.add_theme_constant_override("margin_bottom", 10)
	_edit_bar.add_child(m)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	m.add_child(vb)

	var hdr := HBoxContainer.new()
	var title := Label.new()
	title.text = "EDIT CONTROLS — Drag any button"
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)
	_edit_sel_lbl = Label.new()
	_edit_sel_lbl.text = "Selected: HIT"
	_edit_sel_lbl.add_theme_font_size_override("font_size", 14)
	_edit_sel_lbl.add_theme_color_override("font_color", Color(0.75, 0.94, 1.0))
	hdr.add_child(_edit_sel_lbl)
	vb.add_child(hdr)

	var sz_row := HBoxContainer.new()
	sz_row.add_theme_constant_override("separation", 8)
	var b_minus := Button.new(); b_minus.text = " - "; b_minus.custom_minimum_size = Vector2(38, 30)
	b_minus.pressed.connect(func() -> void: _nudge_edit_size(-0.10))
	sz_row.add_child(b_minus)
	_edit_size_slider = HSlider.new()
	_edit_size_slider.min_value = 0.55; _edit_size_slider.max_value = 1.85; _edit_size_slider.step = 0.05; _edit_size_slider.value = 1.0
	_edit_size_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_edit_size_slider.value_changed.connect(_on_edit_size_changed)
	sz_row.add_child(_edit_size_slider)
	var b_plus := Button.new(); b_plus.text = " + "; b_plus.custom_minimum_size = Vector2(38, 30)
	b_plus.pressed.connect(func() -> void: _nudge_edit_size(0.10))
	sz_row.add_child(b_plus)
	_edit_size_lbl = Label.new(); _edit_size_lbl.text = "100%"; _edit_size_lbl.custom_minimum_size = Vector2(48, 0)
	sz_row.add_child(_edit_size_lbl)
	vb.add_child(sz_row)

	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 10)
	var b_reset := Button.new(); b_reset.text = "RESET DEFAULT"
	b_reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_reset.pressed.connect(func() -> void:
		GameState.reset_touch_layout()
		_sync_edit_bar()
		layout_controls()
	)
	act_row.add_child(b_reset)
	var b_done := Button.new(); b_done.text = "SAVE & DONE"
	b_done.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_done.pressed.connect(func() -> void: exit_edit_mode(true))
	act_row.add_child(b_done)
	vb.add_child(act_row)


func layout_controls(override_size: Vector2 = Vector2.ZERO) -> void:
	if _touch_root == null:
		return
	var vp_size := override_size
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		var vp := get_viewport()
		vp_size = vp.get_visible_rect().size if vp != null else Vector2(1280.0, 720.0)
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		vp_size = Vector2(1280.0, 720.0)

	_last_vp_size = vp_size
	_touch_root.position = Vector2.ZERO
	_touch_root.size = vp_size

	var s := clampf(GameState.touch_scale, 0.65, 1.55)
	var pad_x := 28.0
	var pad_y := maxf(24.0, 28.0 - GameState.touch_y_offset)

	# Bottom-left default movement cluster (guaranteed inside viewport)
	var move_sz := _base_button_size("left") * s
	var move_gap := 18.0 * s
	var base_y := vp_size.y - pad_y - move_sz.y
	_left_btn.position = Vector2(pad_x, base_y)
	_left_btn.size = move_sz
	_right_btn.position = Vector2(pad_x + move_sz.x + move_gap, base_y)
	_right_btn.size = move_sz

	# Bottom-right default combat/action arc cluster
	var rx := vp_size.x - pad_x
	var by := vp_size.y - pad_y

	var jump_sz := _base_button_size("jump") * s
	_jump_btn.size = jump_sz
	_jump_btn.position = Vector2(rx - jump_sz.x, by - jump_sz.y - 38.0 * s)

	var atk_sz := _base_button_size("attack") * s
	_attack_btn.size = atk_sz
	_attack_btn.position = Vector2(rx - jump_sz.x - atk_sz.x - 16.0 * s, by - atk_sz.y)

	var mag_sz := _base_button_size("magic") * s
	_magic_btn.size = mag_sz
	_magic_btn.position = Vector2(rx - jump_sz.x - atk_sz.x - mag_sz.x - 28.0 * s, by - mag_sz.y - 10.0 * s)

	var swap_sz := _base_button_size("swap") * s
	_swap_btn.size = swap_sz
	_swap_btn.position = Vector2(_magic_btn.position.x + 12.0 * s, _magic_btn.position.y - swap_sz.y - 12.0 * s)

	var pot_sz := _base_button_size("potion") * s
	_potion_btn.size = pot_sz
	_potion_btn.position = Vector2(rx - pot_sz.x - 6.0 * s, _jump_btn.position.y - pot_sz.y - 12.0 * s)

	var int_sz := _base_button_size("interact") * s
	_interact_btn.size = int_sz
	_interact_btn.position = Vector2(_attack_btn.position.x + 12.0 * s, _attack_btn.position.y - int_sz.y - 22.0 * s)

	# Apply per-button player custom position & size overrides (normalized centers adapt across all aspect ratios!)
	var bmap := _editable_buttons_map()
	for k in GameState.custom_touch_layout.keys():
		if not bmap.has(k):
			continue
		var btn: TouchPadButton = bmap[k]
		if btn == null:
			continue
		var entry: Dictionary = GameState.custom_touch_layout[k]
		var bsc := clampf(float(entry.get("scale", s)), 0.55, 1.85)
		btn.size = _base_button_size(k) * bsc
		var center := Vector2(float(entry.get("nx", 0.5)) * vp_size.x, float(entry.get("ny", 0.8)) * vp_size.y)
		btn.position = Vector2(
			clampf(center.x - btn.size.x * 0.5, 4.0, maxf(4.0, vp_size.x - btn.size.x - 4.0)),
			clampf(center.y - btn.size.y * 0.5, 4.0, maxf(4.0, vp_size.y - btn.size.y - 4.0))
		)

	_recompute_dpad_zone()


func _recompute_dpad_zone() -> void:
	if _left_btn == null or _right_btn == null:
		return
	var r_left := Rect2(_left_btn.position, _left_btn.size)
	var r_right := Rect2(_right_btn.position, _right_btn.size)
	_dpad_rect = r_left.merge(r_right).grow(14.0)
	_dpad_center_x = (_left_btn.position.x + _left_btn.size.x * 0.5 + _right_btn.position.x + _right_btn.size.x * 0.5) * 0.5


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
