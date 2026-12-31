extends Node
## Central read-only database loaded from JSON manifests in res://resources/data/.

var weapons: Dictionary = {}
var weapon_order: Array[String] = []
var armors: Dictionary = {}
var armor_order: Array[String] = []
var crests: Dictionary = {}
var crest_order: Array[String] = []
var consumables: Dictionary = {}
var spells: Dictionary = {}
var spell_order: Array[String] = []
var quests: Dictionary = {}
var quest_order: Array[String] = []
var zones: Dictionary = {}
var zone_order: Array[String] = []


func _ready() -> void:
	_load_all()


func _load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("GameData: Missing manifest %s" % path)
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("GameData: Failed to open %s" % path)
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("GameData: Invalid JSON dictionary in %s" % path)
		return {}
	return parsed as Dictionary


func _load_all() -> void:
	weapons.clear()
	weapon_order.clear()
	armors.clear()
	armor_order.clear()
	crests.clear()
	crest_order.clear()
	consumables.clear()
	spells.clear()
	spell_order.clear()
	quests.clear()
	quest_order.clear()
	zones.clear()
	zone_order.clear()

	var items_data := _load_json("res://resources/data/items.json")
	for entry in items_data.get("weapons", []):
		var id := str(entry.get("id", ""))
		if id != "":
			weapons[id] = entry
			weapon_order.append(id)
	for entry in items_data.get("armors", []):
		var id := str(entry.get("id", ""))
		if id != "":
			armors[id] = entry
			armor_order.append(id)
	for entry in items_data.get("crests", []):
		var id := str(entry.get("id", ""))
		if id != "":
			crests[id] = entry
			crest_order.append(id)
	for entry in items_data.get("consumables", []):
		var id := str(entry.get("id", ""))
		if id != "":
			consumables[id] = entry

	var spells_data := _load_json("res://resources/data/spells.json")
	for entry in spells_data.get("spells", []):
		var id := str(entry.get("id", ""))
		if id != "":
			spells[id] = entry
			spell_order.append(id)

	var quests_data := _load_json("res://resources/data/quests.json")
	for entry in quests_data.get("quests", []):
		var id := str(entry.get("id", ""))
		if id != "":
			quests[id] = entry
			quest_order.append(id)

	var zones_data := _load_json("res://resources/data/zones.json")
	for entry in zones_data.get("zones", []):
		var id := str(entry.get("id", ""))
		if id != "":
			zones[id] = entry
			zone_order.append(id)


func get_weapon(id: String) -> Dictionary:
	return weapons.get(id, weapons.get("iron_sabre", {}))


func get_armor(id: String) -> Dictionary:
	return armors.get(id, armors.get("scout_tunic", {}))


func get_crest(id: String) -> Dictionary:
	return crests.get(id, {})


func get_spell(id: String) -> Dictionary:
	return spells.get(id, {})


func get_zone(id: String) -> Dictionary:
	return zones.get(id, zones.get("sunvale_forest", {}))


func get_quest(id: String) -> Dictionary:
	return quests.get(id, {})


func parse_color(hex: String, fallback: Color = Color.WHITE) -> Color:
	if hex == "":
		return fallback
	return Color.html(hex)
