class_name SpellProjectile
extends Area3D
## Handles Arcane Bolt, Cinder Bomb, Zephyr Grasp, and enemy projectiles.

signal exploded(pos: Vector3)

var spell_type: String = "arcane_bolt"
var from_player: bool = true
var velocity: Vector3 = Vector3.ZERO
var proj_gravity: float = 0.0
var damage: float = 14.0
var phys_factor: float = 0.0
var magic_factor: float = 1.0
var blast_radius: float = 3.2
var element: String = ""
var lifetime: float = 2.6
var max_range: float = 10.5
var origin_pos: Vector3 = Vector3.ZERO
var caster: Node3D = null
var vfx: VFXManager = null

static var _shape_bolt: SphereShape3D = null
static var _shape_bomb: SphereShape3D = null
static var _mesh_bolt: SphereMesh = null
static var _mesh_bomb: SphereMesh = null
static var _mesh_beam: CylinderMesh = null

var _age: float = 0.0
var _done: bool = false
var _mesh: MeshInstance3D = null
var _beam: MeshInstance3D = null
var _color: Color = Color(0.31, 0.76, 0.97)


func setup(params: Dictionary) -> void:
	spell_type = str(params.get("type", "arcane_bolt"))
	from_player = bool(params.get("from_player", true))
	velocity = params.get("velocity", Vector3(20.0, 0.0, 0.0))
	proj_gravity = float(params.get("gravity", 0.0))
	damage = float(params.get("damage", 14.0))
	phys_factor = float(params.get("phys_factor", 0.0))
	magic_factor = float(params.get("magic_factor", 1.0))
	blast_radius = float(params.get("blast_radius", 3.2))
	element = str(params.get("element", ""))
	lifetime = float(params.get("lifetime", 2.6))
	max_range = float(params.get("max_range", 10.5))
	caster = params.get("caster", null)
	vfx = params.get("vfx", null)
	_color = params.get("color", Color(0.31, 0.76, 0.97))


func _ready() -> void:
	origin_pos = global_position
	collision_layer = 8 if from_player else 16
	collision_mask = 1 | (4 if from_player else 2) | 32 # Ground + target + Interactables (cracked walls/anchors)
	monitoring = true
	monitorable = false

	var col := CollisionShape3D.new()
	if _shape_bolt == null:
		_shape_bolt = SphereShape3D.new(); _shape_bolt.radius = 0.42
		_shape_bomb = SphereShape3D.new(); _shape_bomb.radius = 0.36
		_mesh_bolt = SphereMesh.new(); _mesh_bolt.radius = 0.28; _mesh_bolt.height = 0.56; _mesh_bolt.radial_segments = 12; _mesh_bolt.rings = 8
		_mesh_bomb = SphereMesh.new(); _mesh_bomb.radius = 0.34; _mesh_bomb.height = 0.68; _mesh_bomb.radial_segments = 12; _mesh_bomb.rings = 8
		_mesh_beam = CylinderMesh.new(); _mesh_beam.top_radius = 0.07; _mesh_beam.bottom_radius = 0.07; _mesh_beam.height = 1.0; _mesh_beam.radial_segments = 8
	col.shape = _shape_bolt if spell_type != "cinder_bomb" else _shape_bomb
	add_child(col)

	_mesh = MeshInstance3D.new()
	_mesh.mesh = _mesh_bolt if spell_type != "cinder_bomb" else _mesh_bomb
	_mesh.material_override = ProceduralTextures.get_emissive_material(_color, 2.3)
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)

	if spell_type == "zephyr_grasp":
		_beam = MeshInstance3D.new()
		_beam.mesh = _mesh_beam
		_beam.material_override = ProceduralTextures.get_emissive_material(_color, 2.0, 0.85)
		_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_beam)

	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


func _physics_process(delta: float) -> void:
	if _done:
		return
	_age += delta
	if _age <= delta * 1.5 and origin_pos == Vector3.ZERO:
		origin_pos = global_position
	if _age >= lifetime:
		if spell_type == "cinder_bomb":
			_explode()
		else:
			_finish()
		return

	velocity.y -= proj_gravity * delta
	global_position += velocity * delta
	global_position.z = 0.0
	_mesh.rotation += Vector3(0.0, 5.0, 8.0) * delta

	if spell_type == "zephyr_grasp":
		if is_instance_valid(caster) and _beam != null:
			var from := caster.global_position + Vector3(0.0, 0.9, 0.0)
			var delta_v := global_position - from
			var dist := maxf(0.1, delta_v.length())
			_beam.global_position = from + delta_v * 0.5
			_beam.scale = Vector3(1.0, dist, 1.0)
			_beam.rotation = Vector3(0.0, 0.0, atan2(delta_v.y, delta_v.x) - PI * 0.5)
		if global_position.distance_to(origin_pos) >= max_range:
			_finish()


func _on_area_entered(area: Area3D) -> void:
	if _done:
		return
	if area.is_in_group("grapple_anchor") and spell_type == "zephyr_grasp":
		if is_instance_valid(caster) and caster.has_method("pull_toward"):
			caster.call("pull_toward", area.global_position)
		if vfx != null:
			vfx.spawn_ring(area.global_position, _color, 1.8, 0.24, true)
		_finish()


func _on_body_entered(body: Node3D) -> void:
	if _done or body == caster:
		return
	if body.is_in_group("cracked_wall") and spell_type == "cinder_bomb":
		_explode()
		return

	if spell_type == "cinder_bomb":
		_explode()
		return

	if body.has_method("receive_damage"):
		var is_enemy_target := (from_player and body.is_in_group("enemies")) or (not from_player and body.is_in_group("player"))
		if is_enemy_target:
			var dir := 1.0 if velocity.x >= 0.0 else -1.0
			body.call("receive_damage", {
				"damage": damage,
				"phys_factor": phys_factor,
				"magic_factor": magic_factor,
				"knockback": Vector3(dir * 6.5, 3.2, 0.0),
				"can_be_blocked": not from_player,
				"element": element,
				"from_player": from_player,
				"source": caster
			})
			if spell_type == "zephyr_grasp" and from_player and is_instance_valid(caster):
				# Pull lighter enemies closer to Kael
				if body is CharacterBody3D and body.is_in_group("enemies") and not body.is_in_group("bosses"):
					var pull_dir := (caster.global_position - body.global_position).normalized()
					(body as CharacterBody3D).velocity = Vector3(pull_dir.x * 11.0, 4.5, 0.0)
			if vfx != null:
				vfx.spawn_burst(global_position, _color, 9, 6.0, 10.0, 0.9)
			_finish()
			return

	# Solid terrain impact
	if body is StaticBody3D or body is AnimatableBody3D:
		if vfx != null:
			vfx.spawn_burst(global_position, _color, 6, 4.5, 10.0, 0.7)
		_finish()


func _explode() -> void:
	if _done:
		return
	_done = true
	AudioManager.play_sfx("bomb")
	if vfx != null:
		vfx.spawn_burst(global_position, _color, 18, 10.5, 16.0, 1.35)
		vfx.spawn_ring(global_position, _color, blast_radius * 1.6, 0.34, true)
	exploded.emit(global_position)

	# Damage enemies & break cracked walls within blast_radius
	var tree := get_tree()
	if tree != null:
		for node in tree.get_nodes_in_group("enemies"):
			if node is Node3D and (node as Node3D).global_position.distance_to(global_position) <= blast_radius:
				var dir := 1.0 if (node as Node3D).global_position.x >= global_position.x else -1.0
				node.call("receive_damage", {
					"damage": damage,
					"phys_factor": phys_factor,
					"magic_factor": magic_factor,
					"knockback": Vector3(dir * 10.5, 6.0, 0.0),
					"can_be_blocked": false,
					"element": "fire" if element == "" else element,
					"from_player": from_player,
					"source": caster
				})
		for wall in tree.get_nodes_in_group("cracked_wall"):
			if wall is Node3D and (wall as Node3D).global_position.distance_to(global_position) <= blast_radius + 0.8:
				if wall.has_method("shatter"):
					wall.call("shatter")
	queue_free()


func _finish() -> void:
	_done = true
	queue_free()
