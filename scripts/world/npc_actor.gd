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
	var robe := MeshInstance3D.new()
	var rm := CylinderMesh.new(); rm.top_radius = 0.24; rm.bottom_radius = 0.36; rm.height = 1.25
	robe.mesh = rm; robe.position.y = 0.65
	robe.material_override = ProceduralTextures.get_simple_material(cloak_color, 0.72)
	_body_pivot.add_child(robe)

	var head := MeshInstance3D.new()
	var hm := SphereMesh.new(); hm.radius = 0.21; hm.height = 0.42
	head.mesh = hm; head.position.y = 1.48
	head.material_override = ProceduralTextures.get_simple_material(Color(0.92, 0.76, 0.62), 0.7)
	_body_pivot.add_child(head)

	var hat := MeshInstance3D.new()
	var htm := BoxMesh.new(); htm.size = Vector3(0.42, 0.16, 0.42)
	hat.mesh = htm; hat.position.y = 1.66
	hat.material_override = ProceduralTextures.get_simple_material(cloak_color.darkened(0.35), 0.8)
	_body_pivot.add_child(hat)

	var name_lbl := Label3D.new()
	name_lbl.text = npc_name
	name_lbl.position = Vector3(0, 2.15, 0)
	name_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_lbl.font_size = 28; name_lbl.outline_size = 7; name_lbl.pixel_size = 0.01
	name_lbl.modulate = Color(1.0, 0.9, 0.56)
	add_child(name_lbl)

	_bubble = Label3D.new()
	_bubble.visible = false
	_bubble.position = Vector3(0, 2.95, 0.4)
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
