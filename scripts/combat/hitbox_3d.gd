class_name Hitbox3D
extends Area3D
## Reusable 2.5D combat hitbox supporting physical/magic multipliers, knockback, and hit deduplication.

signal hit_landed(target: Node, damage: float)

@export var is_player_attack: bool = true
@export var min_damage: float = 6.0
@export var max_damage: float = 10.0
@export var phys_factor: float = 1.0
@export var magic_factor: float = 0.0
@export var knockback_speed: float = 7.5
@export var knockback_up: float = 3.8
@export var can_be_blocked: bool = true
@export var element: String = ""
@export var active: bool = false

var owner_actor: Node3D = null
var _already_hit: Dictionary = {}
var _col_shape: CollisionShape3D = null
var _box: BoxShape3D = null


func _ready() -> void:
	collision_layer = 8 if is_player_attack else 16 # Layer 4=PlayerHitbox, Layer 5=EnemyHitbox
	collision_mask = 4 if is_player_attack else 2  # Layer 3=Enemies, Layer 2=Player
	monitoring = active
	monitorable = false
	for child in get_children():
		if child is CollisionShape3D:
			_col_shape = child as CollisionShape3D
			if _col_shape.shape is BoxShape3D:
				_box = _col_shape.shape as BoxShape3D
			break
	if _col_shape == null:
		_col_shape = CollisionShape3D.new()
		_box = BoxShape3D.new()
		_box.size = Vector3(1.6, 0.9, 1.8)
		_col_shape.shape = _box
		add_child(_col_shape)
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)


func set_box_size(size: Vector3) -> void:
	if _box != null:
		_box.size = size


func set_active(enabled: bool) -> void:
	active = enabled
	monitoring = enabled
	if enabled:
		_already_hit.clear()


func roll_damage() -> float:
	return round(randf_range(min_damage, maxf(min_damage, max_damage)))


func _on_area_entered(area: Area3D) -> void:
	_try_hit(area.get_parent())


func _on_body_entered(body: Node3D) -> void:
	_try_hit(body)


func _try_hit(target: Node) -> void:
	if not active or target == null or target == owner_actor:
		return
	var id := target.get_instance_id()
	if _already_hit.has(id):
		return
	if not target.has_method("receive_damage"):
		return
	_already_hit[id] = true

	var raw_dmg := roll_damage()
	var dir := 1.0
	if owner_actor != null and target is Node3D:
		dir = 1.0 if (target as Node3D).global_position.x >= owner_actor.global_position.x else -1.0
	var payload := {
		"damage": raw_dmg,
		"phys_factor": phys_factor,
		"magic_factor": magic_factor,
		"knockback": Vector3(dir * knockback_speed, knockback_up, 0.0),
		"can_be_blocked": can_be_blocked,
		"element": element,
		"from_player": is_player_attack,
		"source": owner_actor
	}
	var applied: float = float(target.call("receive_damage", payload))
	hit_landed.emit(target, applied)
