extends RefCounted

var energy: float:
	get:
		return GameState.hero_energy
	set(value):
		GameState.hero_energy = clampf(value,0,GameState.SKILLS.max_energy)
var cooldowns: Dictionary = {}



func tick(delta: float) -> void:
	for id in cooldowns.keys():
		var remaining := float(cooldowns[id]) - delta
		if remaining <= 0.0:
			cooldowns.erase(id)
		else:
			cooldowns[id] = remaining


func spend(id: String, skill: Dictionary) -> bool:
	if cooldowns.has(id) or not consume(float(skill.energy)):
		return false
	cooldowns[id] = float(skill.cooldown)
	return true


func consume(amount: float) -> bool:
	if energy < amount:
		return false
	energy -= amount
	return true


func restore(amount: float) -> void:
	energy = minf(GameState.SKILLS.max_energy,energy + amount)
