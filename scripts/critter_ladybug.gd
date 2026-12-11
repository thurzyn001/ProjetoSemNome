class_name CritterLadybug
extends CritterBase
## Plump pixel-art ladybug that crawls near rocks and grass tufts, occasionally flutters between plants, and hides when startled.

const LADYBUG_SHEET := preload("res://assets/sprites/ladybug_sheet.png")
static var _shared_frames: SpriteFrames = null

enum State { WALK, PAUSE, FLY_HOP, FLEE }

var _sprite: AnimatedSprite2D
var _state: int = State.WALK
var _target_pos: Vector2
var _home_center: Vector2
var _state_timer: float = 0.0
var _z_height: float = 0.0
var _hop_start: Vector2
var _hop_time: float = 0.0
var _hop_dur: float = 0.6


func setup(pos: Vector2) -> void:
	position = pos
	_home_center = pos
	_max_lifetime = randf_range(22.0, 38.0)


func _ready() -> void:
	scale = Vector2(0.85, 0.85)
	_build_visuals()
	_pick_roam_target()


func _build_visuals() -> void:
	if _shared_frames == null:
		_shared_frames = build_frames_from_sheet(LADYBUG_SHEET, [
			{"name": "walk", "row": 0, "cols": [0, 1, 2, 3], "fps": 9.0, "loop": true},
			{"name": "fly", "row": 1, "cols": [0, 1, 2, 3], "fps": 15.0, "loop": true},
		])
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = _shared_frames
	_sprite.position = Vector2(0.0, -3.0)
	_sprite.play("walk")
	add_child(_sprite)


func _process(delta: float) -> void:
	super._process(delta)
	if _is_hiding:
		return

	if not _is_fleeing and _get_player_fear_distance(54.0) < INF:
		_start_flee()
		return

	match _state:
		State.WALK:
			var prev := position
			position = position.move_toward(_target_pos, 18.0 * delta)
			_sprite.flip_h = _target_pos.x < prev.x
			if position.distance_to(_target_pos) < 1.5:
				_state = State.PAUSE
				_state_timer = randf_range(1.0, 2.5)
				_sprite.pause()
		State.PAUSE:
			_state_timer -= delta
			if _state_timer <= 0.0:
				if _life_timer >= _max_lifetime:
					_start_hide_quietly()
				elif randf() < 0.35:
					_start_fly_hop()
				else:
					_pick_roam_target()
		State.FLY_HOP:
			_hop_time += delta
			var t := clampf(_hop_time / _hop_dur, 0.0, 1.0)
			position = _hop_start.lerp(_target_pos, t)
			_z_height = sin(t * PI) * 8.0
			_sprite.position.y = -3.0 - _z_height
			if t >= 1.0:
				_z_height = 0.0
				_sprite.position.y = -3.0
				_state = State.PAUSE
				_state_timer = randf_range(0.9, 2.0)
				_sprite.play("walk")
				_sprite.pause()
		State.FLEE:
			if _hide_target and is_instance_valid(_hide_target) and not (_hide_target is Harvestable and _hide_target._is_breaking):
				_target_pos = _hide_anchor_for(_hide_target, _hide_kind)
			position = position.move_toward(_target_pos, 72.0 * delta)
			_sprite.flip_h = _target_pos.x < position.x
			_z_height = lerpf(_z_height, 5.0, minf(1.0, delta * 10.0))
			_sprite.position.y = -3.0 - _z_height
			if position.distance_to(_target_pos) < 4.0:
				_complete_hide_into(_hide_target, _hide_kind)


func _pick_roam_target() -> void:
	_state = State.WALK
	var nearby := _get_nearby_landmarks(_home_center, 70.0)
	if not nearby.is_empty() and randf() < 0.65:
		var lm: Dictionary = nearby[randi() % nearby.size()]
		_target_pos = lm["pos"] + Vector2(randf_range(-14.0, 14.0), randf_range(-10.0, 10.0))
	else:
		_target_pos = _home_center + Vector2(randf_range(-24.0, 24.0), randf_range(-18.0, 18.0))
	_sprite.play("walk")


func _start_fly_hop() -> void:
	_state = State.FLY_HOP
	_hop_start = position
	var nearby := _get_nearby_landmarks(position, 90.0)
	if not nearby.is_empty():
		var lm: Dictionary = nearby[randi() % nearby.size()]
		_target_pos = lm["pos"] + Vector2(randf_range(-10.0, 10.0), randf_range(-6.0, 8.0))
	else:
		_target_pos = position + Vector2(randf_range(-28.0, 28.0), randf_range(-20.0, 20.0))
	_hop_time = 0.0
	_hop_dur = clampf(position.distance_to(_target_pos) / 48.0, 0.35, 1.1)
	_sprite.flip_h = _target_pos.x < position.x
	_sprite.play("fly")


func _start_flee() -> void:
	_is_fleeing = true
	_show_alert(-10.0)
	var player := _get_player()
	var away := player.global_position if player else Vector2.INF
	var spot := _find_nearest_hide_spot(["grass", "rock", "tree"], 240.0, global_position, away)
	_begin_hide_move(spot)


func _start_hide_quietly() -> void:
	var spot := _find_nearest_hide_spot(["grass", "rock", "tree"], 180.0, global_position)
	_begin_hide_move(spot)


func _begin_hide_move(spot: Dictionary) -> void:
	_state = State.FLEE
	if spot.is_empty():
		var player := _get_player()
		var dir := (global_position - player.global_position).normalized() if player else Vector2.RIGHT
		_target_pos = position + dir * 48.0
		_hide_target = null
		_hide_kind = ""
	else:
		_hide_target = spot["node"]
		_hide_kind = spot["kind"]
		_target_pos = spot["pos"]
	_sprite.play("fly")
