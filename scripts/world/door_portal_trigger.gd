extends Area3D
## Contextual TapToEnter doorway portal (matches Swordigo's door portal interaction).


func _ready() -> void:
	body_entered.connect(_on_enter)
	body_exited.connect(_on_exit)


func trigger_interact() -> void:
	var tz := str(get_meta("target_zone", ""))
	var ts := str(get_meta("target_spawn", ""))
	if tz != "":
		AudioManager.play_sfx("door")
		GameState.zone_transition_requested.emit(tz, ts)


func _on_enter(body: Node3D) -> void:
	if body.is_in_group("player"):
		GameState.set_meta("nearby_interact", self)
		GameState.set_meta("nearby_label", "ENTER")


func _on_exit(body: Node3D) -> void:
	if body.is_in_group("player"):
		if GameState.has_meta("nearby_interact") and GameState.get_meta("nearby_interact") == self:
			GameState.remove_meta("nearby_interact")
			GameState.remove_meta("nearby_label")
