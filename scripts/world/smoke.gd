extends Node3D

var life := 4.5
var fade := 0.0
var visual: Node3D
var area: Area3D

const RADIUS := 2.7

func _ready() -> void:
	add_to_group("round_effect")
	add_to_group("smokes")
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/smoke.gdshader")
	var sphere := SphereMesh.new()
	sphere.radius = RADIUS
	sphere.height = RADIUS * 2.0
	sphere.material = mat
	visual = MeshInstance3D.new()
	visual.mesh = sphere
	visual.position = Vector3(0, RADIUS * 0.75, 0)
	add_child(visual)
	var inner := SphereMesh.new()
	inner.radius = RADIUS * 0.6
	inner.height = RADIUS * 1.2
	var mat2 := mat.duplicate()
	inner.material = mat2
	var vis2 := MeshInstance3D.new()
	vis2.mesh = inner
	vis2.position = Vector3(0, RADIUS * 0.6, 0)
	add_child(vis2)
	area = Area3D.new()
	area.collision_layer = 3
	area.collision_mask = 0
	area.monitorable = false
	var shape := CollisionShape3D.new()
	var sphere_shape := SphereShape3D.new()
	sphere_shape.radius = RADIUS * 0.9
	shape.shape = sphere_shape
	area.add_child(shape)
	area.position = Vector3(0, RADIUS * 0.6, 0)
	add_child(area)
	AudioFX.smoke_sound()
	scale = Vector3.ZERO
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3.ONE, 0.35)

func _process(delta: float) -> void:
	life -= delta
	if life < 1.0:
		fade += delta / 1.0
		var s := 1.0 - fade
		scale = Vector3.ONE * maxf(s, 0.0)
	if life <= 0.0:
		queue_free()

func contains_point(p: Vector3) -> bool:
	return global_position.distance_to(p) < RADIUS
