class_name BreakableProp
extends StaticBody3D
## Destructible urn/crate that shatters on sword or spell hit and drops loot.

var vfx: VFXManager = null
var pickups_parent: Node3D = null
var _broken: bool = false


func _ready() -> void:
	collision_layer = 4 # Hittable by PlayerHitbox
	collision_mask = 0
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new(); bs.size = Vector3(0.8, 0.95, 0.8)
	col.shape = bs; col.position.y = 0.48
	add_child(col)

	var m := MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = 0.28; cm.bottom_radius = 0.36; cm.height = 0.88
	m.mesh = cm; m.position.y = 0.44
	m.material_override = ProceduralTextures.get_simple_material(Color(0.58, 0.42, 0.28), 0.8)
	add_child(m)


func receive_damage(_payload: Dictionary) -> float:
	if _broken:
		return 0.0
	_broken = true
	AudioManager.play_sfx("hit")
	if vfx != null:
		vfx.spawn_burst(global_position + Vector3(0, 0.5, 0), Color(0.68, 0.5, 0.34), 8, 5.2, 14.0, 0.8)
	var parent := pickups_parent if pickups_parent != null else get_parent()
	if parent != null and randf() < 0.72:
		var is_coin := randf() < 0.7
		var p := PickupItem.new()
		p.setup("coin" if is_coin else "heart", 6 if is_coin else 14)
		parent.add_child(p)
		p.global_position = global_position + Vector3(0, 0.6, 0)
	queue_free()
	return 1.0
