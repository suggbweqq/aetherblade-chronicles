extends Node
## Single source of truth for player progression, inventory, world flags, and live signals.

signal stats_changed
signal health_changed(current: float, max_val: float)
signal mana_changed(current: float, max_val: float)
signal coins_changed(coins: int)
signal xp_changed(xp: int, required: int, level: int)
signal leveled_up(new_level: int, attr_points: int)
signal equipment_changed
signal spell_changed(active_spell_id: String)
signal quest_updated(quest_id: String, completed: bool)
signal notification_requested(message: String, accent: Color)
signal phase_mode_changed(active: bool)
signal boss_bar_changed(visible: bool, boss_name: String, hp: float, max_hp: float, phase: int)
signal zone_transition_requested(zone_id: String, spawn_id: String)
signal settings_changed
signal campaign_completed
signal boss_defeated_event(boss_id: String)

var current_zone: String = "hero_cottage"
var current_spawn: String = "spawn_bed"
var checkpoint_zone: String = "sunvale_hamlet"
var checkpoint_spawn: String = "spawn_center"
var checkpoint_pos: Vector3 = Vector3.ZERO
var has_checkpoint_pos: bool = false

var level: int = 1
var xp: int = 0
var attribute_points: int = 0
var attr_vitality: int = 0
var attr_might: int = 0
var attr_arcana: int = 0

var coins: int = 25
var health: float = 100.0
var mana: float = 60.0
var max_health_bonus: float = 0.0
var max_mana_bonus: float = 0.0

var owned_weapons: Array[String] = ["iron_sabre"]
var equipped_weapon: String = "iron_sabre"
var owned_armors: Array[String] = ["scout_tunic"]
var equipped_armor: String = "scout_tunic"
var owned_crests: Array[String] = []
var weapon_crest: String = ""
var armor_crest: String = ""
var spell_crest: String = ""

var unlocked_spells: Array[String] = []
var spell_ranks: Dictionary = {}
var active_spell: String = ""

var potions: int = 2
var mana_vials: int = 1
var relics_collected: Array[String] = []

var visited_zones: Array[String] = ["sunvale_forest"]
var completed_zones: Array[String] = []
var defeated_bosses: Array[String] = []
var opened_chests: Array[String] = []
var unlocked_doors: Array[String] = []
var broken_walls: Array[String] = []
var world_flags: Dictionary = {}
var completed_quests: Array[String] = []
var active_quests: Array[String] = ["q_awakening"]

var play_time_seconds: float = 0.0
var is_in_game: bool = false
var is_paused: bool = false
var phase_active: bool = false
var phase_timer: float = 0.0
var game_beaten: bool = false

# User settings
var music_volume: float = 0.65
var sfx_volume: float = 0.85
var ambient_volume: float = 0.55
var graphics_preset: int = 1 # 0=Low, 1=Medium, 2=High
var touch_scale: float = 1.0
var touch_opacity: float = 0.82
var touch_y_offset: float = 0.0
var custom_touch_layout: Dictionary = {} # key -> {"nx": float, "ny": float, "scale": float}
var show_fps: bool = false


func set_touch_button_layout(key: String, nx: float, ny: float, sc: float) -> void:
	custom_touch_layout[key] = {
		"nx": clampf(nx, 0.04, 0.96),
		"ny": clampf(ny, 0.08, 0.96),
		"scale": clampf(sc, 0.55, 1.85)
	}


func reset_touch_layout() -> void:
	custom_touch_layout.clear()
	touch_scale = 1.0
	touch_y_offset = 0.0
	touch_opacity = 0.82
	settings_changed.emit()


func _process(delta: float) -> void:
	if is_in_game and not is_paused:
		play_time_seconds += delta
		if phase_active:
			phase_timer -= delta
			if phase_timer <= 0.0:
				set_phase_mode(false)


func reset_new_game() -> void:
	current_zone = "hero_cottage"
	current_spawn = "spawn_bed"
	checkpoint_zone = "sunvale_hamlet"
	checkpoint_spawn = "spawn_center"
	checkpoint_pos = Vector3(0.0, 1.5, 0.0)
	has_checkpoint_pos = false

	level = 1
	xp = 0
	attribute_points = 0
	attr_vitality = 0
	attr_might = 0
	attr_arcana = 0
	coins = 25
	max_health_bonus = 0.0
	max_mana_bonus = 0.0

	owned_weapons = ["iron_sabre"]
	equipped_weapon = "iron_sabre"
	owned_armors = ["scout_tunic"]
	equipped_armor = "scout_tunic"
	owned_crests = []
	weapon_crest = ""
	armor_crest = ""
	spell_crest = ""

	unlocked_spells = []
	spell_ranks = {}
	active_spell = ""

	potions = 2
	mana_vials = 1
	relics_collected = []

	visited_zones = ["hero_cottage"]
	completed_zones = []
	defeated_bosses = []
	opened_chests = []
	unlocked_doors = []
	broken_walls = []
	world_flags = {}
	completed_quests = []
	active_quests = ["q_awakening"]
	play_time_seconds = 0.0
	phase_active = false
	phase_timer = 0.0
	game_beaten = false

	health = get_max_health()
	mana = get_max_mana()
	_emit_all_stats()


func _emit_all_stats() -> void:
	stats_changed.emit()
	health_changed.emit(health, get_max_health())
	mana_changed.emit(mana, get_max_mana())
	coins_changed.emit(coins)
	xp_changed.emit(xp, xp_required_for_level(level), level)
	equipment_changed.emit()
	spell_changed.emit(active_spell)


func get_max_health() -> float:
	return 100.0 + float(attr_vitality) * 20.0 + float(level - 1) * 8.0 + max_health_bonus


func get_max_mana() -> float:
	return 60.0 + float(attr_arcana) * 14.0 + float(level - 1) * 4.0 + max_mana_bonus


func xp_required_for_level(lv: int) -> int:
	return int(round(65.0 + float(lv - 1) * 48.0 + float(lv - 1) * float(lv - 1) * 14.0))


func set_health(value: float) -> void:
	health = clampf(value, 0.0, get_max_health())
	health_changed.emit(health, get_max_health())


func heal(amount: float) -> void:
	set_health(health + amount)


func restore_full() -> void:
	health = get_max_health()
	mana = get_max_mana()
	health_changed.emit(health, get_max_health())
	mana_changed.emit(mana, get_max_mana())


func set_mana(value: float) -> void:
	mana = clampf(value, 0.0, get_max_mana())
	mana_changed.emit(mana, get_max_mana())


func spend_mana(cost: float) -> bool:
	if mana < cost:
		return false
	set_mana(mana - cost)
	return true


func add_coins(amount: int) -> void:
	coins = maxi(0, coins + amount)
	coins_changed.emit(coins)


func compute_monster_xp(monster_level: int, monster_hp: int) -> int:
	# RE-matched XP scaling formula (+5% per level above capped x1.20; 0 XP if >4 below)
	if monster_level < 1:
		return 0
	var base := float((monster_level + 3) * monster_hp) / maxf(1.0, 1.0 + float(monster_level - 1) * 0.25)
	var diff := monster_level - level
	if diff > 4:
		return int(round(base * 1.20))
	elif diff > 0:
		return int(round(base * (1.0 + 0.05 * float(diff))))
	elif diff == 0:
		return int(round(base))
	elif diff >= -4:
		return int(round(base * maxf(0.1, 1.0 + 0.18 * float(diff))))
	return 0


func add_xp(amount: int) -> void:
	xp += maxi(0, amount)
	var req := xp_required_for_level(level)
	var did_level := false
	while xp >= req:
		xp -= req
		level += 1
		attribute_points += 2
		did_level = true
		req = xp_required_for_level(level)
	xp_changed.emit(xp, req, level)
	if did_level:
		restore_full()
		leveled_up.emit(level, attribute_points)
		notify("LEVEL %d! (+2 Attribute Points)" % level, Color(1.0, 0.88, 0.35))
		AudioManager.play_sfx("level_up")


func spend_attribute_point(stat_name: String) -> bool:
	if attribute_points <= 0:
		return false
	match stat_name:
		"vitality":
			attr_vitality += 1
			health += 20.0
		"might":
			attr_might += 1
		"arcana":
			attr_arcana += 1
			mana += 14.0
		_:
			return false
	attribute_points -= 1
	_emit_all_stats()
	AudioManager.play_sfx("ui_confirm")
	return true


func get_weapon_damage_range() -> Vector2:
	var w := GameData.get_weapon(equipped_weapon)
	var base_min := float(w.get("min_damage", 6))
	var base_max := float(w.get("max_damage", 10))
	var might_bonus := float(attr_might) * 2.5 + float(level - 1) * 1.1
	var crest_bonus := 0.0
	if weapon_crest != "":
		crest_bonus = float(GameData.get_crest(weapon_crest).get("bonus_damage", 0))
	return Vector2(base_min + might_bonus + crest_bonus, base_max + might_bonus + crest_bonus)


func get_armor_damage_multiplier() -> float:
	var a := GameData.get_armor(equipped_armor)
	var reduction := float(a.get("damage_reduction", 0.0))
	if armor_crest == "frost_crest":
		reduction = minf(0.8, reduction + 0.08)
	return clampf(1.0 - reduction, 0.15, 1.0)


func get_spell_damage_range(spell_id: String) -> Vector2:
	var s := GameData.get_spell(spell_id)
	var rank := int(spell_ranks.get(spell_id, 1))
	var rank_scale := 1.0 + float(rank - 1) * 0.35
	var arcana_bonus := float(attr_arcana) * 3.0
	var crest_bonus := 0.0
	if spell_crest != "":
		crest_bonus = float(GameData.get_crest(spell_crest).get("bonus_damage", 0))
	var mn := float(s.get("min_damage", 0)) * rank_scale + (arcana_bonus + crest_bonus if float(s.get("max_damage", 0)) > 0.0 else 0.0)
	var mx := float(s.get("max_damage", 0)) * rank_scale + (arcana_bonus + crest_bonus if float(s.get("max_damage", 0)) > 0.0 else 0.0)
	return Vector2(mn, mx)


func get_spell_mana_cost(spell_id: String) -> float:
	var s := GameData.get_spell(spell_id)
	var rank := int(spell_ranks.get(spell_id, 1))
	return maxf(6.0, float(s.get("mana_cost", 12)) - float(rank - 1) * 2.0)


func grant_weapon(weapon_id: String) -> void:
	if not owned_weapons.has(weapon_id):
		owned_weapons.append(weapon_id)
	equipped_weapon = weapon_id
	equipment_changed.emit()
	notify("Acquired %s!" % str(GameData.get_weapon(weapon_id).get("name", weapon_id)), Color(0.45, 0.96, 0.72))


func equip_weapon(weapon_id: String) -> void:
	if owned_weapons.has(weapon_id):
		equipped_weapon = weapon_id
		equipment_changed.emit()


func grant_armor(armor_id: String) -> void:
	if not owned_armors.has(armor_id):
		owned_armors.append(armor_id)
	equipped_armor = armor_id
	equipment_changed.emit()
	notify("Acquired %s!" % str(GameData.get_armor(armor_id).get("name", armor_id)), Color(0.55, 0.85, 1.0))


func equip_armor(armor_id: String) -> void:
	if owned_armors.has(armor_id):
		equipped_armor = armor_id
		equipment_changed.emit()


func grant_crest(crest_id: String) -> void:
	if not owned_crests.has(crest_id):
		owned_crests.append(crest_id)
		if weapon_crest == "":
			weapon_crest = crest_id
	equipment_changed.emit()
	notify("Found %s!" % str(GameData.get_crest(crest_id).get("name", crest_id)), GameData.parse_color(str(GameData.get_crest(crest_id).get("color", "#ffab40"))))


func equip_crest(slot: String, crest_id: String) -> void:
	if crest_id != "" and not owned_crests.has(crest_id):
		return
	match slot:
		"weapon":
			weapon_crest = crest_id
		"armor":
			armor_crest = crest_id
		"spell":
			spell_crest = crest_id
	equipment_changed.emit()


func unlock_spell(spell_id: String) -> void:
	if not unlocked_spells.has(spell_id):
		unlocked_spells.append(spell_id)
		spell_ranks[spell_id] = 1
		active_spell = spell_id
		spell_changed.emit(active_spell)
		notify("Spell Unlocked: %s!" % str(GameData.get_spell(spell_id).get("name", spell_id)), Color(0.55, 0.82, 1.0))
		AudioManager.play_sfx("level_up")


func upgrade_spell(spell_id: String) -> bool:
	if not unlocked_spells.has(spell_id):
		return false
	var rank := int(spell_ranks.get(spell_id, 1))
	var max_rank := int(GameData.get_spell(spell_id).get("max_rank", 3))
	if rank >= max_rank:
		return false
	var cost := 80 * rank
	if coins < cost:
		return false
	add_coins(-cost)
	spell_ranks[spell_id] = rank + 1
	notify("%s upgraded to Rank %d!" % [str(GameData.get_spell(spell_id).get("name", spell_id)), rank + 1], Color(0.65, 0.9, 1.0))
	AudioManager.play_sfx("ui_confirm")
	return true


func cycle_spell() -> void:
	if unlocked_spells.is_empty():
		return
	var idx := unlocked_spells.find(active_spell)
	idx = (idx + 1) % unlocked_spells.size()
	active_spell = unlocked_spells[idx]
	spell_changed.emit(active_spell)
	AudioManager.play_sfx("ui_click")


func use_potion() -> bool:
	if potions <= 0 or health >= get_max_health():
		return false
	potions -= 1
	heal(get_max_health() * 0.5)
	stats_changed.emit()
	AudioManager.play_sfx("pickup_heart")
	notify("Used Sun Elixir", Color(1.0, 0.48, 0.52))
	return true


func use_mana_vial() -> bool:
	if mana_vials <= 0 or mana >= get_max_mana():
		return false
	mana_vials -= 1
	set_mana(mana + get_max_mana() * 0.6)
	stats_changed.emit()
	AudioManager.play_sfx("pickup_mana")
	notify("Used Aether Vial", Color(0.45, 0.82, 1.0))
	return true


func set_phase_mode(active: bool, duration: float = 9.0) -> void:
	phase_active = active
	phase_timer = duration if active else 0.0
	phase_mode_changed.emit(phase_active)


func mark_zone_visited(zone_id: String) -> void:
	if not visited_zones.has(zone_id):
		visited_zones.append(zone_id)


func mark_boss_defeated(boss_id: String, zone_id: String) -> void:
	if not defeated_bosses.has(boss_id):
		defeated_bosses.append(boss_id)
	if not completed_zones.has(zone_id):
		completed_zones.append(zone_id)
	boss_defeated_event.emit(boss_id)


func add_relic(relic_id: String) -> void:
	if not relics_collected.has(relic_id):
		relics_collected.append(relic_id)
		notify("Aether Relic Secured (%d/3)!" % relics_collected.size(), Color(0.55, 1.0, 0.78))
		if relics_collected.size() >= 3 and not owned_weapons.has("aetherblade"):
			grant_weapon("aetherblade")


func start_quest(quest_id: String) -> void:
	if not completed_quests.has(quest_id) and not active_quests.has(quest_id):
		active_quests.append(quest_id)
		quest_updated.emit(quest_id, false)


func complete_quest(quest_id: String, next_quest_id: String = "") -> void:
	if not completed_quests.has(quest_id):
		completed_quests.append(quest_id)
		active_quests.erase(quest_id)
		quest_updated.emit(quest_id, true)
	if next_quest_id != "":
		start_quest(next_quest_id)


func notify(message: String, accent: Color = Color(0.85, 0.94, 1.0)) -> void:
	notification_requested.emit(message, accent)


func get_completion_percent() -> int:
	var total := 11 + 3 + 4 + 3 # zones + bosses + spells + relics
	var done := visited_zones.size() + defeated_bosses.size() + unlocked_spells.size() + relics_collected.size()
	return clampi(int(round(100.0 * float(done) / float(total))), 0, 100)


func to_save_dict() -> Dictionary:
	return {
		"current_zone": current_zone,
		"current_spawn": current_spawn,
		"checkpoint_zone": checkpoint_zone,
		"checkpoint_spawn": checkpoint_spawn,
		"checkpoint_pos": [checkpoint_pos.x, checkpoint_pos.y, checkpoint_pos.z],
		"has_checkpoint_pos": has_checkpoint_pos,
		"level": level,
		"xp": xp,
		"attribute_points": attribute_points,
		"attr_vitality": attr_vitality,
		"attr_might": attr_might,
		"attr_arcana": attr_arcana,
		"coins": coins,
		"health": health,
		"mana": mana,
		"max_health_bonus": max_health_bonus,
		"max_mana_bonus": max_mana_bonus,
		"owned_weapons": owned_weapons.duplicate(),
		"equipped_weapon": equipped_weapon,
		"owned_armors": owned_armors.duplicate(),
		"equipped_armor": equipped_armor,
		"owned_crests": owned_crests.duplicate(),
		"weapon_crest": weapon_crest,
		"armor_crest": armor_crest,
		"spell_crest": spell_crest,
		"unlocked_spells": unlocked_spells.duplicate(),
		"spell_ranks": spell_ranks.duplicate(),
		"active_spell": active_spell,
		"potions": potions,
		"mana_vials": mana_vials,
		"relics_collected": relics_collected.duplicate(),
		"visited_zones": visited_zones.duplicate(),
		"completed_zones": completed_zones.duplicate(),
		"defeated_bosses": defeated_bosses.duplicate(),
		"opened_chests": opened_chests.duplicate(),
		"unlocked_doors": unlocked_doors.duplicate(),
		"broken_walls": broken_walls.duplicate(),
		"world_flags": world_flags.duplicate(),
		"completed_quests": completed_quests.duplicate(),
		"active_quests": active_quests.duplicate(),
		"play_time_seconds": play_time_seconds,
		"game_beaten": game_beaten,
		"settings": {
			"music_volume": music_volume,
			"sfx_volume": sfx_volume,
			"ambient_volume": ambient_volume,
			"graphics_preset": graphics_preset,
			"touch_scale": touch_scale,
			"touch_opacity": touch_opacity,
			"touch_y_offset": touch_y_offset,
			"custom_touch_layout": custom_touch_layout.duplicate(true),
			"show_fps": show_fps
		}
	}


func apply_save_dict(data: Dictionary) -> void:
	current_zone = str(data.get("current_zone", "hero_cottage"))
	if current_zone == "sunvale_forest":
		current_zone = "sunvale_hamlet"
	current_spawn = str(data.get("current_spawn", "spawn_bed"))
	checkpoint_zone = str(data.get("checkpoint_zone", current_zone))
	checkpoint_spawn = str(data.get("checkpoint_spawn", current_spawn))
	var cp: Variant = data.get("checkpoint_pos", [0.0, 1.5, 0.0])
	if typeof(cp) == TYPE_ARRAY and (cp as Array).size() == 3:
		checkpoint_pos = Vector3(float(cp[0]), float(cp[1]), float(cp[2]))
	has_checkpoint_pos = bool(data.get("has_checkpoint_pos", false))

	level = maxi(1, int(data.get("level", 1)))
	xp = maxi(0, int(data.get("xp", 0)))
	attribute_points = maxi(0, int(data.get("attribute_points", 0)))
	attr_vitality = maxi(0, int(data.get("attr_vitality", 0)))
	attr_might = maxi(0, int(data.get("attr_might", 0)))
	attr_arcana = maxi(0, int(data.get("attr_arcana", 0)))
	coins = maxi(0, int(data.get("coins", 0)))
	max_health_bonus = float(data.get("max_health_bonus", 0.0))
	max_mana_bonus = float(data.get("max_mana_bonus", 0.0))
	health = clampf(float(data.get("health", get_max_health())), 1.0, get_max_health())
	mana = clampf(float(data.get("mana", get_max_mana())), 0.0, get_max_mana())

	owned_weapons = _to_str_array(data.get("owned_weapons", ["iron_sabre"]))
	if owned_weapons.is_empty():
		owned_weapons = ["iron_sabre"]
	equipped_weapon = str(data.get("equipped_weapon", owned_weapons[0]))
	owned_armors = _to_str_array(data.get("owned_armors", ["scout_tunic"]))
	if owned_armors.is_empty():
		owned_armors = ["scout_tunic"]
	equipped_armor = str(data.get("equipped_armor", owned_armors[0]))
	owned_crests = _to_str_array(data.get("owned_crests", []))
	weapon_crest = str(data.get("weapon_crest", ""))
	armor_crest = str(data.get("armor_crest", ""))
	spell_crest = str(data.get("spell_crest", ""))

	unlocked_spells = _to_str_array(data.get("unlocked_spells", []))
	spell_ranks = {}
	var sr: Variant = data.get("spell_ranks", {})
	if typeof(sr) == TYPE_DICTIONARY:
		for k in (sr as Dictionary).keys():
			spell_ranks[str(k)] = int(sr[k])
	active_spell = str(data.get("active_spell", unlocked_spells[0] if not unlocked_spells.is_empty() else ""))

	potions = maxi(0, int(data.get("potions", 2)))
	mana_vials = maxi(0, int(data.get("mana_vials", 1)))
	relics_collected = _to_str_array(data.get("relics_collected", []))

	visited_zones = _to_str_array(data.get("visited_zones", ["sunvale_forest"]))
	completed_zones = _to_str_array(data.get("completed_zones", []))
	defeated_bosses = _to_str_array(data.get("defeated_bosses", []))
	opened_chests = _to_str_array(data.get("opened_chests", []))
	unlocked_doors = _to_str_array(data.get("unlocked_doors", []))
	broken_walls = _to_str_array(data.get("broken_walls", []))
	var wf: Variant = data.get("world_flags", {})
	world_flags = wf.duplicate() if typeof(wf) == TYPE_DICTIONARY else {}
	completed_quests = _to_str_array(data.get("completed_quests", []))
	active_quests = _to_str_array(data.get("active_quests", ["q_awakening"]))
	play_time_seconds = maxf(0.0, float(data.get("play_time_seconds", 0.0)))
	game_beaten = bool(data.get("game_beaten", false))

	var s: Variant = data.get("settings", {})
	if typeof(s) == TYPE_DICTIONARY:
		music_volume = clampf(float(s.get("music_volume", music_volume)), 0.0, 1.0)
		sfx_volume = clampf(float(s.get("sfx_volume", sfx_volume)), 0.0, 1.0)
		ambient_volume = clampf(float(s.get("ambient_volume", ambient_volume)), 0.0, 1.0)
		graphics_preset = clampi(int(s.get("graphics_preset", graphics_preset)), 0, 2)
		touch_scale = clampf(float(s.get("touch_scale", touch_scale)), 0.65, 1.55)
		touch_opacity = clampf(float(s.get("touch_opacity", touch_opacity)), 0.35, 1.0)
		touch_y_offset = clampf(float(s.get("touch_y_offset", touch_y_offset)), -80.0, 80.0)
		custom_touch_layout = {}
		var ctl: Variant = s.get("custom_touch_layout", {})
		if typeof(ctl) == TYPE_DICTIONARY:
			for k in (ctl as Dictionary).keys():
				var entry: Variant = ctl[k]
				if typeof(entry) == TYPE_DICTIONARY:
					var ed := entry as Dictionary
					set_touch_button_layout(str(k), float(ed.get("nx", 0.5)), float(ed.get("ny", 0.8)), float(ed.get("scale", 1.0)))
		show_fps = bool(s.get("show_fps", show_fps))

	settings_changed.emit()
	_emit_all_stats()


func _to_str_array(v: Variant) -> Array[String]:
	var out: Array[String] = []
	if typeof(v) == TYPE_ARRAY:
		for item in (v as Array):
			out.append(str(item))
	return out
