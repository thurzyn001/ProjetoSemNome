class_name CritterButterfly
extends CritterBase
## Pastel butterfly that flutters lazily near trees, rocks, and grass, perches gently, and darts into hiding when startled.

const BUTTERFLY_SHEET := preload("res://assets/sprites/butterfly_sheet.png")
const PASTEL_TINTS := [
	Color(1.0, 0.92, 0.45, 1.0),
	Color(0.58, 0.88, 1.0, 1.0),
	Color(1.0, 0.72, 0.88, 1.0),
	Color(0.84, 0.75, 1.0, 1.0),
]

static var _shared_frames: SpriteFrames = null

enum State { FLUTTER, PERCH, FLEE }

var _sprite: AnimatedSprite2D
var _shadow: Sprite2D
var _state: int = State.FLUTTER
var _target_pos: Vector2
var _perch_node: Node2D = null
var _perch_kind: String = ""
var _state_timer: float = 0.0
var _z_height: float = 10.0
var _flap_phase: float = 0.0


func setup(pos: Vector2) -> void:
	position = pos
	_max_lifetime = randf_range(24.0, 42.0)


func _ready() -> void:
	z_index = 22
	_flap_phase = randf() * TAU
	_build_visuals()
	_sprite.modulate = PASTEL_TINTS[randi() % PASTEL_TINTS.size()]
	_pick_next_flutter_target()


func _build_visuals() -> void:
	if _shared_frames == null:
		_shared_frames = build_frames_from_sheet(BUTTERFLY_SHEET, [
			{"name": "fly", "row": 0, "cols": [0, 1, 2, 3], "fps": 11.0, "loop": true},
			{"name": "perch", "row": 1, "cols": [0, 1, 2, 3], "fps": 3.5, "loop": true},
		])

	_shadow = Sprite2D.new()
	var img := Image.create(5, 2, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.22, 0.16, 0.2, 0.25))
	_shadow.texture = ImageTexture.create_from_image(img)
	_shadow.z_index = -20
	add_child(_shadow)

	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = _shared_frames
	_sprite.scale = Vector2(0.88, 0.88)
	_sprite.position = Vector2(0.0, -_z_height)
	_sprite.play("fly")
	add_child(_sprite)


func _process(delta: float) -> void:
	super._process(delta)
	if _is_hiding:
		return

	_flap_phase += delta
	if not _is_fleeing and _get_player_fear_distance(62.0) < INF:
		_start_flee()
		return

	match _state:
		State.FLUTTER:
			var drift := Vector2(sin(_flap_phase * 3.1) * 8.0, cos(_flap_phase * 2.4) * 5.0)
			var step_target := _target_pos + drift * 0.2
			var prev := position
			position = position.move_toward(step_target, 30.0 * delta)
			_sprite.flip_h = step_target.x < prev.x
			var target_z := 11.0 + sin(_flap_phase * 5.0) * 3.0
			_z_height = lerpf(_z_height, target_z, minf(1.0, delta * 5.0))
			_sprite.position.y = -_z_height
			if position.distance_to(_target_pos) < 5.0:
				if _perch_node and is_instance_valid(_perch_node) and not (_perch_node is Harvestable and _perch_node._is_breaking):
					_enter_perch()
				else:
					_pick_next_flutter_target()
		State.PERCH:
			_state_timer -= delta
			if _perch_node and (not is_instance_valid(_perch_node) or (_perch_node is Harvestable and _perch_node._is_breaking)):
				_state_timer = 0.0
			if _state_timer <= 0.0:
				if _life_timer >= _max_lifetime:
					_start_hide_quietly()
				else:
					_perch_node = null
					_pick_next_flutter_target()
		State.FLEE:
			if _hide_target and is_instance_valid(_hide_target) and not (_hide_target is Harvestable and _hide_target._is_breaking):
				_target_pos = _butterfly_hide_pos(_hide_target, _hide_kind)
			position = position.move_toward(_target_pos, 78.0 * delta)
			_sprite.flip_h = _target_pos.x < position.x
			var goal_z := 14.0 if _hide_kind == "tree" else 5.0
			_z_height = lerpf(_z_height, goal_z, minf(1.0, delta * 9.0))
			_sprite.position.y = -_z_height
			if position.distance_to(_target_pos) < 5.0:
				_complete_hide_into(_hide_target, _hide_kind)


func _butterfly_hide_pos(node: Node2D, kind: String) -> Vector2:
	if kind == "tree":
		return node.global_position + Vector2(randf_range(-5.0, 5.0), -6.0)
	return node.global_position + Vector2(randf_range(-3.0, 3.0), -2.0)


func _pick_next_flutter_target() -> void:
	_state = State.FLUTTER
	_sprite.speed_scale = 1.0
	_sprite.play("fly")
	var nearby := _get_nearby_landmarks(position, 130.0)
	if not nearby.is_empty() and randf() < 0.72:
		var lm: Dictionary = nearby[randi() % nearby.size()]
		_perch_node = lm["node"]
		_perch_kind = lm["kind"]
		_target_pos = lm["pos"] + Vector2(randf_range(-4.0, 4.0), 0.0)
	else:
		_perch_node = null
		_perch_kind = ""
		_target_pos = position + Vector2(randf_range(-55.0, 55.0), randf_range(-40.0, 40.0))


func _enter_perch() -> void:
	_state = State.PERCH
	_state_timer = randf_range(2.0, 4.5)
	_z_height = 14.0 if _perch_kind == "tree" else (8.0 if _perch_kind == "rock" else 6.0)
	_sprite.position.y = -_z_height
	_sprite.speed_scale = 1.0
	_sprite.play("perch")


func _start_flee() -> void:
	_is_fleeing = true
	_show_alert(-_z_height - 9.0)
	var player := _get_player()
	var away := player.global_position if player else Vector2.INF
	var spot := _find_nearest_hide_spot(["tree", "grass", "rock"], 260.0, global_position, away)
	_begin_hide_move(spot)


func _start_hide_quietly() -> void:
	var spot := _find_nearest_hide_spot(["tree", "grass", "rock"], 220.0, global_position)
	_begin_hide_move(spot)


func _begin_hide_move(spot: Dictionary) -> void:
	_state = State.FLEE
	_perch_node = null
	if spot.is_empty():
		var player := _get_player()
		var dir := (global_position - player.global_position).normalized() if player else Vector2.UP
		_target_pos = position + dir * 70.0
		_hide_target = null
		_hide_kind = ""
	else:
		_hide_target = spot["node"]
		_hide_kind = spot["kind"]
		_target_pos = _butterfly_hide_pos(_hide_target, _hide_kind)
	_sprite.speed_scale = 1.6
	_sprite.play("fly")
