class_name GrassTuft
extends Area2D
## Frame-by-frame pixel-art grass tuft with idle breeze, brush, and swirl animations.

const GRASS_SHEET := preload("res://assets/sprites/grass_tuft_sheet.png")

static var _shared_frames: SpriteFrames = null

@onready var anim_sprite: AnimatedSprite2D = $AnimatedSprite2D

var _cooldown: float = 0.0


func _ready() -> void:
	add_to_group("grass_tufts")
	anim_sprite.sprite_frames = _get_or_build_frames()
	anim_sprite.animation_finished.connect(_on_animation_finished)
	anim_sprite.play("idle")
	anim_sprite.frame = randi() % 4
	anim_sprite.speed_scale = randf_range(0.85, 1.15)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if _cooldown > 0.0:
		_cooldown -= delta


func _get_or_build_frames() -> SpriteFrames:
	if _shared_frames != null:
		return _shared_frames

	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	var cols: Array[AtlasTexture] = []
	for c in range(6):
		var atlas := AtlasTexture.new()
		atlas.atlas = GRASS_SHEET
		atlas.region = Rect2(c * 24, 0, 24, 24)
		cols.append(atlas)

	_add_anim(sf, "idle", cols, [0, 1, 0, 2], 4.2, true)
	_add_anim(sf, "brush", cols, [3, 1, 4, 2, 0], 13.0, false)
	_add_anim(sf, "whirl", cols, [3, 5, 4, 5, 3, 5, 4, 0], 14.0, false)

	_shared_frames = sf
	return _shared_frames


func _add_anim(sf: SpriteFrames, anim_name: StringName, cols: Array[AtlasTexture], indices: Array, fps: float, loop: bool) -> void:
	sf.add_animation(anim_name)
	sf.set_animation_speed(anim_name, fps)
	sf.set_animation_loop(anim_name, loop)
	for idx in indices:
		sf.add_frame(anim_name, cols[idx])


func _on_body_entered(body: Node2D) -> void:
	if _cooldown > 0.0:
		return
	_cooldown = 0.35
	anim_sprite.flip_h = body.global_position.x > global_position.x
	anim_sprite.speed_scale = 1.0
	anim_sprite.play("brush")
	AudioManager.play_sfx("grass_swish", 0.14, -7.0)


func gust_sway(dir_x: float, is_swirl: bool = false) -> void:
	if _cooldown > 0.0:
		return
	_cooldown = 0.70
	anim_sprite.flip_h = dir_x < 0.0
	anim_sprite.speed_scale = 1.0
	anim_sprite.play("whirl" if is_swirl else "brush")
	AudioManager.play_sfx("grass_swish", 0.12, -11.0)


func _on_animation_finished() -> void:
	if anim_sprite.animation != "idle":
		anim_sprite.flip_h = false
		anim_sprite.speed_scale = randf_range(0.85, 1.15)
		anim_sprite.play("idle")
