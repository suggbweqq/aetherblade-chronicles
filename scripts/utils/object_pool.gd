class_name ObjectPool
extends Node
## Lightweight reusable Node3D pool to avoid GC spikes during mobile combat.

var _factory: Callable
var _parent: Node
var _free: Array[Node3D] = []
var _active: Array[Node3D] = []
var _max_size: int = 48


func configure(parent: Node, factory: Callable, prewarm: int = 0, max_size: int = 48) -> void:
	_parent = parent
	_factory = factory
	_max_size = max_size
	for i in range(prewarm):
		var obj := _create_one()
		if obj != null:
			_deactivate(obj)
			_free.append(obj)


func _create_one() -> Node3D:
	if not _factory.is_valid():
		return null
	var node: Node3D = _factory.call()
	if node != null and _parent != null and node.get_parent() == null:
		_parent.add_child(node)
	return node


func acquire() -> Node3D:
	var obj: Node3D = null
	while not _free.is_empty() and obj == null:
		var cand: Node3D = _free.pop_back()
		if is_instance_valid(cand):
			obj = cand
	if obj == null:
		obj = _create_one()
	if obj != null:
		obj.visible = true
		obj.set_process(true)
		obj.set_physics_process(true)
		_active.append(obj)
	return obj


func release(obj: Node3D) -> void:
	if not is_instance_valid(obj):
		return
	_active.erase(obj)
	_deactivate(obj)
	if _free.size() < _max_size:
		_free.append(obj)
	else:
		obj.queue_free()


func release_all() -> void:
	var copy := _active.duplicate()
	for obj in copy:
		release(obj)


func _deactivate(obj: Node3D) -> void:
	obj.visible = false
	obj.set_process(false)
	obj.set_physics_process(false)
	obj.position = Vector3(0.0, -500.0, 0.0)


func active_count() -> int:
	return _active.size()


func free_count() -> int:
	return _free.size()
