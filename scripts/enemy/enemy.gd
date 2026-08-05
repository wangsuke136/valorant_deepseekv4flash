extends CharacterBody3D

var id := 0
var match_ref
var is_defender := false
var weapon_key := "vandal"
var hp := 100
var alive := true
var state := "patrol"
var head_area: Area3D
var body_mesh: MeshInstance3D
var head_mesh: MeshInstance3D
var gun_mesh: MeshInstance3D
var hp_bar: Node3D
var hp_fg: MeshInstance3D
var blind := 0.0
var blind_vfx: Node3D
var last_known := Vector3.ZERO
var waypoints: Array = []
var wp_idx := 0
var wait_timer := 0.0
var fire_timer := 0.0
var burst_left := 0
var burst_pause := 0.0
var reload_timer := 0.0
var mag := 25
var reaction_timer := 0.0
var can_fire := false
var strafe_dir := 1
var strafe_timer := 0.0
var plant_timer := 0.0
var defuse_timer := 0.0
var goal := "patrol"
var goal_pos := Vector3.ZERO
var carrier := false
var sight_timer := 0.0
var seen_player := false
var dmg_flash := 0.0
var aim_target := Vector3.ZERO
var has_aim_target := false
var stuck_timer := 0.0
var last_pos := Vector3.ZERO
var death_timer := 0.0
var body_base_rotation := Vector3.ZERO
var combat_disabled := false
var cfg := {}
var eye_height := 1.55

var nav_path: PackedVector3Array = []
var nav_target := Vector3.ZERO
var nav_repath_timer := 0.0
var nav_has_target := false
var nav_map_rid := RID()

func _ready() -> void:
	_setup_body()

func set_nav_target(pos: Vector3) -> void:
	nav_target = pos
	nav_has_target = true
	nav_repath_timer = 0.0

func cancel_nav_target() -> void:
	nav_has_target = false
	nav_path = PackedVector3Array()

func _update_navigation(delta: float) -> void:
	if not nav_has_target:
		return
	if match_ref == null or match_ref.map == null or not is_instance_valid(match_ref.map.nav_region):
		return
	if not nav_map_rid.is_valid():
		var region: NavigationRegion3D = match_ref.map.nav_region
		nav_map_rid = NavigationServer3D.region_get_map(region.get_rid())
		if not nav_map_rid.is_valid():
			return
	nav_repath_timer -= delta
	if nav_repath_timer <= 0.0:
		nav_repath_timer = 0.25
		nav_path = NavigationServer3D.map_get_path(nav_map_rid, global_position, nav_target, true)
		if nav_path.is_empty():
			nav_path = PackedVector3Array([global_position])
			nav_has_target = false

func navigation_finished() -> bool:
	if not nav_has_target:
		return true
	if nav_path.size() <= 1:
		return global_position.distance_to(nav_target) < 1.5
	return false

func _get_path_direction() -> Vector3:
	if nav_path.size() <= 1:
		return Vector3.ZERO
	var best := nav_path[1]
	var best_dist := INF
	for i in range(1, nav_path.size()):
		var pt: Vector3 = nav_path[i]
		var d := global_position.distance_to(pt)
		if d < best_dist:
			best_dist = d
			best = pt
	if best_dist < 0.7:
		return Vector3.ZERO
	var dir := best - global_position
	dir.y = 0.0
	return dir.normalized()

func _setup_body() -> void:
	collision_layer = 1 | 2
	collision_mask = 1
	floor_snap_length = 0.25
	floor_max_angle = deg_to_rad(50.0)
	var col := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.7
	col.shape = capsule
	add_child(col)
	var team_color := Color(0.75, 0.3, 0.2) if not is_defender else Color(0.2, 0.45, 0.75)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = team_color
	mat.roughness = 0.7
	var body := CapsuleMesh.new()
	body.radius = 0.35
	body.height = 1.5
	body.material = mat
	body_mesh = MeshInstance3D.new()
	body_mesh.mesh = body
	body_mesh.position = Vector3(0, 0.8, 0)
	add_child(body_mesh)
	var head_mat := StandardMaterial3D.new()
	head_mat.albedo_color = Color(1.0, 0.8, 0.6)
	head_mat.roughness = 0.6
	var head := SphereMesh.new()
	head.radius = 0.22
	head.height = 0.44
	head.material = head_mat
	head_mesh = MeshInstance3D.new()
	head_mesh.mesh = head
	head_mesh.position = Vector3(0, 1.55, 0)
	add_child(head_mesh)
	head_area = Area3D.new()
	head_area.collision_layer = 2
	head_area.collision_mask = 0
	head_area.monitorable = false
	head_area.set_meta("is_head", true)
	var hcol := CollisionShape3D.new()
	var hshape := SphereShape3D.new()
	hshape.radius = 0.25
	hcol.shape = hshape
	head_area.add_child(hcol)
	add_child(head_area)
	var gun_mat := StandardMaterial3D.new()
	gun_mat.albedo_color = Color(0.3, 0.3, 0.35)
	var gun := BoxMesh.new()
	gun.size = Vector3(0.05, 0.09, 0.5)
	gun.material = gun_mat
	gun_mesh = MeshInstance3D.new()
	gun_mesh.mesh = gun
	gun_mesh.position = Vector3(0.25, 1.15, -0.35)
	add_child(gun_mesh)
	hp_bar = Node3D.new()
	hp_bar.position = Vector3(0, 2.05, 0)
	hp_bar.visible = false
	var bg_mat := StandardMaterial3D.new()
	bg_mat.albedo_color = Color(0.1, 0.1, 0.1)
	bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var bg := MeshInstance3D.new()
	var bgm := BoxMesh.new()
	bgm.size = Vector3(0.55, 0.07, 0.02)
	bgm.material = bg_mat
	bg.mesh = bgm
	hp_bar.add_child(bg)
	var fg_mat := StandardMaterial3D.new()
	fg_mat.albedo_color = Color(0.2, 1.0, 0.3)
	fg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hp_fg = MeshInstance3D.new()
	var fgm := BoxMesh.new()
	fgm.size = Vector3(0.5, 0.04, 0.03)
	fgm.material = fg_mat
	hp_fg.mesh = fgm
	hp_bar.add_child(hp_fg)
	add_child(hp_bar)

func setup(m: Node3D, bot_id: int, defender: bool, weapon: String, spawn: Vector3, wp: Array) -> void:
	match_ref = m
	id = bot_id
	is_defender = defender
	weapon_key = weapon
	cfg = preload("res://data/weapons.gd").WEAPONS[weapon]
	global_position = spawn
	waypoints = wp

func reset_round(spawn: Vector3) -> void:
	hp = 100
	alive = true
	state = "patrol"
	blind = 0.0
	wp_idx = 0
	wait_timer = 1.0
	fire_timer = 0.0
	burst_left = 0
	burst_pause = 0.0
	reload_timer = 0.0
	mag = cfg["mag"]
	reaction_timer = 0.0
	can_fire = false
	seen_player = false
	plant_timer = 0.0
	defuse_timer = 0.0
	carrier = false
	goal = "patrol"
	stuck_timer = 0.0
	death_timer = 0.0
	global_position = spawn
	velocity = Vector3.ZERO
	rotation = Vector3.ZERO
	body_base_rotation = Vector3.ZERO
	collision_layer = 1 | 2
	head_area.monitorable = true
	hp_bar.visible = false
	_clear_blind_vfx()
	body_mesh.visible = true
	head_mesh.visible = true
	gun_mesh.visible = true

func get_eye_pos() -> Vector3:
	return global_position + Vector3(0, eye_height, 0)

func is_player_team() -> bool:
	return is_defender

func set_goal(new_goal: String, pos: Vector3 = Vector3.ZERO) -> void:
	goal = new_goal
	goal_pos = pos
	if goal == "defend":
		state = "defend"
	elif goal == "defuse":
		state = "defuse_go"
	elif goal == "carrier":
		state = "carrier_go"
	elif goal == "escort":
		state = "escort"
	else:
		state = "patrol"

func set_carrier(v: bool) -> void:
	carrier = v

func apply_blind(dur: float) -> void:
	blind = maxf(blind, dur)
	_show_blind_vfx()

func take_hit(head: bool, pos: Vector3) -> void:
	if not alive:
		return
	var cfg_cur: Dictionary = match_ref.player.weapon_sys.current_cfg() if match_ref != null and match_ref.player != null and is_instance_valid(match_ref.player) else preload("res://data/weapons.gd").WEAPONS["vandal"]
	var dmg := float(cfg_cur["head_dmg"] if head else cfg_cur["body_dmg"])
	var killer: Node3D = match_ref.player
	_receive_damage(dmg, head, killer, pos)

func take_blade(head: bool, pos: Vector3, owner: Node3D) -> void:
	if not alive:
		return
	var dmg := 150.0 if head else 50.0
	_receive_damage(dmg, head, owner, pos)

func _receive_damage(dmg: float, head: bool, killer: Node3D, pos: Vector3) -> void:
	hp -= dmg
	dmg_flash = 1.0
	hp_bar.visible = true
	_update_hp_bar()
	if hp <= 0:
		die(killer, head)
		return
	blind = maxf(0.0, blind)
	_stop_plant_or_defuse()
	AudioFX.hitmarker(head)
	var target = match_ref.player if match_ref != null else null
	if killer == target and target != null:
		Bus.hit_marker.emit(head)
		if head:
			AudioFX.headshot_sound()

func _stop_plant_or_defuse() -> void:
	if state == "plant":
		state = "carrier_go"
		plant_timer = 0.0
		Bus.effect_message.emit("", Color(1, 1, 1))
	if state == "defuse":
		state = "defuse_go"
		defuse_timer = 0.0

func die(killer: Node3D, headshot: bool) -> void:
	if not alive:
		return
	alive = false
	state = "dead"
	collision_layer = 0
	head_area.monitorable = false
	hp_bar.visible = false
	var tw := create_tween()
	tw.tween_property(body_mesh, "rotation", Vector3(PI / 2, 0, 0), 0.35)
	tw.tween_property(head_mesh, "position", Vector3(0, 1.2, 0.15), 0.35)
	tw.tween_callback(_drop_gun)
	death_timer = 5.0
	if match_ref != null:
		match_ref.on_enemy_died(self, killer, headshot)

func _drop_gun() -> void:
	if is_instance_valid(gun_mesh):
		gun_mesh.position = Vector3(0.3, 0.1, 0.2)
		gun_mesh.rotation = Vector3(0, 0, PI / 2)

func _update_hp_bar() -> void:
	var ratio := clampf(hp / 100.0, 0.0, 1.0)
	var mat := hp_fg.mesh.surface_get_material(0) as StandardMaterial3D
	mat.albedo_color = Color(0.2, 1.0, 0.3) if ratio > 0.35 else Color(1.0, 0.25, 0.2)
	hp_fg.scale.x = ratio

func _show_blind_vfx() -> void:
	if blind_vfx != null:
		return
	blind_vfx = Node3D.new()
	var orb_mat := StandardMaterial3D.new()
	orb_mat.albedo_color = Color(0.7, 0.3, 1.0)
	orb_mat.emission_enabled = true
	orb_mat.emission = Color(0.7, 0.3, 1.0)
	orb_mat.emission_energy_multiplier = 3.0
	for k in 4:
		var orb := MeshInstance3D.new()
		var om := SphereMesh.new()
		om.radius = 0.07
		om.height = 0.14
		om.material = orb_mat
		orb.mesh = om
		var ang := k * PI / 2.0
		orb.position = Vector3(cos(ang) * 0.32, 1.7 + sin(ang * 2.0) * 0.08, sin(ang) * 0.32)
		blind_vfx.add_child(orb)
	var label := Label3D.new()
	label.text = "BLINDED"
	label.font_size = 60
	label.pixel_size = 0.006
	label.modulate = Color(0.8, 0.4, 1.0)
	label.outline_size = 12
	label.outline_modulate = Color(0, 0, 0, 0.8)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = Vector3(0, 2.3, 0)
	blind_vfx.add_child(label)
	add_child(blind_vfx)

func _clear_blind_vfx() -> void:
	if blind_vfx != null and is_instance_valid(blind_vfx):
		blind_vfx.queue_free()
	blind_vfx = null

func _physics_process(delta: float) -> void:
	if not alive:
		death_timer -= delta
		if death_timer <= 0.0:
			var tw := create_tween()
			tw.tween_property(self, "scale", Vector3.ZERO, 0.3)
		return
	if match_ref == null or match_ref.player == null or match_ref.phase != "live":
		return
	if blind > 0.0:
		blind -= delta
		if blind <= 0.0:
			_clear_blind_vfx()
	if dmg_flash > 0.0:
		dmg_flash -= delta * 2.0
		if dmg_flash <= 0.0:
			hp_bar.visible = false
	sight_timer -= delta
	if sight_timer <= 0.0:
		sight_timer = 0.12
		_perception_update()
	if reload_timer > 0.0:
		reload_timer -= delta
		if reload_timer <= 0.0:
			mag = cfg["mag"]
	match state:
		"patrol":
			_do_patrol(delta)
		"investigate":
			_do_investigate(delta)
		"escort":
			_do_escort(delta)
		"carrier_go":
			_do_carrier_go(delta)
		"plant":
			_do_plant(delta)
		"defend":
			_do_defend(delta)
		"defuse_go":
			_do_defuse_go(delta)
		"defuse":
			_do_defuse(delta)
	_update_combat(delta)
	_check_stuck(delta)
	_move_toward_path(delta)

func _perception_update() -> void:
	var player = match_ref.player
	if player == null or not is_instance_valid(player):
		return
	if player.dead:
		seen_player = false
		if state == "engage":
			state = "investigate" if goal == "patrol" else goal_state_from_goal()
		return
	var player_pos: Vector3 = player.global_position
	var to_player: Vector3 = player_pos - global_position
	var dist: float = to_player.length()
	var can_see := false
	if blind <= 0.0 and dist < 38.0:
		var fwd := -global_transform.basis.z
		var dot := fwd.normalized().dot(to_player.normalized())
		if dot > cos(deg_to_rad(62.0)) or (match_ref.player_fired_recently and dist < 14.0):
			if match_ref.line_of_sight_clear(get_eye_pos(), player.get_eye_pos()):
				can_see = true
	if can_see:
		seen_player = true
		last_known = player_pos
		if state != "engage":
			_enter_engage()
	elif seen_player:
		seen_player = false
		can_fire = false
		if state == "engage":
			state = "investigate"
	elif match_ref.player_fired_recently and dist < 16.0 and state != "engage":
		last_known = player_pos
		if state == "patrol":
			state = "investigate"

func goal_state_from_goal() -> String:
	match goal:
		"carrier":
			return "carrier_go"
		"defuse":
			return "defuse_go"
		"defend":
			return "defend"
		"escort":
			return "escort"
	return "patrol"

func _enter_engage() -> void:
	state = "engage"
	reaction_timer = randf_range(0.3, 0.8)
	can_fire = false
	burst_left = randi_range(2, 4)
	burst_pause = 0.0

func _do_patrol(delta: float) -> void:
	if waypoints.is_empty():
		return
	if wait_timer > 0.0:
		wait_timer -= delta
		return
	var target: Vector3 = waypoints[wp_idx % waypoints.size()]
	set_nav_target(target)
	if global_position.distance_to(target) < 1.5:
		wp_idx += 1
		wait_timer = randf_range(1.0, 3.0)

func _do_investigate(delta: float) -> void:
	set_nav_target(last_known)
	if global_position.distance_to(last_known) < 1.8:
		wait_timer += delta
		if wait_timer > 2.5:
			wait_timer = 0.0
			state = "patrol"

func _do_escort(delta: float) -> void:
	var target = match_ref.carrier_bot
	if target == null or not is_instance_valid(target) or not target.alive:
		state = "carrier_go"
		goal = "carrier"
		return
	var desired: Vector3 = target.global_position + Vector3(0, 0, 2.0)
	set_nav_target(desired)
	if global_position.distance_to(desired) < 4.0:
		wait_timer += delta
		if wait_timer > 0.5:
			wait_timer = 0.0
	else:
		wait_timer = 0.0

func _do_carrier_go(delta: float) -> void:
	if match_ref.spike.planted:
		state = "defend"
		return
	var site_pos: Vector3 = match_ref.site_pos(match_ref.attack_target)
	set_nav_target(site_pos)
	if global_position.distance_to(site_pos) < 3.2:
		state = "plant"
		plant_timer = 0.0

func _do_plant(delta: float) -> void:
	var site_pos: Vector3 = match_ref.site_pos(match_ref.attack_target)
	if global_position.distance_to(site_pos) > 4.0:
		state = "carrier_go"
		return
	if player_sees_me():
		plant_timer += delta * 0.6
	else:
		plant_timer += delta
	if plant_timer >= 3.0:
		match_ref.spike.planted_by_bot(self)
		state = "defend"
		return
	Bus.spike_changed.emit("planting", -1.0, plant_timer / 3.0, 0.0)

func _do_defend(delta: float) -> void:
	if match_ref.spike.planted:
		var spike_pos: Vector3 = match_ref.spike.global_position
		set_nav_target(spike_pos)
		if global_position.distance_to(spike_pos) > 12.0:
			return
		if strafe_timer <= 0.0:
			strafe_timer = randf_range(0.8, 1.8)
			strafe_dir = 1 if randf() > 0.5 else -1
	else:
		var site_pos: Vector3 = match_ref.site_pos(match_ref.attack_target)
		set_nav_target(site_pos)
		if global_position.distance_to(site_pos) < 4.0:
			if strafe_timer <= 0.0:
				strafe_timer = randf_range(0.8, 1.8)
				strafe_dir = 1 if randf() > 0.5 else -1

func _do_defuse_go(delta: float) -> void:
	if match_ref.spike == null or not match_ref.spike.planted:
		state = "patrol"
		return
	var spike_pos: Vector3 = match_ref.spike.global_position
	set_nav_target(spike_pos)
	if global_position.distance_to(spike_pos) < 3.5:
		var defusing = match_ref.get_defusing_bot()
		if defusing == null or defusing == self:
			state = "defuse"
			defuse_timer = 0.0
			match_ref.set_defusing_bot(self)
		else:
			if strafe_timer <= 0.0:
				strafe_timer = randf_range(0.8, 1.6)
				strafe_dir = 1 if randf() > 0.5 else -1

func _do_defuse(delta: float) -> void:
	var spike_pos: Vector3 = match_ref.spike.global_position
	if global_position.distance_to(spike_pos) > 4.0:
		state = "defuse_go"
		match_ref.set_defusing_bot(null)
		return
	defuse_timer += delta
	Bus.spike_changed.emit("defusing", -1.0, 0.0, defuse_timer / 4.0)
	if defuse_timer >= 4.0:
		match_ref.set_defusing_bot(null)
		match_ref.defuse_completed_by_bot(self)

func _update_combat(delta: float) -> void:
	var player = match_ref.player
	if player == null or not is_instance_valid(player):
		return
	if combat_disabled:
		return
	if state != "engage":
		_attack_blind_eye_check(delta)
		return
	if player.dead:
		state = goal_state_from_goal()
		return
	if blind > 0.0:
		_combat_blind(delta)
		return
	var target_pos: Vector3 = player.global_position + Vector3(0, 1.1, 0)
	aim_target = target_pos
	has_aim_target = true
	if not match_ref.line_of_sight_clear(get_eye_pos(), target_pos):
		state = "investigate"
		return
	if strafe_timer <= 0.0:
		strafe_timer = randf_range(0.7, 1.6)
		strafe_dir = 1 if randf() > 0.5 else -1
	_combat_move(delta)
	if reaction_timer > 0.0:
		reaction_timer -= delta
		if reaction_timer <= 0.0:
			can_fire = true
	if burst_pause > 0.0:
		burst_pause -= delta
		if burst_pause <= 0.0:
			burst_left = randi_range(2, 4)
	if can_fire and burst_left > 0 and fire_timer <= 0.0 and reload_timer <= 0.0:
		if mag <= 0:
			reload_timer = cfg["reload_time"]
			burst_left = 0
			return
		_fire_at(aim_target)
		burst_left -= 1
		fire_timer = cfg["fire_interval"]
		if burst_left <= 0:
			burst_pause = randf_range(0.45, 1.0)
	elif reload_timer <= 0.0 and mag <= 0 and can_fire:
		reload_timer = cfg["reload_time"]
	if fire_timer > 0.0:
		fire_timer -= delta

func _combat_move(delta: float) -> void:
	var player = match_ref.player
	var to_player: Vector3 = player.global_position - global_position
	var dist: float = to_player.length()
	var dir: Vector3 = to_player.normalized()
	var side: Vector3 = Vector3(dir.z, 0, -dir.x) * strafe_dir
	var move := dir
	if dist > 16.0:
		move = dir
	elif dist < 5.0:
		move = -dir
	var target := global_position + move * 2.0 + side * 2.0
	set_nav_target(target)

func _combat_blind(delta: float) -> void:
	var player = match_ref.player
	if strafe_timer <= 0.0:
		strafe_timer = randf_range(0.4, 1.0)
		strafe_dir = 1 if randf() > 0.5 else -1
	_combat_move(delta)
	aim_target = last_known if last_known != Vector3.ZERO else player.global_position
	has_aim_target = true
	if fire_timer <= 0.0 and randf() < 0.06:
		if mag > 0:
			_fire_at(aim_target + Vector3(randf_range(-1, 1), randf_range(-0.5, 0.5), randf_range(-1, 1)))
			mag -= 1
			fire_timer = 1.1
		else:
			reload_timer = cfg["reload_time"]
	if fire_timer > 0.0:
		fire_timer -= delta

func _attack_blind_eye_check(delta: float) -> void:
	if blind > 0.0:
		return
	var nearest: Node3D = null
	var best_dist := 15.0
	for eye in get_tree().get_nodes_in_group("blind_eyes"):
		if not is_instance_valid(eye):
			continue
		var d := global_position.distance_to(eye.global_position)
		if d < best_dist and match_ref.line_of_sight_clear(get_eye_pos(), eye.global_position):
			best_dist = d
			nearest = eye
	if nearest != null:
		aim_target = nearest.global_position
		has_aim_target = true
		if fire_timer <= 0.0:
			if mag <= 0:
				reload_timer = cfg["reload_time"]
			else:
				_fire_at(aim_target)
				mag -= 1
				fire_timer = 0.5
	else:
		has_aim_target = false
	if fire_timer > 0.0:
		fire_timer -= delta

func _fire_at(target: Vector3) -> void:
	var eye := get_eye_pos()
	var to_target := target - eye
	var dist := to_target.length()
	var err := 0.006 + dist * 0.0004
	if not is_on_floor():
		err += 0.04
	if absf(velocity.x) + absf(velocity.z) > 1.0:
		err += 0.015
	if blind > 0.0:
		err += 0.3
	var dir: Vector3 = to_target.normalized()
	var axis: Vector3 = Vector3(randf(), randf(), randf()).normalized()
	dir = dir.rotated(axis, err * sqrt(randf()) * 2.0)
	var from := eye
	var to := from + dir * 300.0
	var q := PhysicsRayQueryParameters3D.create(from, to, 1 | 2)
	q.collide_with_areas = true
	q.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return
	AudioFX.shot(weapon_key, -8.0)
	if hit.collider == match_ref.player:
		var head: bool = hit.position.y > match_ref.player.global_position.y + 1.45
		var dmg := float(cfg["head_dmg"] if head else cfg["body_dmg"])
		match_ref.damage_player_from_bot(self, dmg, head, hit.position)
	elif hit.collider is Area3D and hit.collider.has_method("take_hit") and hit.collider.has_meta("is_blind_eye"):
		hit.collider.take_hit(false, hit.position)
	_spawn_tracer(from, hit.position)

func _spawn_tracer(from: Vector3, to: Vector3) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.4, 0.3)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.4, 0.3)
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.007
	mesh.bottom_radius = 0.007
	mesh.height = from.distance_to(to)
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = (from + to) * 0.5
	get_tree().current_scene.add_child(mi)
	var up_vec := Vector3.UP if absf((to - from).normalized().dot(Vector3.UP)) < 0.98 else Vector3.RIGHT
	mi.look_at(to, up_vec)
	var tw := create_tween()
	tw.tween_interval(0.04)
	tw.tween_property(mi, "transparency", 1.0, 0.08)
	tw.tween_callback(mi.queue_free)

func player_sees_me() -> bool:
	var player = match_ref.player
	if player == null:
		return false
	return match_ref.line_of_sight_clear(player.get_eye_pos(), get_eye_pos())

func _check_stuck(delta: float) -> void:
	var moved := global_position.distance_to(last_pos)
	last_pos = global_position
	if moved < 0.02:
		stuck_timer += delta
	else:
		stuck_timer = 0.0
	if stuck_timer > 3.0:
		stuck_timer = 0.0
		global_position += Vector3(0, 1.2, 0)
		var dir_to_goal := (nav_target - global_position).normalized()
		global_position += dir_to_goal * 2.0
		velocity = Vector3.ZERO

func _move_toward_path(delta: float) -> void:
	_update_navigation(delta)
	if state in ["plant", "defuse"]:
		velocity = velocity.move_toward(Vector3.ZERO, 40.0 * delta)
		move_and_slide()
		return
	var speed := 5.2
	if blind > 0.0:
		speed = 4.2
	if navigation_finished():
		velocity = velocity.move_toward(Vector3.ZERO, 40.0 * delta)
		move_and_slide()
		return
	var dir := _get_path_direction()
	var vel := dir * speed
	if state == "engage" and is_on_floor():
		vel = dir * speed * 0.85
	velocity.x = move_toward(velocity.x, vel.x, 30.0 * delta)
	velocity.z = move_toward(velocity.z, vel.z, 30.0 * delta)
	if not is_on_floor():
		velocity.y -= 24.0 * delta
	else:
		velocity.y = -0.1
	look_dir(dir)
	move_and_slide()

func look_dir(dir: Vector3) -> void:
	var target_yaw := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, 0.15)
