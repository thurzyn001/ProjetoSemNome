extends Area2D
## Collectible ground drop that pops out and magnetically flies into the player.

var item_id: String = "wood"
var amount: int = 1

@onready var sprite: Sprite2D = $Sprite2D

var _velocity: Vector2 = Vector2.ZERO
var _z_height: float = 0.0
var _z_velocity: float = 0.0
var _age: float = 0.0
var _bob_offset: float = 0.0
var _target_player: Node2D = null


func setup(p_item_id: String, p_amount: int, launch_dir: Vector2) -> void:
	item_id = p_item_id
	amount = p_amount
	_velocity = launch_dir * randf_range(26.0, 48.0)
	_z_velocity = randf_range(55.0, 80.0)


func _ready() -> void:
	_bob_offset = randf() * TAU
	var data := Inventory.get_item_data(item_id)
	if data and data.icon:
		sprite.texture = data.icon
	scale = Vector2(0.75, 0.75)


func _physics_process(delta: float) -> void:
	_age += delta

	# Pop-out hop physics
	if _z_height > 0.0 or _z_velocity > 0.0:
		_z_height += _z_velocity * delta
		_z_velocity -= 240.0 * delta
		if _z_height <= 0.0:
			_z_height = 0.0
			_z_velocity = 0.0
			_velocity *= 0.25

	global_position += _velocity * delta
	_velocity = _velocity.move_toward(Vector2.ZERO, 140.0 * delta)

	# Gentle magnet toward player after short spawn grace period
	if _age >= 0.28:
		if _target_player == null or not is_instance_valid(_target_player):
			_target_player = get_tree().get_first_node_in_group("player") as Node2D
		if _target_player:
			var to_player := _target_player.global_position - global_position
			var dist := to_player.length()
			if dist < 10.0:
				var leftover := Inventory.add_item(item_id, amount)
				if leftover == 0:
					AudioManager.play_sfx("pickup", 0.08, -2.0)
					queue_free()
					return
			elif dist < 42.0:
				var pull_speed := lerpf(160.0, 65.0, dist / 42.0)
				global_position += to_player.normalized() * pull_speed * delta

	var bob := sin(_age * 5.0 + _bob_offset) * 1.2 if _z_height == 0.0 else 0.0
	sprite.position.y = -_z_height + bob
