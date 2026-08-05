extends Node

var player: Node3D
var match_ref
var char_key := "reyna"
var state := {"blind": 2, "empress_ready": true}
var devour_timer := 0.0
var devour_rate := 0.0
var dismiss_timer := 0.0
var empress_timer := 0.0
var empress_active := false
var kill_heal_timer := 0.0

func _ready() -> void:
	_restore_state()

func _restore_state() -> void:
	if player != null and player.has_method("get_skill_state"):
		var saved = player.get_skill_state(char_key)
		if saved != null and not saved.is_empty():
			state = saved

func save_state() -> void:
	if player != null and player.has_method("set_skill_state"):
		player.set_skill_state(char_key, state)

func reset_round(_side: String) -> void:
	state = {"blind": 2, "empress_ready": true}
	devour_timer = 0.0
	dismiss_timer = 0.0
	empress_timer = 0.0
	empress_active = false
	_clear_modifiers()
	save_state()
	_emit()

func _process(delta: float) -> void:
	if player == null or player.dead:
		return
	if devour_timer > 0.0:
		devour_timer -= delta
		player.heal(devour_rate * delta)
		if devour_timer <= 0.0:
			Bus.effect_message.emit("", Color(1, 1, 1))
	if dismiss_timer > 0.0:
		dismiss_timer -= delta
		if dismiss_timer <= 0.0:
			_end_dismiss()
	if empress_active:
		empress_timer -= delta
		if empress_timer <= 0.0:
			_end_empress()
	if kill_heal_timer > 0.0:
		kill_heal_timer -= delta

func use_skill(slot: String) -> void:
	match slot:
		"skill1":
			_use_blind()
		"skill2":
			_use_devour()
		"skill3":
			_use_dismiss()
		"ult":
			_use_empress()

func _use_blind() -> void:
	if state["blind"] <= 0 or player.dead:
		Bus.effect_message.emit("Blind unavailable", Color(1, 1, 1))
		return
	state["blind"] -= 1
	save_state()
	var camera = player.camera
	var b: Basis = camera.global_transform.basis
	var dir: Vector3 = -b.z
	var eye = preload("res://scripts/world/blind_eye.gd").new()
	get_tree().current_scene.add_child(eye)
	eye.launch(camera.global_position, dir, match_ref)
	AudioFX.whoosh(0.3)
	_emit()

func _find_orb() -> Node3D:
	if match_ref == null or not match_ref.has_method("get_soul_orbs"):
		return null
	for orb in match_ref.get_soul_orbs():
		if is_instance_valid(orb) and player.global_position.distance_to(orb.global_position) < 3.0:
			return orb
	return null

func _use_devour() -> void:
	if player.dead:
		return
	if dismiss_timer > 0.0:
		return
	var orb := _find_orb()
	if orb == null:
		Bus.effect_message.emit("No soul orb nearby", Color(1, 1, 1))
		return
	orb.consume()
	devour_timer = 1.5
	devour_rate = 30.0
	AudioFX.devour_sound()
	Bus.effect_message.emit("DEVOUR", Color(0.8, 0.4, 1.0))
	_emit()

func _use_dismiss() -> void:
	if player.dead or devour_timer > 0.0:
		return
	var orb := _find_orb()
	if orb == null:
		Bus.effect_message.emit("No soul orb nearby", Color(1, 1, 1))
		return
	orb.consume()
	dismiss_timer = 2.0
	player.dismiss_state = true
	player.collision_layer = 0
	player.collision_mask = 1
	player.weapon_sys.ads_target = false
	AudioFX.dismiss_sound()
	Bus.effect_message.emit("DISMISS", Color(0.7, 0.5, 1.0))
	_emit()

func _end_dismiss() -> void:
	player.dismiss_state = false
	player.collision_layer = 1
	player.collision_mask = 1
	_resolve_stuck()
	Bus.effect_message.emit("", Color(1, 1, 1))

func _resolve_stuck() -> void:
	var space := player.get_world_3d().direct_space_state
	var shape := CapsuleShape3D.new()
	shape.radius = 0.3
	shape.height = 1.6
	for attempt in 10:
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = shape
		var pos := player.global_position + Vector3(0, 0.85 + attempt * 0.5, 0)
		q.transform = Transform3D(Basis(), pos)
		q.collision_mask = 1
		if space.intersect_shape(q).is_empty():
			player.global_position = pos - Vector3(0, 0.85, 0)
			player.velocity = Vector3.ZERO
			return

func _use_empress() -> void:
	if not state["empress_ready"] or player.dead:
		Bus.effect_message.emit("Empress not ready", Color(1, 1, 1))
		return
	state["empress_ready"] = false
	empress_active = true
	empress_timer = 12.0
	player.weapon_sys.fire_rate_mult = 1.3
	player.weapon_sys.reload_mult = 1.35
	player.weapon_sys.switch_mult = 2.0
	save_state()
	AudioFX.ult_sound()
	Bus.effect_message.emit("EMPRESS", Color(0.8, 0.3, 1.0))
	Bus.ult_changed.emit(false)
	_emit()

func _end_empress() -> void:
	empress_active = false
	player.weapon_sys.fire_rate_mult = 1.0
	player.weapon_sys.reload_mult = 1.0
	player.weapon_sys.switch_mult = 1.0
	Bus.effect_message.emit("", Color(1, 1, 1))
	_emit()

func _clear_modifiers() -> void:
	if player == null:
		return
	if player.has_method("weapon_sys"):
		player.weapon_sys.fire_rate_mult = 1.0
		player.weapon_sys.reload_mult = 1.0
		player.weapon_sys.switch_mult = 1.0
	player.dismiss_state = false
	player.collision_layer = 1
	player.collision_mask = 1

func on_kill(_killed: Node3D) -> void:
	if empress_active:
		kill_heal_timer = 1.0
		player.heal(40.0)
		Bus.effect_message.emit("EMPRESS HEAL", Color(0.8, 0.4, 1.0))

func on_death() -> void:
	pass

func skill_list() -> Array:
	var orb_count := 0
	if match_ref != null and match_ref.has_method("get_soul_orbs"):
		for orb in match_ref.get_soul_orbs():
			if is_instance_valid(orb) and player.global_position.distance_to(orb.global_position) < 3.0:
				orb_count += 1
	return [
		{"id": "skill1", "name": "Leer 致盲眼", "key": "Q", "charges": state["blind"], "max": 2, "ready": state["blind"] > 0},
		{"id": "skill2", "name": "Devour 噬魂", "key": "E", "charges": orb_count, "max": 1, "ready": orb_count > 0},
		{"id": "skill3", "name": "Dismiss 消散", "key": "C", "charges": orb_count, "max": 1, "ready": orb_count > 0},
		{"id": "ult", "name": "Empress 女皇", "key": "X", "charges": 0, "max": 1, "ready": state["empress_ready"], "ult": true},
	]

func _emit() -> void:
	Bus.skills_changed.emit(skill_list())
	Bus.ult_changed.emit(state["empress_ready"])
