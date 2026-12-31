class_name CrackedWall
extends StaticBody3D
## Secret destructible wall broken by Cinder Bomb explosions.

var wall_id: String = ""
var vfx: VFXManager = null
var _shattered: bool = false


func setup(p_id: String, p_size: Vector3, p_vfx: VFXManager) -> void:
	wall_id = p_id
	vfx = p_vfx
	add_to_group("cracked_wall")
	collision_layer = 1 | 32
	collision_mask = 0
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new(); bs.size = p_size
	col.shape = bs
	add_child(col)

	var m := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = p_size
	m.mesh = bm
	m.material_override = ProceduralTextures.get_simple_material(Color(0.52, 0.36, 0.28), 0.9)
	add_child(m)

	var crack := MeshInstance3D.new()
	var cm := BoxMesh.new(); cm.size = Vector3(p_size.x + 0.08, p_size.y * 0.65, 0.18)
	crack.mesh = cm
	crack.material_override = ProceduralTextures.get_emissive_material(Color(1.0, 0.62, 0.28), 1.0)
	add_child(crack)


func shatter() -> void:
	if _shattered:
		return
	_shattered = true
	if wall_id != "" and not GameState.broken_walls.has(wall_id):
		GameState.broken_walls.append(wall_id)
	AudioManager.play_sfx("bomb")
	if vfx != null:
		vfx.spawn_burst(global_position, Color(0.7, 0.5, 0.36), 16, 8.0, 16.0, 1.1)
	GameState.notify("Secret Passage Revealed!", Color(1.0, 0.86, 0.38))
	SaveManager.save_game()
	queue_free()
