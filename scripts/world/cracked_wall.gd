class_name CrackedWall
extends StaticBody3D
## Secret destructible masonry wall with glowing amber rune fissures (broken by Cinder Bomb).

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
	m.material_override = ProceduralTextures.get_ground_material("cave", false)
	add_child(m)

	var crack_mat := ProceduralTextures.get_emissive_material(Color(1.0, 0.56, 0.18), 2.2)
	for cfg in [[0.0, 0.0, 0.18, p_size.y * 0.72], [-0.28, 0.35, -0.45, p_size.y * 0.42], [0.24, -0.42, 0.52, p_size.y * 0.38]]:
		var cm := MeshInstance3D.new(); var cbm := BoxMesh.new(); cbm.size = Vector3(p_size.x + 0.10, cfg[3], 0.14)
		cm.mesh = cbm; cm.position = Vector3(0, cfg[1], cfg[0]); cm.rotation.x = cfg[2]
		cm.material_override = crack_mat
		add_child(cm)


func shatter() -> void:
	if _shattered:
		return
	_shattered = true
	if wall_id != "" and not GameState.broken_walls.has(wall_id):
		GameState.broken_walls.append(wall_id)
	AudioManager.play_sfx("bomb")
	if vfx != null:
		vfx.spawn_burst(global_position, Color(1.0, 0.65, 0.25), 18, 8.8, 16.0, 1.2)
	GameState.notify("Secret Passage Revealed!", Color(1.0, 0.86, 0.38))
	SaveManager.save_game()
	queue_free()
