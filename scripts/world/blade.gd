extends Area3D

var owner_weapon: Node3D
var velocity := Vector3.ZERO
var dead := false

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 2
	monitorable = true
	add_to_group("round_effect")
	build_visual()

func build_visual() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.85, 0.95, 1.0)
	mat.metallic = 0.7
	mat.roughness = 0.3
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.02
	mesh.bottom_radius = 0.02
	mesh.height = 0.3
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.rotation.x = PI / 2
	add_child(mi)
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.6, 0.9, 1.0)
	glow.light_energy = 1.5
	glow.omni_range = 4.0
	add_child(glow)

func launch(camera: Camera3D, idx: int, total: int) -> void:
	var b := camera.global_transform.basis
	var fwd := -b.z
	var up := b.y
	var right := b.x
	var dir := fwd
	if total > 1:
		var t := float(idx) / maxf(1.0, total - 1) - 0.5
		dir = (fwd + right * t * 0.9).normalized()
	else:
		dir = (fwd + (right * (randf() - 0.5) + up * (randf() - 0.5)) * 0.02).normalized()
	global_position = camera.global_position + dir * 0.5
	velocity = dir * 55.0

func _physics_process(delta: float) -> void:
	if dead:
		return
	velocity.y -= 12.0 * delta
	var from := global_position
	var to := global_position + velocity * delta
	var q := PhysicsRayQueryParameters3D.create(from, to, 1 | 2)
	q.collide_with_areas = true
	q.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		var collider = hit.collider
		var pos: Vector3 = hit.position
		if collider is Area3D and collider.has_meta("is_head") and collider.get_meta("is_head"):
			var enemy = collider.get_parent()
			if enemy != null and enemy.has_method("take_blade"):
				enemy.take_blade(true, pos, owner_weapon)
				_stick(pos)
				return
		elif collider != null and collider.has_method("take_blade"):
			collider.take_blade(false, pos, owner_weapon)
			_stick(pos)
			return
		else:
			_stick(pos)
			return
	global_position = to

func _stick(pos: Vector3) -> void:
	dead = true
	global_position = pos
	velocity = Vector3.ZERO
	rotation = Vector3(randf_range(0, PI), randf_range(0, PI), randf_range(0, PI))
	var tw := create_tween()
	tw.tween_interval(1.2)
	tw.tween_property(self, "scale", Vector3.ZERO, 0.3)
	tw.tween_callback(queue_free)
