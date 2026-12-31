class_name PickupItem
extends Area3D
## Bouncy world pickup (coin, xp, heart, mana, potion) with gentle magnetic pull.

var kind: String = "coin"
var value: int = 5
var velocity: Vector3 = Vector3.ZERO
var age: float = 0.0
var _mesh: MeshInstance3D = null
var _collected: bool = false


func setup(p_kind: String, p_value: int, launch_vel: Vector3 = Vector3.ZERO) -> void:
	kind = p_kind
	value = p_value
	velocity = launch_vel if launch_vel != Vector3.ZERO else Vector3(randf_range(-2.4, 2.4), randf_range(5.0, 7.2), 0.0)


func _ready() -> void:
	collision_layer = 32
	collision_mask = 2 # Player
	monitoring = true
	monitorable = false

	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.55
	col.shape = sph
	add_child(col)

	_mesh = MeshInstance3D.new()
	var color := Color(1.0, 0.84, 0.2)
	match kind:
		"coin":
			var c := CylinderMesh.new()
			c.top_radius = 0.22; c.bottom_radius = 0.22; c.height = 0.09
			_mesh.mesh = c
			_mesh.rotation.x = PI * 0.5
			color = Color(1.0, 0.82, 0.22)
		"xp":
			var b := SphereMesh.new()
			b.radius = 0.19; b.height = 0.38
			_mesh.mesh = b
			color = Color(0.45, 0.96, 0.72)
		"heart":
			var h := BoxMesh.new()
			h.size = Vector3(0.32, 0.32, 0.24)
			_mesh.mesh = h
			_mesh.rotation.z = PI * 0.25
			color = Color(1.0, 0.32, 0.42)
		"mana":
			var m := PrismMesh.new()
			m.size = Vector3(0.28, 0.38, 0.28)
			_mesh.mesh = m
			color = Color(0.35, 0.76, 1.0)
		"potion":
			var p := CapsuleMesh.new()
			p.radius = 0.18; p.height = 0.48
			_mesh.mesh = p
			color = Color(1.0, 0.48, 0.58)
	_mesh.material_override = ProceduralTextures.get_emissive_material(color, 1.6)
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if _collected:
		return
	age += delta
	_mesh.rotation.y += 3.6 * delta
	if age > 14.0:
		queue_free()
		return

	# Gravity + subtle ground stop using raycast
	var space := get_world_3d().direct_space_state
	velocity.y -= 18.0 * delta
	var next_pos := global_position + velocity * delta
	if velocity.y < 0.0:
		var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.1, 0), next_pos - Vector3(0, 0.26, 0), 1)
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			next_pos.y = float((hit["position"] as Vector3).y) + 0.28
			velocity.y = -velocity.y * 0.35 if absf(velocity.y) > 2.2 else 0.0
			velocity.x *= 0.65
	global_position = Vector3(next_pos.x, next_pos.y, 0.0)

	# Gentle magnetic pull toward player when close
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		var p := players[0] as Node3D
		var target := p.global_position + Vector3(0, 0.9, 0)
		var d := global_position.distance_to(target)
		if d < 2.9 and age > 0.22:
			global_position = global_position.lerp(target, delta * 9.5)


func _on_body_entered(body: Node3D) -> void:
	if _collected or not body.is_in_group("player"):
		return
	_collected = true
	match kind:
		"coin":
			GameState.add_coins(value)
			AudioManager.play_sfx("pickup_coin")
		"xp":
			GameState.add_xp(value)
			AudioManager.play_sfx("pickup_xp")
		"heart":
			GameState.heal(float(value))
			AudioManager.play_sfx("pickup_heart")
		"mana":
			GameState.set_mana(GameState.mana + float(value))
			AudioManager.play_sfx("pickup_mana")
		"potion":
			GameState.potions = mini(5, GameState.potions + 1)
			GameState.stats_changed.emit()
			AudioManager.play_sfx("pickup_heart")
			GameState.notify("+1 Sun Elixir", Color(1.0, 0.52, 0.6))
	queue_free()
