extends Node2D
## Lightweight, texture-free channeling effect behind the hero.

var tint := Color("#aa82e7")
var intensity := 0.0
var charge_progress := 0.0
var stopping := false
var age := 0.0


func _ready() -> void:
	z_as_relative = false
	z_index = 1 # Hero and weapon are at z = 2.


func _process(delta: float) -> void:
	age += delta
	intensity = move_toward(intensity, 0.0 if stopping else 1.0, delta * (2.7 if stopping else 1.5))
	if stopping and intensity <= 0.0:
		queue_free()
		return
	queue_redraw()


func release() -> void:
	stopping = true


func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(age * 4.5)
	var strength := intensity * (0.32 + 0.68 * charge_progress) * (0.75 + 0.25 * pulse)
	var ground := Vector2(0, -4)
	for ring in 3:
		var radius := 27.0 + ring * 14.0 + 3.0 * pulse
		var halo := Color(tint.r, tint.g, tint.b, strength * (0.16 - ring * 0.035))
		draw_arc(ground, radius, PI * 0.07, PI * 0.93, 20, halo, 1.5, true)
	for mote in 12:
		var travel := fposmod(age * (0.55 + float(mote % 3) * 0.08) + float(mote) * 0.38, 1.0)
		var side := -1.0 if mote % 2 == 0 else 1.0
		var x := side * lerpf(82.0 + float(mote % 4) * 7.0, 12.0, travel)
		var y := lerpf(-21.0 - float(mote % 5) * 16.0, -49.0, travel)
		var point := Vector2(x, y + sin(age * 3.0 + mote) * 4.0)
		var alpha := intensity * (0.35 + 0.65 * charge_progress) * sin(travel * PI) * 0.68
		draw_circle(point, 1.3 + travel * 1.3, Color(tint.r, tint.g, tint.b, alpha))
		draw_line(point + Vector2(side * 7.0, -5.0), point, Color(tint.r, tint.g, tint.b, alpha * 0.35), 1.0)
