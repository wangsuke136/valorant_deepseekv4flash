extends Node3D

const WEAPON_KEYS := ["classic", "sheriff", "vandal", "operator"]

var player: CharacterBody3D
var camera: Camera3D
var weapons_data := {}
var states := {}
var current := "vandal"
var fire_held := false
var heat := 0.0
var recoil_cur := 0.0
var bolt_timer := 0.0
var fire_lock := 0.0
var reloading := false
var reload_timer := 0.0
var ads := false
var ads_target := false
var ads_blend := 0.0
var viewmodel: Node3D
var gun_parts: Array[Node3D] = []
var muzzle_light: OmniLight3D
var flash_quad: MeshInstance3D
var flash_time := 0.0
var bob_time := 0.0
var recoil_visual := 0.0
var blades_active := false
var blades_count := 0
var camera_pitch_offset := 0.0
var fire_rate_mult := 1.0
var reload_mult := 1.0
var switch_mult := 1.0
var muzzle_node: Node3D
var hit_decal_group: Node3D
var last_fire_ms := 0

func _ready() -> void:
	weapons_data = preload("res://data/weapons.gd").WEAPONS
	for key in WEAPON_KEYS:
		var cfg: Dictionary = weapons_data[key]
		states[key] = {
			"mag": cfg.mag,
			"reserve": cfg.reserve,
			"fire_timer": 0.0,
		}
	states["blades"] = {"mag": 0, "reserve": 0, "fire_timer": 0.0}
	_build_viewmodel()

func _build_viewmodel() -> void:
	viewmodel = Node3D.new()
	viewmodel.name = "Viewmodel"
	add_child(viewmodel)
	var base := StandardMaterial3D.new()
	base.albedo_color = Color(0.25, 0.26, 0.3)
	base.roughness = 0.6
	for key in WEAPON_KEYS:
		var cfg: Dictionary = weapons_data[key]
		var mat := StandardMaterial3D.new()
		mat.albedo_color = cfg.color
		mat.roughness = 0.5
		var node := Node3D.new()
		node.name = key
		_build_gun_shape(node, key, mat, base)
		node.visible = false
		viewmodel.add_child(node)
		gun_parts.append(node)
	var blade_mat := StandardMaterial3D.new()
	blade_mat.albedo_color = Color(0.8, 0.9, 1.0)
	blade_mat.metallic = 0.8
	var blades_node := Node3D.new()
	blades_node.name = "blades"
	var blade_box := BoxMesh.new()
	blade_box.size = Vector3(0.03, 0.04, 0.26)
	blade_box.material = blade_mat
	var blade_mi := MeshInstance3D.new()
	blade_mi.mesh = blade_box
	blades_node.add_child(blade_mi)
	var grip := StandardMaterial3D.new()
	grip.albedo_color = Color(0.2, 0.4, 0.8)
	var grip_box := BoxMesh.new()
	grip_box.size = Vector3(0.04, 0.05, 0.1)
	grip_box.material = grip
	var grip_mi := MeshInstance3D.new()
	grip_mi.mesh = grip_box
	grip_mi.position = Vector3(0, -0.03, 0.1)
	blades_node.add_child(grip_mi)
	blades_node.visible = false
	viewmodel.add_child(blades_node)
	gun_parts.append(blades_node)
	muzzle_node = Node3D.new()
	muzzle_node.name = "Muzzle"
	viewmodel.add_child(muzzle_node)
	muzzle_light = OmniLight3D.new()
	muzzle_light.light_color = Color(1.0, 0.85, 0.4)
	muzzle_light.light_energy = 0.0
	muzzle_light.omni_range = 8.0
	viewmodel.add_child(muzzle_light)
	var flash_mat := StandardMaterial3D.new()
	flash_mat.albedo_color = Color(1.0, 0.9, 0.5)
	flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flash_mat.emission_enabled = true
	flash_mat.emission = Color(1.0, 0.8, 0.3)
	flash_mat.emission_energy_multiplier = 4.0
	var flash_mesh := QuadMesh.new()
	flash_mesh.size = Vector2(0.16, 0.16)
	flash_mesh.material = flash_mat
	flash_quad = MeshInstance3D.new()
	flash_quad.mesh = flash_mesh
	flash_quad.visible = false
	viewmodel.add_child(flash_quad)
	hit_decal_group = Node3D.new()
	hit_decal_group.name = "HitDecals"
	get_tree().current_scene.call_deferred("add_child", hit_decal_group)

func _build_gun_shape(node: Node3D, key: String, mat: Material, base: Material) -> void:
	var body := BoxMesh.new()
	var body_size := Vector3.ZERO
	var mag_box := BoxMesh.new()
	var muzzle_cyl := CylinderMesh.new()
	match key:
		"classic":
			body_size = Vector3(0.055, 0.1, 0.3)
			mag_box.size = Vector3(0.045, 0.12, 0.08)
		"sheriff":
			body_size = Vector3(0.06, 0.12, 0.36)
			mag_box.size = Vector3(0.04, 0.1, 0.06)
		"vandal":
			body_size = Vector3(0.06, 0.11, 0.58)
			mag_box.size = Vector3(0.05, 0.18, 0.1)
			muzzle_cyl.top_radius = 0.03
			muzzle_cyl.bottom_radius = 0.03
			muzzle_cyl.height = 0.15
		"operator":
			body_size = Vector3(0.065, 0.12, 0.95)
			mag_box.size = Vector3(0.05, 0.14, 0.08)
			muzzle_cyl.top_radius = 0.04
			muzzle_cyl.bottom_radius = 0.04
			muzzle_cyl.height = 0.2
	body.size = body_size
	body.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = body
	mi.position = Vector3(0, 0, -body_size.z * 0.45)
	node.add_child(mi)
	if key != "operator":
		mag_box.material = base
		var mi2 := MeshInstance3D.new()
		mi2.mesh = mag_box
		mi2.position = Vector3(0, -body_size.y * 0.55 - 0.06, -body_size.z * 0.3)
		node.add_child(mi2)
	if key in ["vandal", "operator"]:
		var barrel := CylinderMesh.new()
		barrel.top_radius = 0.022
		barrel.bottom_radius = 0.022
		barrel.height = body_size.z * 0.45
		barrel.material = base
		var bmi := MeshInstance3D.new()
		bmi.mesh = barrel
		bmi.position = Vector3(0, 0, -body_size.z * 0.75)
		node.add_child(bmi)
		var stock := BoxMesh.new()
		stock.size = Vector3(0.05, 0.09, body_size.z * 0.2)
		stock.material = base
		var smi := MeshInstance3D.new()
		smi.mesh = stock
		smi.position = Vector3(0, -0.03, body_size.z * 0.4)
		node.add_child(smi)
	if key == "operator":
		var scope := CylinderMesh.new()
		scope.top_radius = 0.035
		scope.bottom_radius = 0.035
		scope.height = 0.24
		scope.material = base
		var sc := MeshInstance3D.new()
		sc.mesh = scope
		sc.position = Vector3(0, 0.12, -body_size.z * 0.25)
		node.add_child(sc)
	var accent := StandardMaterial3D.new()
	accent.albedo_color = Color(0.1, 0.7, 0.9)
	accent.roughness = 0.3
	var stripe := BoxMesh.new()
	stripe.size = Vector3(body_size.x + 0.004, 0.02, body_size.z * 0.25)
	stripe.material = accent
	var st := MeshInstance3D.new()
	st.mesh = stripe
	st.position = Vector3(0, body_size.y * 0.45, 0)
	node.add_child(st)
	var grip_box := BoxMesh.new()
	grip_box.size = Vector3(0.04, 0.14, 0.07)
	grip_box.material = base
	var gmi := MeshInstance3D.new()
	gmi.mesh = grip_box
	gmi.position = Vector3(0, -0.08, body_size.z * 0.35)
	node.add_child(gmi)

func set_player(p: CharacterBody3D, cam: Camera3D) -> void:
	player = p
	camera = cam
	viewmodel.position = Vector3(0.34, -0.27, -0.55)

func reset_round() -> void:
	for key in WEAPON_KEYS:
		var cfg: Dictionary = weapons_data[key]
		states[key] = {"mag": cfg.mag, "reserve": cfg.reserve, "fire_timer": 0.0}
	states["blades"] = {"mag": 0, "reserve": 0, "fire_timer": 0.0}
	blades_active = false
	blades_count = 0
	reloading = false
	ads = false
	ads_target = false
	ads_blend = 0.0
	heat = 0.0
	recoil_cur = 0.0
	bolt_timer = 0.0
	fire_lock = 0.0
	reload_timer = 0.0
	select(0)
	var idx := WEAPON_KEYS.find(Settings.selected_weapon)
	select(idx if idx >= 0 else 0)

func select(index: int) -> void:
	if blades_active:
		return
	if index >= 0 and index < WEAPON_KEYS.size() and WEAPON_KEYS[index] == current:
		return
	current = WEAPON_KEYS[clampi(index, 0, 3)]
	reloading = false
	ads_target = false
	fire_lock = maxf(fire_lock, 0.28 / maxf(switch_mult, 0.1))
	_emit_ammo()

func enter_blades(count: int) -> void:
	blades_active = true
	blades_count = count
	current = "blades"
	reloading = false
	ads_target = false
	_emit_ammo()

func exit_blades() -> void:
	blades_active = false
	current = "vandal"
	_emit_ammo()

func add_blade() -> void:
	blades_count = minf(5, blades_count + 1)
	_emit_ammo()

func blades_remaining() -> int:
	return blades_count

func _cfg() -> Dictionary:
	return weapons_data[current] if current in weapons_data else weapons_data["vandal"]

func current_cfg() -> Dictionary:
	return _cfg()

func mag() -> int:
	return states[current]["mag"]

func reserve() -> int:
	return states[current]["reserve"]

func _emit_ammo() -> void:
	var name_label: String = "BLADES" if blades_active else weapons_data[current]["short"]
	Bus.ammo_changed.emit(name_label, mag(), reserve(), reloading)

func horizontal_speed() -> float:
	if player == null:
		return 0.0
	var v := player.velocity
	return Vector2(v.x, v.z).length()

func _process(delta: float) -> void:
	for key in states:
		if states[key]["fire_timer"] > 0.0:
			states[key]["fire_timer"] = maxf(0.0, states[key]["fire_timer"] - delta)
	if bolt_timer > 0.0:
		bolt_timer -= delta
		if bolt_timer <= 0.0:
			AudioFX.bolt()
	if fire_lock > 0.0:
		fire_lock -= delta
	if reloading:
		reload_timer -= delta * reload_mult
		if reload_timer <= 0.0:
			_finish_reload()
	heat = maxf(0.0, heat - 3.2 * delta)
	var cfg_now: Dictionary = _cfg()
	recoil_cur = maxf(0.0, recoil_cur - delta * cfg_now["recoil_recover"])
	ads_blend = move_toward(ads_blend, 1.0 if ads_target else 0.0, delta * 6.0)
	ads = ads_blend > 0.5
	_update_camera_effects(delta)
	_update_viewmodel(delta)
	if flash_time > 0.0:
		flash_time -= delta
		if flash_time <= 0.0:
			muzzle_light.light_energy = 0.0
			flash_quad.visible = false
	bob_time += delta

func _update_camera_effects(delta: float) -> void:
	if camera == null:
		return
	var cfg: Dictionary = _cfg()
	if ads_target and current in ["vandal", "operator"]:
		var target_fov: float = 75.0 * cfg["ads_zoom"]
		camera.fov = lerpf(75.0, target_fov, ads_blend)
	else:
		camera.fov = 75.0
	camera_pitch_offset = lerpf(camera_pitch_offset, 0.0, delta * 8.0)

func _update_viewmodel(delta: float) -> void:
	if viewmodel == null:
		return
	var cfg: Dictionary = _cfg()
	var rest_pos := Vector3(0.34, -0.27, -0.55)
	var rest_rot := Vector3.ZERO
	if ads and current in ["vandal", "operator"]:
		rest_pos = Vector3(0.0, -0.18, -0.45)
	var bob_speed := horizontal_speed()
	var bob_amp := 0.012 if player != null and player.is_on_floor() else 0.0
	var bob := Vector3(sin(bob_time * 9.0) * bob_amp, -absf(cos(bob_time * 9.0)) * bob_amp, 0.0)
	if ads and current in ["vandal", "operator"]:
		bob = Vector3.ZERO
	viewmodel.position = rest_pos + bob
	viewmodel.position.z += recoil_visual
	viewmodel.rotation = rest_rot
	viewmodel.rotation.x += recoil_visual * 0.4
	viewmodel.rotation.z += 0.02 if not ads else 0.0
	recoil_visual = lerpf(recoil_visual, 0.0, delta * 10.0)
	var muzzle_offset := Vector3(0, 0.02, -1.2 if current == "operator" else -0.7)
	if current == "blades":
		muzzle_offset = Vector3(0.1, -0.02, -0.3)
	muzzle_node.position = muzzle_offset
	flash_quad.position = muzzle_offset
	muzzle_light.position = muzzle_offset
	for node in gun_parts:
		node.visible = node.name == current

func try_fire(held: bool) -> void:
	if player == null:
		return
	if player.dead or fire_lock > 0.0 or player.disarm_state or player.dismiss_state or player.dash_active or player.dash_afterlock > 0.0:
		return
	var cfg: Dictionary = weapons_data[current] if not blades_active else weapons_data["vandal"]
	if reloading:
		return
	if blades_active:
		if held and states["blades"]["fire_timer"] <= 0.0:
			_throw_blade(false)
		return
	if current == "operator" and not ads:
		Bus.effect_message.emit("Scope required", Color(1, 1, 1))
		return
	var st: Dictionary = states[current]
	if st["mag"] <= 0:
		if not fire_held:
			AudioFX.empty()
		return
	var fire_mode: String = cfg["fire_mode"]
	if fire_mode == "semi" and not held:
		return
	if st["fire_timer"] > 0.0:
		return
	if bolt_timer > 0.0:
		return
	fire_held = held
	_fire_shot()
	st["fire_timer"] = cfg["fire_interval"] * (1.0 / fire_rate_mult)

func _fire_shot() -> void:
	var cfg: Dictionary = weapons_data[current]
	var st: Dictionary = states[current]
	st["mag"] -= 1
	last_fire_ms = Time.get_ticks_msec()
	_fire_ray(cfg, 1.0, 1)
	_fire_feedback()
	heat = minf(heat + cfg["fire_spread_add"] * 12.0, cfg["max_spread"] - cfg["base_spread"])
	recoil_cur = minf(recoil_cur + cfg["recoil_pitch"], 0.12)
	recoil_visual += 0.02 + cfg["recoil_kick"] * 0.015
	if current == "operator":
		bolt_timer = 1.35
	if st["mag"] <= 0:
		AudioFX.empty()
	_emit_ammo()

func _fire_ray(cfg: Dictionary, dmg_mult: float, ray_count: int, spread_mult: float = 1.0) -> void:
	if camera == null:
		return
	for i in ray_count:
		var spread := _compute_spread(cfg, spread_mult)
		var b := camera.global_transform.basis
		var fwd := -b.z
		var right := b.x
		var up := b.y
		var a := randf() * TAU
		var r := spread * sqrt(randf())
		var dir := (fwd + (right * cos(a) + up * sin(a)) * r).normalized()
		var from := camera.global_position
		var to := from + dir * 300.0
		var query := PhysicsRayQueryParameters3D.create(from, to, 1 | 2)
		query.collide_with_areas = true
		if player != null:
			query.exclude = [player.get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty():
			_spawn_tracer(from, from + dir * 200.0)
			continue
		var pos: Vector3 = hit.position
		var collider = hit.collider
		_spawn_tracer(from, pos)
		_spawn_impact(pos, collider)
		if collider != null and collider.has_method("take_hit"):
			collider.take_hit(dmg_mult, pos)

func _compute_spread(cfg: Dictionary, mult: float = 1.0) -> float:
	var spread: float = cfg["base_spread"] + heat * mult
	var speed := horizontal_speed()
	spread += (speed / 6.0) * cfg["move_penalty"]
	if player != null and not player.is_on_floor():
		spread += cfg["air_penalty"]
	if player != null and player.crouching:
		spread -= cfg["crouch_bonus"]
	if ads:
		spread *= cfg["ads_accuracy"]
	spread = minf(spread, cfg["max_spread"])
	Bus.crosshair_tick.emit(spread)
	return maxf(spread, 0.0001)

func alt_fire(held: bool) -> void:
	if player == null or player.dead or blades_active:
		return
	var cfg: Dictionary = weapons_data[current]
	var alt: String = cfg["alt_mode"]
	if alt == "ads" and current in ["vandal", "operator"]:
		ads_target = held and not reloading
	elif alt == "burst3" and held:
		var st: Dictionary = states[current]
		if st["mag"] >= 3 and st["fire_timer"] <= 0.0 and bolt_timer <= 0.0 and fire_lock <= 0.0:
			st["mag"] -= 3
			_fire_ray(cfg, 1.0, 3, 1.0)
			_fire_feedback()
			heat = minf(heat + cfg["fire_spread_add"] * 24.0, cfg["max_spread"] - cfg["base_spread"])
			recoil_cur = minf(recoil_cur + cfg["recoil_pitch"] * 1.4, 0.12)
			recoil_visual += 0.04
			st["fire_timer"] = 0.35
			_emit_ammo()
			if st["mag"] <= 0:
				AudioFX.empty()

func _fire_feedback() -> void:
	AudioFX.shot(current)
	flash_time = 0.05
	muzzle_light.light_energy = 3.0
	flash_quad.visible = true
	flash_quad.rotation.z = randf() * TAU
	camera_pitch_offset += 0.015

func _throw_blade(fan: bool) -> void:
	if blades_count <= 0:
		AudioFX.empty()
		return
	last_fire_ms = Time.get_ticks_msec()
	var n := 1 if not fan else blades_count
	for i in n:
		var blade := preload("res://scripts/world/blade.gd").new()
		blade.owner_weapon = self
		get_tree().current_scene.add_child(blade)
		blade.launch(camera, i, n)
	if fan:
		blades_count = 0
	else:
		blades_count -= 1
	if blades_count <= 0:
		exit_blades()
	else:
		states["blades"]["mag"] = blades_count
	_emit_ammo()

func on_blade_kill() -> void:
	add_blade()

func start_reload() -> void:
	if player == null or player.dead or reloading or blades_active:
		return
	var cfg: Dictionary = weapons_data[current]
	var st: Dictionary = states[current]
	if st["mag"] >= cfg["mag"] or st["reserve"] <= 0:
		return
	reloading = true
	reload_timer = cfg["reload_time"]
	ads_target = false
	AudioFX.reload_click()
	_emit_ammo()

func _finish_reload() -> void:
	var cfg: Dictionary = weapons_data[current]
	var st: Dictionary = states[current]
	var need: int = cfg["mag"] - st["mag"]
	var take: int = mini(need, st["reserve"])
	st["mag"] += take
	st["reserve"] -= take
	reloading = false
	_emit_ammo()

func _spawn_tracer(from: Vector3, to: Vector3) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.85, 0.4)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.85, 0.4)
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.008
	mesh.bottom_radius = 0.008
	mesh.height = from.distance_to(to)
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = (from + to) * 0.5
	var root := get_tree().current_scene
	root.add_child(mi)
	var up_vec := Vector3.UP if absf((to - from).normalized().dot(Vector3.UP)) < 0.98 else Vector3.RIGHT
	mi.look_at(to, up_vec)
	var tw := create_tween()
	tw.tween_interval(0.05)
	tw.tween_property(mi, "transparency", 1.0, 0.1)
	tw.tween_callback(mi.queue_free)

func _spawn_impact(pos: Vector3, collider: Object) -> void:
	Fx.burst(pos, Color(1.0, 0.7, 0.2), 6, 3.5, 0.04, 0.4)
