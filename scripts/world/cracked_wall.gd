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

	var crack_mat := ProceduralTextures.get_emissive_material(Color(1.0, 0.56, 0.16), 2.1)
	# Visible jagged rune fissures across BOTH front (+Z) and side (-X) faces!
	for cfg in [[0.0, 0.25, 0.22, p_size.y * 0.52], [-0.22, -0.35, -0.34, p_size.y * 0.40], [0.22, 0.0, 0.42, p_size.y * 0.34]]:
		var side_c := MeshInstance3D.new(); var sbm := BoxMesh.new(); sbm.size = Vector3(p_size.x + 0.12, cfg[3], 0.12)
		side_c.mesh = sbm; side_c.position = Vector3(0, cfg[1], cfg[0]); side_c.rotation.x = cfg[2]
		side_c.material_override = crack_mat; add_child(side_c)
		var front_c := MeshInstance3D.new(); var fbm := BoxMesh.new(); fbm.size = Vector3(0.12, cfg[3], p_size.z + 0.12)
		front_c.mesh = fbm; front_c.position = Vector3(cfg[0], cfg[1], 0); front_c.rotation.z = cfg[2]
		front_c.material_override = crack_mat; add_child(front_c)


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
