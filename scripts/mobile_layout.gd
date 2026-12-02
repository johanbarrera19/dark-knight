extends RefCounted

const ART := "res://Assets/ui/mobile/"
const RAEL_GLYPHS := ["soul_cut", "reaper_storm", "judgement", "recharge_energy", "energy"]
static var _glyphs: Dictionary = {}


static func glyph(id: String, crimson := false) -> Texture2D:
	if not crimson or id not in RAEL_GLYPHS:
		return load(ART + id + ".png") as Texture2D
	if not _glyphs.has(id):
		var original := load(ART + id + ".png") as Texture2D
		var pixels := original.get_image()
		if pixels.is_compressed():
			pixels.decompress()
		for y in pixels.get_height():
			for x in pixels.get_width():
				var hue := pixels.get_pixel(x, y)
				if hue.a > 0.0 and hue.s > 0.21 and hue.v > 0.14 and hue.h > 0.58 and hue.h < 0.92:
					pixels.set_pixel(x, y, Color.from_hsv(fposmod(0.983 + (hue.h - 0.73) * 0.14, 1.0),
						hue.s, hue.v, hue.a))
		_glyphs[id] = ImageTexture.create_from_image(pixels)
	return _glyphs[id]



static func weapon_illustration() -> Texture2D:
	var hero := "cael" if GameState.selected_character == GameState.KAEL else "rael"
	return load("res://Assets/world/interactions/weapon-" + hero + ".png") as Texture2D


static func unit(safe: Rect2) -> float:
	return minf(safe.size.x / 640.0, safe.size.y / 360.0)


static func potion_slot(safe: Rect2, id: int) -> Rect2:
	var scale := unit(safe)
	return Rect2(safe.position + Vector2(9 + id * 34, 93) * scale, Vector2(34, 39) * scale)


static func power_state(actor: Node, id: String) -> Vector3:
	if id.is_empty() or not is_instance_valid(actor):
		return Vector3.ZERO
	var catalog: Dictionary = GameState.SKILLS.for_hero(GameState.selected_character)
	var skill: Dictionary = GameState.SKILLS.at_rank(catalog[id], GameState.skill_rank(id))
	var remaining := float(actor.skill_energy.cooldowns.get(id, 0.0))
	var affordable: bool = actor.skill_energy.energy >= float(skill.energy)
	var ready: bool = affordable and remaining <= 0.0 and (not skill.get("floor", false) or actor.is_on_floor())
	return Vector3(float(ready), remaining, float(skill.cooldown))
