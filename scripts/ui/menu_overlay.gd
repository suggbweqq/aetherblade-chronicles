extends CanvasLayer
## In-game tabbed Pause / Gear / Magic / Stats / Map / Quests / Settings overlay.

signal resume_requested
signal respawn_requested
signal edit_controls_requested

var _panel: PanelContainer
var _content: VBoxContainer
var _death_overlay: ColorRect
var _victory_overlay: ColorRect
var _active_tab: String = "stats"


func _ready() -> void:
	layer = 20
	visible = false
	_build_ui()


func open_tab(tab: String = "stats") -> void:
	_active_tab = tab
	visible = true
	_panel.visible = true
	_death_overlay.visible = false
	_victory_overlay.visible = false
	GameState.is_paused = true
	_render_tab()


func show_death() -> void:
	visible = true
	_panel.visible = false
	_victory_overlay.visible = false
	_death_overlay.visible = true
	GameState.is_paused = true


func show_victory() -> void:
	visible = true
	_panel.visible = false
	_death_overlay.visible = false
	_victory_overlay.visible = true
	GameState.is_paused = true


func close_all() -> void:
	visible = false
	GameState.is_paused = false
	resume_requested.emit()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.04, 0.08, 0.65)
	add_child(dim)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.offset_left = -430; _panel.offset_right = 430
	_panel.offset_top = -255; _panel.offset_bottom = 255
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.1, 0.17, 0.96)
	sb.corner_radius_top_left = 14; sb.corner_radius_top_right = 14
	sb.corner_radius_bottom_left = 14; sb.corner_radius_bottom_right = 14
	sb.border_width_left = 2; sb.border_width_top = 2; sb.border_width_right = 2; sb.border_width_bottom = 2
	sb.border_color = Color(0.32, 0.56, 0.78)
	_panel.add_theme_stylebox_override("panel", sb)
	add_child(_panel)

	var outer := VBoxContainer.new()
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 22); m.add_theme_constant_override("margin_right", 22)
	m.add_theme_constant_override("margin_top", 18); m.add_theme_constant_override("margin_bottom", 18)
	m.add_child(outer)
	_panel.add_child(m)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	outer.add_child(tabs)
	for tid in ["stats", "gear", "magic", "map", "quests", "settings"]:
		var b := Button.new()
		b.text = tid.to_upper()
		b.pressed.connect(func() -> void: _active_tab = tid; _render_tab())
		tabs.add_child(b)
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; tabs.add_child(sp)
	var resume := Button.new(); resume.text = "RESUME"
	resume.pressed.connect(close_all)
	tabs.add_child(resume)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(scroll)
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 8)
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_content)

	# Death overlay
	_death_overlay = ColorRect.new(); _death_overlay.visible = false
	_death_overlay.set_anchors_preset(Control.PRESET_FULL_RECT); _death_overlay.color = Color(0.18, 0.02, 0.04, 0.85)
	add_child(_death_overlay)
	var dv := VBoxContainer.new()
	dv.set_anchors_preset(Control.PRESET_CENTER)
	dv.offset_left = -200; dv.offset_right = 200; dv.offset_top = -80; dv.offset_bottom = 80
	dv.alignment = BoxContainer.ALIGNMENT_CENTER
	var dl := Label.new(); dl.text = "FALLEN IN BATTLE"; dl.add_theme_font_size_override("font_size", 38); dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var rb := Button.new(); rb.text = "RESPAWN AT WAYSTONE"; rb.custom_minimum_size = Vector2(280, 48)
	rb.pressed.connect(func() -> void: visible = false; GameState.is_paused = false; respawn_requested.emit())
	dv.add_child(dl); dv.add_child(rb); _death_overlay.add_child(dv)

	# Victory overlay
	_victory_overlay = ColorRect.new(); _victory_overlay.visible = false
	_victory_overlay.set_anchors_preset(Control.PRESET_FULL_RECT); _victory_overlay.color = Color(0.05, 0.12, 0.18, 0.88)
	add_child(_victory_overlay)
	var vv := VBoxContainer.new()
	vv.set_anchors_preset(Control.PRESET_CENTER)
	vv.offset_left = -260; vv.offset_right = 260; vv.offset_top = -95; vv.offset_bottom = 95
	vv.alignment = BoxContainer.ALIGNMENT_CENTER
	var vl := Label.new(); vl.text = "VAELORIA RESTORED!"; vl.add_theme_font_size_override("font_size", 40); vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var vsub := Label.new(); vsub.text = "The Eclipse Sovereign has fallen. Free roam unlocked!"; vsub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var vc := Button.new(); vc.text = "CONTINUE EXPLORING"; vc.custom_minimum_size = Vector2(280, 48)
	vc.pressed.connect(close_all)
	vv.add_child(vl); vv.add_child(vsub); vv.add_child(vc); _victory_overlay.add_child(vv)


func _render_tab() -> void:
	for c in _content.get_children():
		c.queue_free()
	match _active_tab:
		"stats": _render_stats()
		"gear": _render_gear()
		"magic": _render_magic()
		"map": _render_map()
		"quests": _render_quests()
		"settings": _render_settings()


func _add_line(txt: String, col: Color = Color(0.9, 0.94, 1.0), sz: int = 16) -> void:
	var l := Label.new(); l.text = txt; l.add_theme_font_size_override("font_size", sz); l.add_theme_color_override("font_color", col)
	_content.add_child(l)


func _render_stats() -> void:
	var dmg := GameState.get_weapon_damage_range()
	_add_line("Kael — Level %d   |   Completion: %d%%" % [GameState.level, GameState.get_completion_percent()], Color(1.0, 0.88, 0.42), 20)
	_add_line("HP: %d / %d   Mana: %d / %d   Gold: %d" % [int(GameState.health), int(GameState.get_max_health()), int(GameState.mana), int(GameState.get_max_mana()), GameState.coins])
	_add_line("Sword Damage: %d–%d   Armor Reduction: %d%%" % [int(dmg.x), int(dmg.y), int(round((1.0 - GameState.get_armor_damage_multiplier()) * 100.0))])
	_add_line("Attribute Points Available: %d" % GameState.attribute_points, Color(0.55, 1.0, 0.72), 18)
	for pair in [["vitality", "Vitality (+20 Max HP)", GameState.attr_vitality], ["might", "Might (+2.5 Sword Dmg)", GameState.attr_might], ["arcana", "Arcana (+14 Mana / +3 Spell Dmg)", GameState.attr_arcana]]:
		var row := HBoxContainer.new()
		var lbl := Label.new(); lbl.text = "%s: %d" % [pair[1], pair[2]]; lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var btn := Button.new(); btn.text = "+1"; btn.disabled = GameState.attribute_points <= 0
		var key: String = pair[0]
		btn.pressed.connect(func() -> void: GameState.spend_attribute_point(key); _render_tab())
		row.add_child(lbl); row.add_child(btn); _content.add_child(row)
	var save_b := Button.new(); save_b.text = "SAVE GAME NOW"
	save_b.pressed.connect(func() -> void: SaveManager.save_game(); GameState.notify("Game Saved!", Color(0.5, 0.96, 0.7)))
	_content.add_child(save_b)
	var menu_b := Button.new(); menu_b.text = "RETURN TO MAIN MENU"
	menu_b.pressed.connect(func() -> void: SaveManager.save_game(); GameState.is_paused = false; get_tree().change_scene_to_file("res://scenes/main/main_menu.tscn"))
	_content.add_child(menu_b)


func _render_gear() -> void:
	_add_line("Weapons (Gold: %d)" % GameState.coins, Color(0.65, 0.9, 1.0), 18)
	for wid in GameData.weapon_order:
		var w := GameData.get_weapon(wid)
		var owned := GameState.owned_weapons.has(wid)
		var cost := int(w.get("cost", 0))
		var row := HBoxContainer.new()
		var l := Label.new(); l.text = "%s (%d–%d dmg) — %s" % [w.get("name"), int(w.get("min_damage",0)), int(w.get("max_damage",0)), w.get("desc")]; l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var b := Button.new()
		if GameState.equipped_weapon == wid: b.text = "EQUIPPED"; b.disabled = true
		elif owned: b.text = "EQUIP"; b.pressed.connect(func() -> void: GameState.equip_weapon(wid); _render_tab())
		elif cost > 0:
			b.text = "BUY (%dg)" % cost; b.disabled = GameState.coins < cost
			b.pressed.connect(func() -> void: GameState.add_coins(-cost); GameState.grant_weapon(wid); SaveManager.save_game(); _render_tab())
		else:
			b.text = "FORGE (3 Relics)"; b.disabled = true
		row.add_child(l); row.add_child(b); _content.add_child(row)

	_add_line("Armors", Color(0.65, 0.9, 1.0), 18)
	for aid in GameData.armor_order:
		var a := GameData.get_armor(aid)
		var owned := GameState.owned_armors.has(aid)
		var cost := int(a.get("cost", 0))
		var row := HBoxContainer.new()
		var l := Label.new(); l.text = "%s — %s" % [a.get("name"), a.get("desc")]; l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var b := Button.new()
		if GameState.equipped_armor == aid: b.text = "EQUIPPED"; b.disabled = true
		elif owned: b.text = "EQUIP"; b.pressed.connect(func() -> void: GameState.equip_armor(aid); _render_tab())
		else:
			b.text = "BUY (%dg)" % cost; b.disabled = GameState.coins < cost
			b.pressed.connect(func() -> void: GameState.add_coins(-cost); GameState.grant_armor(aid); SaveManager.save_game(); _render_tab())
		row.add_child(l); row.add_child(b); _content.add_child(row)

	_add_line("Elemental Crests (Weapon Slot)", Color(1.0, 0.82, 0.45), 18)
	for cid in GameData.crest_order:
		var c := GameData.get_crest(cid)
		var owned := GameState.owned_crests.has(cid)
		var row := HBoxContainer.new()
		var l := Label.new(); l.text = "%s — %s" % [c.get("name"), c.get("desc")]; l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var b := Button.new()
		if not owned: b.text = "LOCKED"; b.disabled = true
		elif GameState.weapon_crest == cid: b.text = "EQUIPPED"; b.disabled = true
		else: b.text = "EQUIP"; b.pressed.connect(func() -> void: GameState.equip_crest("weapon", cid); _render_tab())
		row.add_child(l); row.add_child(b); _content.add_child(row)


func _render_magic() -> void:
	_add_line("Unlocked Spells & Upgrades", Color(0.6, 0.88, 1.0), 18)
	for sid in GameData.spell_order:
		var s := GameData.get_spell(sid)
		var unlocked := GameState.unlocked_spells.has(sid)
		var rank := int(GameState.spell_ranks.get(sid, 0))
		var row := HBoxContainer.new()
		var l := Label.new(); l.text = "%s %s — %s" % [s.get("name"), ("(Rank %d)" % rank) if unlocked else "(Locked)", s.get("desc")]; l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var b := Button.new()
		if not unlocked: b.text = "FIND SHRINE"; b.disabled = true
		elif rank >= int(s.get("max_rank", 3)): b.text = "MAX"; b.disabled = true
		else:
			var cost := 80 * rank
			b.text = "UPGRADE (%dg)" % cost; b.disabled = GameState.coins < cost
			b.pressed.connect(func() -> void: GameState.upgrade_spell(sid); SaveManager.save_game(); _render_tab())
		row.add_child(l); row.add_child(b); _content.add_child(row)


func _render_map() -> void:
	_add_line("Realm of Vaeloria — 8 Connected Zones", Color(0.75, 0.94, 1.0), 18)
	for zid in GameData.zone_order:
		var z := GameData.get_zone(zid)
		var visited := GameState.visited_zones.has(zid)
		var tag := " [HERE]" if GameState.current_zone == zid else (" [VISITED]" if visited else " [UNEXPLORED]")
		_add_line("• %s — %s%s" % [z.get("name"), z.get("subtitle"), tag], Color(0.55, 1.0, 0.72) if GameState.current_zone == zid else Color(0.84, 0.9, 0.96))


func _render_quests() -> void:
	_add_line("Chronicle Quests", Color(1.0, 0.88, 0.45), 18)
	for qid in GameData.quest_order:
		var q := GameData.get_quest(qid)
		var done := GameState.completed_quests.has(qid)
		var status := "✓ " if done else ("▸ " if GameState.active_quests.has(qid) else "· ")
		_add_line("%s%s — %s" % [status, q.get("title"), q.get("desc")], Color(0.55, 1.0, 0.7) if done else Color(0.9, 0.93, 1.0))


func _render_settings() -> void:
	_add_line("Audio, Graphics & Touch Controls", Color(0.7, 0.9, 1.0), 18)
	_content.add_child(_slider_row("Music", GameState.music_volume, func(v: float) -> void: GameState.music_volume = v; GameState.settings_changed.emit()))
	_content.add_child(_slider_row("SFX", GameState.sfx_volume, func(v: float) -> void: GameState.sfx_volume = v; GameState.settings_changed.emit()))
	_content.add_child(_slider_row("Touch Scale (All)", GameState.touch_scale, func(v: float) -> void: GameState.touch_scale = v; GameState.settings_changed.emit(), 0.65, 1.55))
	_content.add_child(_slider_row("Touch Opacity", GameState.touch_opacity, func(v: float) -> void: GameState.touch_opacity = v; GameState.settings_changed.emit(), 0.35, 1.0))
	var ctl_row := HBoxContainer.new()
	ctl_row.add_theme_constant_override("separation", 10)
	var b_edit_ctl := Button.new()
	b_edit_ctl.text = "CUSTOMIZE CONTROLS (DRAG & RESIZE)"
	b_edit_ctl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_edit_ctl.pressed.connect(func() -> void:
		visible = false
		edit_controls_requested.emit()
	)
	ctl_row.add_child(b_edit_ctl)
	var b_reset_ctl := Button.new()
	b_reset_ctl.text = "RESET CONTROLS"
	b_reset_ctl.pressed.connect(func() -> void:
		GameState.reset_touch_layout()
		SaveManager.save_game()
		GameState.notify("Controls Reset to Default", Color(0.75, 0.92, 1.0))
		_render_tab()
	)
	ctl_row.add_child(b_reset_ctl)
	_content.add_child(ctl_row)
	var gb := Button.new(); gb.text = "Graphics: %s" % GraphicsManager.preset_name(GameState.graphics_preset)
	gb.pressed.connect(func() -> void: GraphicsManager.apply_preset((GameState.graphics_preset + 1) % 3); _render_tab())
	_content.add_child(gb)
	var fb := Button.new(); fb.text = "Show FPS: %s" % ("ON" if GameState.show_fps else "OFF")
	fb.pressed.connect(func() -> void: GameState.show_fps = not GameState.show_fps; GameState.settings_changed.emit(); _render_tab())
	_content.add_child(fb)


func _slider_row(label: String, val: float, cb: Callable, mn: float = 0.0, mx: float = 1.0) -> HBoxContainer:
	var row := HBoxContainer.new()
	var l := Label.new(); l.text = "%s: %.2f" % [label, val]; l.custom_minimum_size = Vector2(180, 0)
	var sl := HSlider.new(); sl.min_value = mn; sl.max_value = mx; sl.step = 0.05; sl.value = val; sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.value_changed.connect(func(v: float) -> void: l.text = "%s: %.2f" % [label, v]; cb.call(v))
	row.add_child(l); row.add_child(sl)
	return row
