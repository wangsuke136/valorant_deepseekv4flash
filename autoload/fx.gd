extends Node

func burst(pos: Vector3, color: Color, amount: int = 8, speed: float = 4.0, size: float = 0.06, life: float = 0.55) -> void:
	var root := get_tree().current_scene
	if root == null:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 3.0
	for i in amount:
		var box := BoxMesh.new()
		var s := size * randf_range(0.5, 1.3)
		box.size = Vector3(s, s, s)
		box.material = mat
		var mi := MeshInstance3D.new()
		mi.mesh = box
		mi.position = pos
		root.add_child(mi)
		var dir := Vector3(randf_range(-1, 1), randf_range(-0.3, 1.0), randf_range(-1, 1)).normalized() * speed
		var tw := mi.create_tween()
		tw.set_parallel(true)
		tw.tween_property(mi, "position", pos + dir * randf_range(0.6, 1.6), life)
		tw.tween_property(mi, "scale", Vector3.ZERO, life).set_delay(life * 0.5)
		tw.chain().tween_callback(mi.queue_free)

func ring(pos: Vector3, color: Color, radius: float, thickness: float = 0.15, life: float = 0.4) -> void:
	var root := get_tree().current_scene
	if root == null:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 3.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = radius - thickness
	ring_mesh.outer_radius = radius + thickness
	ring_mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = ring_mesh
	mi.position = pos
	mi.rotation = Vector3(PI / 2, 0, 0)
	root.add_child(mi)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3.ONE * 2.2, life)
	tw.parallel().tween_property(mi, "transparency", 1.0, life)
	tw.chain().tween_callback(mi.queue_free)

func flash_sphere(pos: Vector3, color: Color, start_radius: float, end_scale: float, life: float = 0.35) -> void:
	var root := get_tree().current_scene
	if root == null:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 4.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var sphere := SphereMesh.new()
	sphere.radius = start_radius
	sphere.height = start_radius * 2.0
	sphere.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = sphere
	mi.position = pos
	root.add_child(mi)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3.ONE * end_scale, life)
	tw.parallel().tween_property(mi, "transparency", 1.0, life)
	tw.chain().tween_callback(mi.queue_free)
