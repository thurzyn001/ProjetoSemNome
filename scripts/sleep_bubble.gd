extends Node2D
## Draws cute breathing sleep bubbles swelling and popping softly from the sleeping character's mouth.

var _active: bool = false
var _face_sign: float = 1.0
var _phase: float = 0.0
var _pop_timer: float = 0.0
var _pop_pos: Vector2 = Vector2.ZERO
var _float_bubbles: Array[Dictionary] = [] # {"pos": Vector2, "vel": Vector2, "life": float, "max_life": float, "r": float}


func _ready() -> void:
	visible = false


func set_sleeping(active: bool) -> void:
	if _active == active:
		return
	_active = active
	if not _active:
		_phase = 0.0
		_pop_timer = 0.0
		_float_bubbles.clear()
		visible = false
	else:
		_phase = 0.0
		visible = true
	queue_redraw()


func set_face_sign(sign_x: float) -> void:
	_face_sign = -1.0 if sign_x < 0.0 else 1.0


func _process(delta: float) -> void:
	if not _active and _float_bubbles.is_empty() and _pop_timer <= 0.0:
		return

	if _active:
		_phase += delta
		# Swell for 1.35s, then pop & launch a tiny rising bubble!
		if _phase >= 1.35:
			_phase = 0.0
			_pop_pos = Vector2(1.4 * _face_sign, -1.2)
			_pop_timer = 0.20
			_float_bubbles.append({
				"pos": Vector2(1.2 * _face_sign, -1.5),
				"vel": Vector2(3.5 * _face_sign, -10.5),
				"life": 0.0,
				"max_life": 0.95,
				"r": 2.0,
			})
			AudioManager.play_sfx("bubble_pop", 0.14, -16.0)

	if _pop_timer > 0.0:
		_pop_timer = maxf(0.0, _pop_timer - delta)

	for i in range(_float_bubbles.size() - 1, -1, -1):
		var b: Dictionary = _float_bubbles[i]
		b["life"] = float(b["life"]) + delta
		var p: Vector2 = b["pos"]
		var v: Vector2 = b["vel"]
		p += v * delta
		p.x += sin(float(b["life"]) * 7.0) * delta * 3.0
		b["pos"] = p
		if float(b["life"]) >= float(b["max_life"]):
			_float_bubbles.remove_at(i)

	visible = _active or not _float_bubbles.is_empty() or _pop_timer > 0.0
	queue_redraw()


func _draw() -> void:
	if _active:
		# Growing mouth bubble oscillating smoothly before popping
		var t := clampf(_phase / 1.35, 0.0, 1.0)
		var r := 1.1 + 2.3 * sin(t * PI * 0.5)
		var center := Vector2(1.2 * _face_sign, -0.6 - t * 0.8)
		draw_circle(center, r, Color(0.76, 0.93, 1.0, 0.52))
		draw_arc(center, r, 0.0, TAU, 14, Color(0.55, 0.82, 0.96, 0.82), 0.7)
		if r >= 1.5:
			draw_rect(Rect2(center.x - r * 0.45, center.y - r * 0.45, 1.0, 1.0), Color(1.0, 1.0, 1.0, 0.92))

	for b in _float_bubbles:
		var a := 1.0 - clampf(float(b["life"]) / float(b["max_life"]), 0.0, 1.0)
		var p: Vector2 = b["pos"]
		var r: float = b["r"]
		draw_circle(p, r, Color(0.80, 0.95, 1.0, 0.45 * a))
		draw_arc(p, r, 0.0, TAU, 12, Color(0.62, 0.86, 0.98, 0.75 * a), 0.6)
		draw_rect(Rect2(p.x - 0.5, p.y - 0.8, 1.0, 1.0), Color(1.0, 1.0, 1.0, 0.85 * a))

	if _pop_timer > 0.0:
		var p_t := 1.0 - (_pop_timer / 0.20)
		var spread := 1.5 + p_t * 3.5
		var p_a := 1.0 - p_t
		for dir in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var dp: Vector2 = _pop_pos + dir * spread
			draw_rect(Rect2(dp.x, dp.y, 1.0, 1.0), Color(0.95, 0.99, 1.0, 0.85 * p_a))
