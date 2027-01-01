class_name NpcActor
extends Area3D
## Friendly NPC with bobbing silhouette, speech bubble, and contextual interact callback.

signal interacted(npc: NpcActor)

var npc_name: String = "Villager"
var lines: Array[String] = []
var on_interact_cb: Callable = Callable()
var _line_idx: int = 0
var _bubble: Label3D = null
var _bubble_timer: float = 0.0
var _body_pivot: Node3D = null
var _anim_t: float = 0.0
var _player_inside: bool = false


func setup(p_name: String, cloak_color: Color, p_lines: Array[String], cb: Callable = Callable()) -> void:
	npc_name = p_name
	lines = p_lines
	on_interact_cb = cb
	collision_layer = 32
	collision_mask = 2

	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new(); bs.size = Vector3(3.2, 2.8, 2.0)
	col.shape = bs; col.position.y = 1.2
	add_child(col)

	_body_pivot = Node3D.new()
	add_child(_body_pivot)
	var npc_glb := ModelLoader.instantiate_glb("res://resources/models/npc_villager.glb")
	_body_pivot.add_child(npc_glb)
	var mats := ModelLoader.make_unique_materials(npc_glb)
	if mats.size() >= 1:
		mats[0].albedo_color = cloak_color.lightened(0.18)
	if mats.size() >= 3:
		mats[2].albedo_color = cloak_color
	# Guards (Warden Bran) wear armored shoulders without the wizard hat!
	if npc_name.contains("Warden"):
		var hat_node := npc_glb.find_child("NpcHat", true, false)
		if hat_node is Node3D:
			(hat_node as Node3D).visible = false

	var name_lbl := Label3D.new()
	name_lbl.text = npc_name
	name_lbl.position = Vector3(0, 2.52, 0)
	name_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_lbl.font_size = 28; name_lbl.outline_size = 7; name_lbl.pixel_size = 0.01
	name_lbl.modulate = Color(1.0, 0.9, 0.56)
	add_child(name_lbl)

	_bubble = Label3D.new()
	_bubble.visible = false
	_bubble.position = Vector3(0, 3.35, 0.4)
	_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bubble.no_depth_test = true
	_bubble.font_size = 26; _bubble.outline_size = 8; _bubble.pixel_size = 0.011
	_bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble.width = 360.0
	_bubble.modulate = Color(0.96, 0.98, 1.0)
	add_child(_bubble)

	body_entered.connect(_on_enter)
	body_exited.connect(_on_exit)


func _process(delta: float) -> void:
	_anim_t += delta
	if _body_pivot != null:
		_body_pivot.position.y = sin(_anim_t * 2.2) * 0.03
	if _bubble_timer > 0.0:
		_bubble_timer -= delta
		if _bubble_timer <= 0.0 and _bubble != null:
			_bubble.visible = false


func trigger_interact() -> void:
	if not lines.is_empty():
		show_speech(lines[_line_idx % lines.size()], 4.2)
		_line_idx = (_line_idx + 1) % lines.size()
	AudioManager.play_sfx("ui_click")
	if on_interact_cb.is_valid():
		on_interact_cb.call(self)
	interacted.emit(self)


func show_speech(text: String, duration: float = 4.0) -> void:
	if _bubble == null:
		return
	_bubble.text = text
	_bubble.visible = true
	_bubble_timer = duration


func _on_enter(body: Node3D) -> void:
	if body.is_in_group("player"):
		_player_inside = true
		GameState.set_meta("nearby_interact", self)
		GameState.set_meta("nearby_label", "TALK")
		if _bubble != null and not _bubble.visible and not lines.is_empty():
			show_speech(lines[0], 3.2)


func _on_exit(body: Node3D) -> void:
	if body.is_in_group("player"):
		_player_inside = false
		if GameState.has_meta("nearby_interact") and GameState.get_meta("nearby_interact") == self:
			GameState.remove_meta("nearby_interact")
			GameState.remove_meta("nearby_label")
