extends Node2D
## Floating side stamina gauge next to the player with delayed white drain trail and auto-hide when full.

const BAR_WIDTH: float = 5.0
const BAR_HEIGHT: float = 16.0
const INNER_W: float = 3.0
const INNER_H: float = 14.0

var _current: float = 100.0
var _max_val: float = 100.0
var _trail: float = 100.0
var _exhausted: bool = false
var _trail_hold_timer: float = 0.0
var _full_hold_timer: float = 0.0
var _alpha: float = 0.0
var _pulse_time: float = 0.0
var _flash_timer: float = 0.0


func _ready() -> void:
	visible = false
	modulate.a = 0.0


func set_stamina(current: float, max_value: float, exhausted: bool) -> void:
	var prev := _current
	_max_val = maxf(1.0, max_value)
	_current = clampf(current, 0.0, _max_val)
	_exhausted = exhausted

	var drop := prev - _current
	if drop > 0.01:
		_full_hold_timer = 0.0
		if drop >= 2.0:
			# Discrete cost (jump, swing, hit): pause white bar briefly before catching up
			_trail_hold_timer = 0.22
		elif _trail_hold_timer <= 0.0:
			_trail_hold_timer = 0.08
	elif _current >= _trail:
		_trail = _current
	queue_redraw()


func trigger_exhausted_flash() -> void:
	_flash_timer = 0.28
	_full_hold_timer = 0.0
	_alpha = maxf(_alpha, 0.9)
	visible = true
	queue_redraw()


func _process(delta: float) -> void:
	var changed := false

	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		changed = true

	if _trail > _current:
		if _trail_hold_timer > 0.0:
			_trail_hold_timer = maxf(0.0, _trail_hold_timer - delta)
		else:
			var diff := _trail - _current
			var catch_speed := maxf(14.0, diff * 4.5)
			_trail = move_toward(_trail, _current, catch_speed * delta)
		changed = true
	elif _trail < _current:
		_trail = _current
		changed = true

	var active := _current < (_max_val - 0.05) or _exhausted or (_trail > _current + 0.1) or _flash_timer > 0.0
	if active:
		_full_hold_timer = 0.65
		if _alpha < 1.0:
			_alpha = minf(1.0, _alpha + delta * 12.0)
			visible = true
			changed = true
	else:
		if _full_hold_timer > 0.0:
			_full_hold_timer = maxf(0.0, _full_hold_timer - delta)
		elif _alpha > 0.0:
			_alpha = maxf(0.0, _alpha - delta * 3.5)
			if _alpha <= 0.01:
				_alpha = 0.0
				visible = false
			changed = true

	if _exhausted and visible:
		_pulse_time += delta * 9.0
		changed = true
	else:
		_pulse_time = 0.0

	if changed:
		modulate.a = _alpha
		queue_redraw()


func _draw() -> void:
	if _alpha <= 0.01:
		return

	# Outer border + inner dark track
	var border_col := Color(0.18, 0.11, 0.15, 0.94)
	if _flash_timer > 0.0:
		border_col = Color(1.0, 0.45, 0.45, 0.98)
	draw_rect(Rect2(0.0, 0.0, BAR_WIDTH, BAR_HEIGHT), border_col)
	draw_rect(Rect2(1.0, 1.0, INNER_W, INNER_H), Color(0.10, 0.07, 0.09, 0.95))

	# Delayed white drain bar behind active bar
	var trail_ratio := clampf(_trail / _max_val, 0.0, 1.0)
	var trail_h := INNER_H * trail_ratio
	if trail_h > 0.1:
		draw_rect(Rect2(1.0, 1.0 + INNER_H - trail_h, INNER_W, trail_h), Color(1.0, 0.99, 0.95, 0.95))

	# Color-changing stamina fill
	var ratio := clampf(_current / _max_val, 0.0, 1.0)
	var fill_h := INNER_H * ratio
	if fill_h > 0.1:
		var c_full := Color(0.42, 0.88, 0.48, 1.0)
		var c_mid := Color(0.98, 0.82, 0.32, 1.0)
		var c_low := Color(0.94, 0.35, 0.36, 1.0)
		var fill_col := c_mid.lerp(c_full, (ratio - 0.5) / 0.5) if ratio >= 0.5 else c_low.lerp(c_mid, ratio / 0.5)
		if _exhausted:
			var blink := 0.5 + 0.5 * sin(_pulse_time)
			fill_col = fill_col.lerp(Color(1.0, 0.55, 0.55, 1.0), blink * 0.55)
		draw_rect(Rect2(1.0, 1.0 + INNER_H - fill_h, INNER_W, fill_h), fill_col)
