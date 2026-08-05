extends Node

signal equipped_changed
signal settings_changed

var sensitivity := 1.0
var master_volume := 0.8
var crosshair_mode := "dynamic"
var crosshair_color := Color(0.0, 1.0, 0.55)
var crosshair_size := 1.0
var selected_character := "jett"
var selected_weapon := "vandal"
var armor_type := "heavy"

func _ready() -> void:
	_setup_input()

func _setup_input() -> void:
	var actions := {
		"move_forward": [KEY_W],
		"move_back": [KEY_S],
		"move_left": [KEY_A],
		"move_right": [KEY_D],
		"jump": [KEY_SPACE],
		"crouch": [KEY_CTRL],
		"walk": [KEY_SHIFT],
		"shoot": [],
		"alt_fire": [],
		"reload": [KEY_R],
		"weapon_1": [KEY_1],
		"weapon_2": [KEY_2],
		"weapon_3": [KEY_3],
		"weapon_4": [KEY_4],
		"skill_1": [KEY_Q],
		"skill_2": [KEY_E],
		"skill_3": [KEY_C],
		"ult": [KEY_X],
		"interact": [KEY_F],
		"equip": [KEY_TAB],
		"pause": [KEY_ESCAPE],
		"swap_character": [KEY_F5],
	}
	for action in actions:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
	for action in actions:
		for key in actions[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)
	var mb1 := InputEventMouseButton.new()
	mb1.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("shoot", mb1)
	var mb2 := InputEventMouseButton.new()
	mb2.button_index = MOUSE_BUTTON_RIGHT
	InputMap.action_add_event("alt_fire", mb2)

func set_sensitivity(v: float) -> void:
	sensitivity = clampf(v, 0.1, 5.0)
	settings_changed.emit()

func set_volume(v: float) -> void:
	master_volume = clampf(v, 0.0, 1.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), linear_to_db(maxf(master_volume, 0.0001)))
	settings_changed.emit()

func set_crosshair(mode: String) -> void:
	crosshair_mode = mode
	settings_changed.emit()

func set_crosshair_color(c: Color) -> void:
	crosshair_color = c
	settings_changed.emit()

func set_crosshair_size(s: float) -> void:
	crosshair_size = clampf(s, 0.5, 2.5)
	settings_changed.emit()
