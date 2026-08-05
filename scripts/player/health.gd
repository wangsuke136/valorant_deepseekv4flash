extends Node

signal died
signal took_damage(from_pos: Vector3, amount: int)

var hp := 100.0
var max_hp := 100.0
var armor := 0.0
var armor_max := 0.0
var armor_type := "none"
var regen_reserve := 0.0
var regen_waiting := false
var regen_active := false
var regen_delay := 0.0
var overheal := 0.0
var overheal_decay_timer := 0.0
var dead := false

func _process(delta: float) -> void:
	if dead or armor_type != "regen":
		regen_waiting = false
		regen_active = false
		regen_delay = 0.0
		return
	if regen_delay > 0.0:
		regen_delay -= delta
		if regen_delay <= 0.0:
			regen_waiting = false
	if regen_delay <= 0.0 and regen_reserve > 0.0 and armor < armor_max:
		regen_active = true
		var amount := minf(10.0 * delta, minf(regen_reserve, armor_max - armor))
		armor += amount
		regen_reserve -= amount
		if armor >= armor_max or regen_reserve <= 0.0:
			regen_active = false
	else:
		regen_active = false
	if overheal > 0.0:
		overheal_decay_timer += delta
		if overheal_decay_timer > 3.0:
			overheal = maxf(0.0, overheal - 8.0 * delta)
	_emit_armor()

func setup_armor(type: String) -> void:
	armor_type = type
	regen_reserve = 0.0
	regen_delay = 0.0
	regen_waiting = false
	regen_active = false
	match type:
		"none":
			armor = 0
			armor_max = 0
		"light":
			armor = 25
			armor_max = 25
		"heavy":
			armor = 50
			armor_max = 50
		"regen":
			armor = 25
			armor_max = 25
			regen_reserve = 50.0
	_emit_armor()

func reset_round() -> void:
	hp = max_hp
	dead = false
	overheal = 0.0
	overheal_decay_timer = 0.0
	setup_armor(armor_type)
	Bus.health_changed.emit(hp, max_hp)

func heal(amount: float) -> void:
	if dead:
		return
	var missing := max_hp - hp
	if missing > 0.0:
		var applied := minf(amount, missing)
		hp += applied
		amount -= applied
	if amount > 0.0:
		overheal = minf(30.0, overheal + amount)
		overheal_decay_timer = 0.0
	hp = minf(hp, max_hp)
	Bus.health_changed.emit(hp, max_hp)

func effective_hp() -> float:
	return hp + overheal

func take_damage(amount: float, from_pos: Vector3 = Vector3.ZERO) -> bool:
	if dead:
		return false
	var remaining := amount
	if armor > 0.0:
		var absorbed := minf(armor, remaining)
		armor -= absorbed
		remaining -= absorbed
		if armor_type == "regen":
			regen_waiting = true
			regen_delay = 3.0
			regen_active = false
	hp -= remaining
	Bus.health_changed.emit(roundi(hp), max_hp)
	_emit_armor()
	took_damage.emit(from_pos, roundi(amount))
	if hp <= 0:
		hp = 0
		dead = true
		died.emit()
		return true
	return false

func _emit_armor() -> void:
	Bus.armor_changed.emit(armor, armor_max, regen_reserve, regen_waiting, regen_active)

func armor_state() -> Dictionary:
	return {
		"type": armor_type,
		"armor": armor,
		"max": armor_max,
		"reserve": regen_reserve,
		"waiting": regen_waiting,
		"active": regen_active,
		"overheal": overheal,
	}
