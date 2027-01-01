class_name SideCamera25D
extends Camera3D
## 60 Hz normalized damped side-view 2.5D camera (matching RE CameraController::Update formula).

@export var follow_distance: float = 14.5
@export var vertical_offset: float = 2.0
@export var look_ahead_x: float = 2.4
@export var damping_xy: float = 0.88 # alpha = min(dt * 60 * (1 - 0.88), 1.0)

var target: Node3D = null
var bounds_min: Vector2 = Vector2(-20.0, -4.0)
var bounds_max: Vector2 = Vector2(80.0, 20.0)

var _rumble_intensity: float = 0.0
var _rumble_timer: float = 0.0
var _look_offset: float = 0.0
var _focus_override: bool = false
var _focus_point: Vector3 = Vector3.ZERO


func _ready() -> void:
	fov = 44.0
	near = 0.5
	far = 180.0
	current = true


func set_bounds(min_b: Vector2, max_b: Vector2) -> void:
	bounds_min = min_b
	bounds_max = max_b


func focus_at(point: Vector3) -> void:
	_focus_override = true
	_focus_point = point


func reset_focus() -> void:
	_focus_override = false


func snap_to_target() -> void:
	if target == null:
		return
	var p := _desired_position(target)
	global_position = p
	look_at(Vector3(p.x, p.y - 0.5, 0.0), Vector3.UP)


func rumble(intensity: float = 0.25, duration: float = 0.16) -> void:
	_rumble_intensity = maxf(_rumble_intensity, intensity)
	_rumble_timer = maxf(_rumble_timer, duration)


func _desired_position(t: Node3D) -> Vector3:
	var tx := _focus_point.x if _focus_override else (t.global_position.x + _look_offset)
	var ty := (_focus_point.y + 1.0) if _focus_override else (t.global_position.y + vertical_offset)
	tx = clampf(tx, bounds_min.x, bounds_max.x)
	ty = clampf(ty, bounds_min.y, bounds_max.y)
	return Vector3(tx, ty, follow_distance)


func _process(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	var facing := 1.0
	if "facing" in target:
		facing = float(target.get("facing"))
	_look_offset = lerpf(_look_offset, facing * look_ahead_x, minf(1.0, delta * 4.5))
	var desired := _desired_position(target)
	# RE-exact 60 Hz normalized damping formula
	var alpha := minf(delta * 60.0 * (1.0 - damping_xy), 1.0)
	global_position += (desired - global_position) * alpha

	var shake := Vector3.ZERO
	if _rumble_timer > 0.0:
		_rumble_timer -= delta
		shake = Vector3(
			randf_range(-_rumble_intensity, _rumble_intensity),
			randf_range(-_rumble_intensity, _rumble_intensity),
			0.0
		)
		if _rumble_timer <= 0.0:
			_rumble_intensity = 0.0

	global_position += shake
	rotation = Vector3(-0.04, 0.0, 0.0)
