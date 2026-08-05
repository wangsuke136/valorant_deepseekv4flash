extends Node3D

var direction := Vector3.ZERO
var speed := 0.0
var velocity := Vector3.ZERO

func _ready() -> void:
	add_to_group("round_effect")
	velocity = direction * speed
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.75, 0.85, 0.95)
	mat.roughness = 0.7
	var sphere := SphereMesh.new()
	sphere.radius = 0.09
	sphere.height = 0.18
	sphere.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = sphere
	add_child(mi)

func _physics_process(delta: float) -> void:
	velocity.y -= 9.0 * delta
	var from := global_position
	var to := global_position + velocity * delta
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		var smoke := preload("res://scripts/world/smoke.gd").new()
		get_tree().current_scene.add_child(smoke)
		smoke.global_position = hit.position + Vector3(0, 0.2, 0)
		queue_free()
		return
	global_position = to
