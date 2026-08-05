extends Node

var player: Node3D
var match_ref
var char_key := "jett"
var state := {"smoke": 2, "updraft": 2, "dash": 1, "knives": 5, "ult_ready": true}
var ult_active := false
var passive_floating := false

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
	state = {"smoke": 2, "updraft": 2, "dash": 1, "knives": 5, "ult_ready": true}
	ult_active = false
	if player.weapon_sys.blades_active:
		player.weapon_sys.exit_blades()
	save_state()
	_emit()

func use_skill(slot: String) -> void:
	match slot:
		"skill1":
			_use_smoke()
		"skill2":
			_use_updraft()
		"skill3":
			_use_dash()
		"ult":
			_use_ult()

func _use_smoke() -> void:
	if state["smoke"] <= 0 or player.dead:
		Bus.effect_message.emit("Smoke unavailable", Color(1, 1, 1))
		return
	state["smoke"] -= 1
	save_state()
	var camera = player.camera
	var b: Basis = camera.global_transform.basis
	var dir: Vector3 = -b.z
	var proj = preload("res://scripts/world/smoke_projectile.gd").new()
	proj.direction = dir
	proj.speed = 26.0
	get_tree().current_scene.add_child(proj)
	proj.global_position = camera.global_position + dir * 0.6
	AudioFX.whoosh(0.3)
	_emit()

func _use_updraft() -> void:
	if state["updraft"] <= 0 or player.dead:
		Bus.effect_message.emit("Updraft unavailable", Color(1, 1, 1))
		return
	state["updraft"] -= 1
	save_state()
	player.do_updraft()
	AudioFX.whoosh(0.4)
	_emit()

func _use_dash() -> void:
	if state["dash"] <= 0 or player.dead or player.dash_active or player.dash_afterlock > 0.0:
		Bus.effect_message.emit("Dash unavailable", Color(1, 1, 1))
		return
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir := Vector3.ZERO
	if input.length() > 0.01:
		var basis := Basis(Vector3.UP, player.yaw)
		dir = basis * Vector3(input.x, 0, input.y)
	state["dash"] -= 1
	save_state()
	if player.do_dash(dir):
		_emit()

func _use_ult() -> void:
	if not state["ult_ready"] or player.dead:
		Bus.effect_message.emit("Blades not ready", Color(1, 1, 1))
		return
	if player.weapon_sys.blades_active:
		return
	if state["knives"] <= 0:
		return
	ult_active = true
	state["ult_ready"] = false
	save_state()
	player.weapon_sys.enter_blades(state["knives"])
	AudioFX.ult_sound()
	Bus.effect_message.emit("BLADES READY", Color(0.7, 0.95, 1.0))
	Bus.ult_changed.emit(false)
	_emit()

func on_kill(_killed: Node3D) -> void:
	if char_key == "jett":
		state["dash"] = maxi(state["dash"], 1)
		save_state()
		_emit()
	if ult_active:
		player.weapon_sys.add_blade()
		state["knives"] = player.weapon_sys.blades_remaining()
		save_state()

func on_death() -> void:
	pass

func skill_list() -> Array:
	return [
		{"id": "skill1", "name": "Cloudburst 烟雾", "key": "Q", "charges": state["smoke"], "max": 2, "ready": state["smoke"] > 0},
		{"id": "skill2", "name": "Updraft 上升气流", "key": "E", "charges": state["updraft"], "max": 2, "ready": state["updraft"] > 0},
		{"id": "skill3", "name": "Tailwind 冲刺", "key": "C", "charges": state["dash"], "max": 1, "ready": state["dash"] > 0},
		{"id": "ult", "name": "Blade Storm 飞刀", "key": "X", "charges": 0, "max": 1, "ready": state["ult_ready"], "ult": true},
	]

func _emit() -> void:
	Bus.skills_changed.emit(skill_list())
	Bus.ult_changed.emit(state["ult_ready"])
