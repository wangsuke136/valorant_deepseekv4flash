extends Node3D

var life := 5.0
var bob := 0.0
var consumed := false
var spin: MeshInstance3D
var light: OmniLight3D

func _ready() -> void:
	add_to_group("round_effect")
	add_to_group("soul_orbs")
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.75, 0.3, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.75, 0.3, 1.0)
	mat.emission_energy_multiplier = 2.5
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.2
	var sphere := SphereMesh.new()
	sphere.radius = 0.2
	sphere.height = 0.4
	sphere.material = mat
	spin = MeshInstance3D.new()
	spin.mesh = sphere
	add_child(spin)
	light = OmniLight3D.new()
	light.light_color = Color(0.75, 0.3, 1.0)
	light.light_energy = 2.0
	light.omni_range = 3.5
	add_child(light)
	global_position = global_position + Vector3(0, 0.7, 0)
	var tw := create_tween()
	tw.tween_property(spin, "scale", Vector3(1.3, 1.3, 1.3), 0.4)

func _process(delta: float) -> void:
	if consumed:
		return
	life -= delta
	bob += delta
	spin.rotation.y += delta * 3.0
	position.y = 0.7 + sin(bob * 2.5) * 0.12
	if life <= 0.0:
		queue_free()

func consume() -> bool:
	if consumed:
		return false
	consumed = true
	Fx.burst(global_position, Color(0.75, 0.3, 1.0), 10, 3.0, 0.05, 0.45)
	queue_free()
	return true
