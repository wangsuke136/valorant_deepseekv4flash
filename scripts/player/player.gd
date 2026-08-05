extends CharacterBody3D

const WALK_SPEED := 6.0
const CROUCH_SPEED := 3.2
const SLOW_SPEED := 3.0
const ACCEL := 48.0
const AIR_ACCEL := 14.0
const FRICTION := 20.0
const COUNTER_FRICTION := 70.0
const GRAVITY := 24.0
const JUMP_VELOCITY := 8.5

var camera: Camera3D
var health: Node
var weapon_sys: Node3D
var skills: Node
var match_ref: Node3D
var char_id := "jett"
var yaw := 0.0
var pitch := 0.0
var camera_extra_pitch := 0.0
var crouching := false
var dead := false
var floating := false
var dash_active := false
var dash_dir := Vector3.ZERO
var dash_timer := 0.0
var dash_afterlock := 0.0
var dismiss_state := false
var disarm_state := false
var interact_target := ""
var skill_states := {}
var camera_shake := 0.0
var death_cam_pos := Vector3.ZERO
var player_name := "You"
var crouch_target := 0.0
var standing_height := 1.7
var crouch_height := 1.05
var eye_height := 1.62
var updraft_pending := false

func _ready() -> void:
	collision_layer = 1
	collision_mask = 1
	floor_snap_length = 0.25
	floor_max_angle = deg_to_rad(50.0)
	_setup_body()
	camera = Camera3D.new()
	camera.current = true
	camera.fov = 75.0
	camera.near = 0.05
	camera.name = "Camera"
	add_child(camera)
	health = preload("res://scripts/player/health.gd").new()
	health.name = "Health"
	add_child(health)
	health.died.connect(_on_health_died)
	weapon_sys = preload("res://scripts/player/weapon_system.gd").new()
	weapon_sys.name = "WeaponSystem"
	camera.add_child(weapon_sys)
	weapon_sys.set_player(self, camera)
	_swap_skills(char_id)
	skill_states = {"jett": {}, "reyna": {}}

func _setup_body() -> void:
	var col := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = standing_height
	col.shape = capsule
	col.name = "Collision"
	add_child(col)

func get_eye_pos() -> Vector3:
	return global_position + Vector3(0, eye_height, 0)

func set_match(m: Node3D) -> void:
	match_ref = m

func _swap_skills(id: String) -> void:
	if skills != null and is_instance_valid(skills):
		if skills.has_method("save_state"):
			skills.save_state()
		skills.queue_free()
	skills = null
	if id == "jett":
		skills = preload("res://scripts/player/jett_skills.gd").new()
	else:
		skills = preload("res://scripts/player/reyna_skills.gd").new()
	skills.player = self
	skills.match_ref = match_ref
	add_child(skills)
	char_id = id

func get_skill_state(key: String) -> Dictionary:
	return skill_states.get(key, {})

func set_skill_state(key: String, s: Dictionary) -> void:
	skill_states[key] = s

func switch_character(id: String) -> void:
	if id == char_id:
		return
	_swap_skills(id)
	Bus.equipped_changed.emit()
	Bus.effect_message.emit("Switched to " + ("Jett 捷风" if id == "jett" else "Reyna 蕾娜"), Color(0.6, 0.9, 1.0))

func reset_round(side: String, spawn: Vector3) -> void:
	dead = false
	health.armor_type = Settings.armor_type
	health.reset_round()
	weapon_sys.reset_round()
	crouching = false
	floating = false
	dash_active = false
	dash_afterlock = 0.0
	dismiss_state = false
	disarm_state = false
	velocity = Vector3.ZERO
	global_position = spawn
	rotation.y = 0.0
	yaw = 0.0
	pitch = 0.0
	camera.rotation = Vector3.ZERO
	_swap_skills(char_id)
	skills.reset_round(side)
	Bus.player_respawned.emit()
	Bus.equipped_changed.emit()

func _on_health_died() -> void:
	dead = true
	dash_active = false
	disarm_state = false
	skills.on_death()
	Bus.player_died.emit()

func take_damage(amount: float, from_pos: Vector3) -> void:
	if dead or dismiss_state:
		return
	if health.take_damage(amount, from_pos):
		return
	var to_eye := get_eye_pos() - from_pos
	var angle := rad_to_deg(atan2(to_eye.x, -to_eye.z))
	Bus.damage_direction.emit(angle)
	camera_shake = 0.3
	AudioFX.hurt()

func take_explosion_damage(amount: float, center: Vector3) -> void:
	if dead or dismiss_state:
		return
	health.take_damage(amount, center)
	camera_shake = 0.8

func heal(amount: float) -> void:
	health.heal(amount)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and not dead and get_tree().paused == false:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			var sens := 0.0022 * Settings.sensitivity
			yaw -= event.relative.x * sens
			pitch = clampf(pitch - event.relative.y * sens, -deg_to_rad(89), deg_to_rad(89))
			rotation.y = yaw
	if event.is_action_pressed("weapon_1"):
		weapon_sys.select(0)
	elif event.is_action_pressed("weapon_2"):
		weapon_sys.select(1)
	elif event.is_action_pressed("weapon_3"):
		weapon_sys.select(2)
	elif event.is_action_pressed("weapon_4"):
		weapon_sys.select(3)
	elif event.is_action_pressed("reload"):
		weapon_sys.start_reload()
	elif event.is_action_pressed("interact"):
		try_interact()
	elif event.is_action_pressed("skill_1"):
		skills.use_skill("skill1")
	elif event.is_action_pressed("skill_2"):
		skills.use_skill("skill2")
	elif event.is_action_pressed("skill_3"):
		skills.use_skill("skill3")
	elif event.is_action_pressed("ult"):
		skills.use_skill("ult")
	elif event.is_action_pressed("swap_character"):
		switch_character("reyna" if char_id == "jett" else "jett")

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("shoot"):
		weapon_sys.try_fire(true)
	elif event.is_action_released("shoot"):
		weapon_sys.fire_held = false
	elif event.is_action_pressed("alt_fire"):
		weapon_sys.alt_fire(true)
	elif event.is_action_released("alt_fire"):
		weapon_sys.alt_fire(false)

func try_interact() -> void:
	if match_ref != null and match_ref.phase == "live":
		match_ref.player_interact(self)

func _physics_process(delta: float) -> void:
	if dead:
		_handle_dead()
		return
	_handle_crouch(delta)
	_handle_movement(delta)
	_handle_dash(delta)
	_handle_jump()
	_detect_interact_target()
	if health.armor_type == "regen":
		pass
	weapon_sys.fire_held = Input.is_action_pressed("shoot") if not dead else false
	if weapon_sys.fire_held:
		weapon_sys.try_fire(true)
	move_and_slide()
	if camera_shake > 0.0:
		camera_shake = maxf(0.0, camera_shake - delta)
		var sh := camera_shake * 0.06
		camera.position = Vector3(randf_range(-sh, sh), eye_height + randf_range(-sh, sh), randf_range(-sh, sh))
	else:
		camera.position = Vector3(0, eye_height + crouch_target, 0)
	var look_pitch := pitch + camera_extra_pitch
	camera.rotation = Vector3(look_pitch, 0, 0)
	if dash_active:
		_apply_dash_movement()

func _handle_crouch(delta: float) -> void:
	var want_crouch := Input.is_action_pressed("crouch") and not dead
	if want_crouch:
		crouching = true
	else:
		crouching = false
	var target_h := crouch_height if crouching else standing_height
	var col := $Collision.shape as CapsuleShape3D
	if not crouching:
		var space := get_world_3d().direct_space_state
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = col
		q.transform = Transform3D(Basis(), global_position + Vector3(0, target_h * 0.5 + 0.05, 0))
		q.collision_mask = 1
		if not space.intersect_shape(q).is_empty():
			crouching = true
			target_h = crouch_height
	col.height = lerpf(col.height, target_h, delta * 10.0)
	crouch_target = lerpf(crouch_target, -0.45 if crouching else 0.0, delta * 10.0)
	eye_height = 1.62 if not crouching else 1.15

func _handle_movement(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var wish_dir := Vector3.ZERO
	if input.length() > 0.0:
		var b := Basis(Vector3.UP, yaw)
		wish_dir = b * Vector3(input.x, 0, input.y)
		wish_dir = wish_dir.normalized()
	var speed := WALK_SPEED
	if crouching:
		speed = CROUCH_SPEED
	elif Input.is_action_pressed("walk"):
		speed = SLOW_SPEED
	if dash_active:
		speed = 6.0
	var hvel := Vector3(velocity.x, 0, velocity.z)
	if is_on_floor():
		if input.length() > 0.0:
			var target := wish_dir * speed
			if dash_active:
				target = dash_dir * 14.0
			var accel := ACCEL
			var current_speed := hvel.dot(wish_dir)
			if current_speed < 0.0:
				accel = COUNTER_FRICTION
			hvel = hvel.move_toward(target, accel * delta)
		else:
			hvel = hvel.move_toward(Vector3.ZERO, FRICTION * delta)
	else:
		var target := wish_dir * speed * 0.8
		hvel = hvel.move_toward(target, AIR_ACCEL * delta)
	velocity.x = hvel.x
	velocity.z = hvel.z
	if dash_active:
		velocity.x = lerpf(velocity.x, dash_dir.x * 14.0, delta * 12.0)
		velocity.z = lerpf(velocity.z, dash_dir.z * 14.0, delta * 12.0)
	if not is_on_floor():
		if floating and velocity.y < -1.8:
			velocity.y = -1.8
		else:
			velocity.y -= GRAVITY * delta
	elif updraft_pending:
		updraft_pending = false
	else:
		velocity.y = -0.1

func _handle_jump() -> void:
	if Input.is_action_just_pressed("jump"):
		if is_on_floor() and not crouching and dash_afterlock <= 0.0:
			velocity.y = JUMP_VELOCITY
			AudioFX.jump_sound()
	if Input.is_action_pressed("jump") and not is_on_floor() and char_id == "jett":
		floating = true
	elif not Input.is_action_pressed("jump"):
		floating = false

func _handle_dash(delta: float) -> void:
	if dash_timer > 0.0:
		dash_timer -= delta
		if dash_timer <= 0.0:
			dash_active = false
			dash_afterlock = 0.5
	if dash_afterlock > 0.0:
		dash_afterlock -= delta

func do_updraft() -> void:
	velocity.y = 14.0
	updraft_pending = true
	AudioFX.whoosh(0.3)

func do_dash(dir: Vector3) -> bool:
	if dash_active or dash_afterlock > 0.0:
		return false
	if dir.length() < 0.1:
		var b := Basis(Vector3.UP, yaw)
		dir = b * Vector3(0, 0, -1)
	dir = dir.normalized()
	dash_dir = dir
	dash_active = true
	dash_timer = 0.7
	dash_afterlock = 0.15
	velocity.y = 0.0
	AudioFX.dash_sound()
	Bus.effect_message.emit("DASH", Color(0.5, 0.8, 1.0))
	return true

func _apply_dash_movement() -> void:
	pass

func _handle_dead() -> void:
	velocity = Vector3.ZERO
	floating = false

func _detect_interact_target() -> void:
	interact_target = ""
	if match_ref == null or dead:
		return
	var spike = match_ref.spike
	if spike == null:
		return
	var site = match_ref.get_site_name(global_position)
	if site != "" and match_ref.player_has_spike():
		interact_target = "plant"
		Bus.effect_message.emit("F to plant at " + site, Color(1, 0.8, 0.3))
		return
	if spike.planted and match_ref.player_side == "def" and global_position.distance_to(spike.global_position) < 3.5:
		interact_target = "defuse"
		Bus.effect_message.emit("F to defuse", Color(0.4, 1, 0.6))
		return
	Bus.effect_message.emit("", Color(1, 1, 1))

func on_kill(killed: Node3D) -> void:
	skills.on_kill(killed)

func can_shoot() -> bool:
	return not dead and not dismiss_state and not disarm_state and not dash_active
