extends Node3D

var planted := false
var plant_site := ""
var timer := 45.0
var match_ref
var model: Node3D
var light: OmniLight3D
var beep_interval := 1.0
var beep_timer := 0.0
var exploded := false
var carrier_ref: Node3D

func _ready() -> void:
	add_to_group("round_effect")
	_build_model()

func _build_model() -> void:
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.9, 0.2, 0.1)
	body_mat.emission_enabled = true
	body_mat.emission = Color(0.9, 0.15, 0.05)
	body_mat.emission_energy_multiplier = 1.5
	body_mat.roughness = 0.4
	var body := BoxMesh.new()
	body.size = Vector3(0.25, 0.14, 0.25)
	body.material = body_mat
	model = MeshInstance3D.new()
	model.mesh = body
	model.position = Vector3(0, 0.07, 0)
	add_child(model)
	var plate_mat := StandardMaterial3D.new()
	plate_mat.albedo_color = Color(0.2, 0.2, 0.25)
	plate_mat.roughness = 0.3
	var plate := BoxMesh.new()
	plate.size = Vector3(0.1, 0.03, 0.1)
	plate.material = plate_mat
	var pmi := MeshInstance3D.new()
	pmi.mesh = plate
	pmi.position = Vector3(0, 0.16, 0)
	add_child(pmi)
	light = OmniLight3D.new()
	light.light_color = Color(1.0, 0.3, 0.1)
	light.light_energy = 0.0
	light.omni_range = 6.0
	add_child(light)
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.4, 0.4, 0.4)
	col.shape = box
	col.disabled = true
	add_child(col)

func reset_round(carrier: Node3D) -> void:
	planted = false
	exploded = false
	timer = 45.0
	plant_site = ""
	beep_interval = 1.0
	beep_timer = 0.0
	carrier_ref = carrier
	light.light_energy = 0.0
	visible = true

func _process(delta: float) -> void:
	if carrier_ref != null and is_instance_valid(carrier_ref) and not planted:
		global_position = carrier_ref.global_position + Vector3(0, 1.1, 0)
		visible = true
		return
	if not planted:
		return
	timer -= delta
	beep_timer -= delta
	if beep_timer <= 0.0:
		beep_timer = beep_interval
		AudioFX.spike_beep(clampf((45.0 - timer) / 45.0, 0.0, 1.0))
	if timer < 10.0:
		beep_interval = 0.3
	if timer < 3.0:
		beep_interval = 0.12
	if timer <= 0.0 and not exploded:
		explode()
	if exploded:
		return
	var flash := (sin(Time.get_ticks_msec() * 0.02) + 1.0) * 0.5
	light.light_energy = 0.6 + flash * 1.6
	model.rotation.y += delta * 2.0
	Bus.spike_changed.emit("planted", timer, 0.0, 0.0)

func plant_at(site: String, pos: Vector3) -> void:
	planted = true
	plant_site = site
	carrier_ref = null
	global_position = pos + Vector3(0, 0.05, 0)
	timer = 45.0
	model.rotation = Vector3.ZERO
	model.position = Vector3(0, 0.07, 0)
	AudioFX.plant_done()
	Bus.spike_changed.emit("planted", timer, 0.0, 0.0)

func set_defused() -> void:
	planted = false
	visible = false
	carrier_ref = null
	light.light_energy = 0.0
	AudioFX.defuse_done()
	Bus.spike_changed.emit("defused", -1.0, 0.0, 0.0)

func explode() -> void:
	exploded = true
	visible = false
	light.light_energy = 0.0
	AudioFX.explosion()
	if match_ref != null:
		match_ref.spike_exploded(self)

func destroy_visual() -> void:
	var flash := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.85, 0.4)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.85, 0.4)
	mat.emission_energy_multiplier = 5.0
	var sphere := SphereMesh.new()
	sphere.radius = 3.0
	sphere.height = 6.0
	sphere.material = mat
	flash.mesh = sphere
	flash.position = global_position
	var root := get_tree().current_scene
	root.add_child(flash)
	var tw := create_tween()
	tw.tween_property(flash, "scale", Vector3(6, 6, 6), 0.4)
	tw.tween_property(flash, "transparency", 1.0, 0.5)
	tw.tween_callback(flash.queue_free)
	Fx.burst(global_position, Color(1.0, 0.6, 0.2), 50, 10.0, 0.08, 1.0)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.8, 0.4)
	light.light_energy = 8.0
	light.omni_range = 40.0
	light.position = global_position
	root.add_child(light)
	var ltw := create_tween()
	ltw.tween_property(light, "light_energy", 0.0, 0.8)
	ltw.tween_callback(light.queue_free)
