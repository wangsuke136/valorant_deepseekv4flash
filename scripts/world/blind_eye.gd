extends Area3D

var blind_radius := 9.0
var blind_duration := 2.8
var state := "flying"
var velocity := Vector3.ZERO
var health := 30
var match_ref
var bursted := false
var timer := 0.0
var main_visual: MeshInstance3D
var is_head := false

func _ready() -> void:
	add_to_group("round_effect")
	add_to_group("blind_eyes")
	set_meta("is_blind_eye", true)
	collision_layer = 2
	collision_mask = 0
	monitorable = false
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.2, 0.85)
	mat.emission_enabled = true
	mat.emission = Color(0.55, 0.2, 0.85)
	mat.emission_energy_multiplier = 2.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.2
	var sphere := SphereMesh.new()
	sphere.radius = 0.18
	sphere.height = 0.36
	sphere.material = mat
	main_visual = MeshInstance3D.new()
	main_visual.mesh = sphere
	add_child(main_visual)
	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color(0.15, 0.05, 0.3)
	var pupil := SphereMesh.new()
	pupil.radius = 0.07
	pupil.height = 0.14
	pupil.material = eye_mat
	var pmi := MeshInstance3D.new()
	pmi.mesh = pupil
	pmi.position = Vector3(0, 0, -0.14)
	main_visual.add_child(pmi)
	var light := OmniLight3D.new()
	light.light_color = Color(0.6, 0.25, 1.0)
	light.light_energy = 2.5
	light.omni_range = 6.0
	add_child(light)
	var shape := CollisionShape3D.new()
	var sphere_shape := SphereShape3D.new()
	sphere_shape.radius = 0.3
	shape.shape = sphere_shape
	add_child(shape)

func take_hit(_is_head: bool, _pos: Vector3) -> void:
	destroy(true)

func launch(from: Vector3, dir: Vector3, m: Node3D) -> void:
	match_ref = m
	global_position = from + dir * 0.5
	velocity = dir * 18.0
	state = "flying"

func _physics_process(delta: float) -> void:
	if state == "flying":
		velocity.y -= 16.0 * delta
		var from := global_position
		var to := from + velocity * delta
		var q := PhysicsRayQueryParameters3D.create(from, to, 1)
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			global_position = hit.position + Vector3(0, 0.1, 0)
			velocity = Vector3.ZERO
			state = "hover"
			AudioFX.whoosh(0.2)
		else:
			global_position = to
	elif state == "hover":
		timer += delta
		main_visual.rotation.y += delta * 2.0
		main_visual.position.y = 1.35 + sin(timer * 3.0) * 0.1
		if timer > 1.0 and not bursted:
			_burst()
		if timer > 6.0:
			queue_free()

func _burst() -> void:
	bursted = true
	AudioFX.blind_sound()
	var flash := MeshInstance3D.new()
	var flash_mat := StandardMaterial3D.new()
	flash_mat.albedo_color = Color(0.7, 0.3, 1.0)
	flash_mat.emission_enabled = true
	flash_mat.emission = Color(0.7, 0.3, 1.0)
	flash_mat.emission_energy_multiplier = 3.0
	flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.material = flash_mat
	flash.mesh = sphere
	flash.position = global_position + Vector3(0, 1.35, 0)
	add_child(flash)
	var tw := create_tween()
	tw.tween_property(flash, "scale", Vector3(4, 4, 4), 0.25)
	tw.tween_callback(flash.queue_free)
	if match_ref != null and match_ref.has_method("get_enemies"):
		for enemy in match_ref.get_enemies():
			if not enemy.alive or enemy.is_player_team():
				continue
			if enemy.global_position.distance_to(global_position) > blind_radius:
				continue
			if not match_ref.line_of_sight_clear(global_position, enemy.get_eye_pos()):
				continue
			enemy.apply_blind(blind_duration)
	destroy(true)

func destroy(immediate: bool) -> void:
	if immediate:
		Fx.burst(global_position + Vector3(0, 1.0, 0), Color(0.7, 0.3, 1.0), 14, 4.0, 0.05, 0.4)
	queue_free()
