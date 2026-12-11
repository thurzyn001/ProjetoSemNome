extends Node2D
## Populates and gently respawns breakable trees and rocks across the land.

const TREE_SCENE := preload("res://scenes/tree.tscn")
const ROCK_SCENE := preload("res://scenes/rock.tscn")
const GRASS_TUFT_SCENE := preload("res://scenes/grass_tuft.tscn")

@export var target_trees: int = 24
@export var target_rocks: int = 18
@export var target_grass_tufts: int = 18
@export var spawn_half_extent: float = 430.0
@export var min_spacing: float = 34.0
@export var grass_min_spacing: float = 56.0
@export var player_safe_radius: float = 48.0

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 20261211
	_spawn_initial_resources()


func _spawn_initial_resources() -> void:
	for _i in range(target_trees):
		_try_spawn("tree")
	for _i in range(target_rocks):
		_try_spawn("rock")
	for _i in range(target_grass_tufts):
		_try_spawn_grass()


func _try_spawn_grass() -> void:
	for _attempt in range(25):
		var pos := Vector2(
			_rng.randf_range(-spawn_half_extent, spawn_half_extent),
			_rng.randf_range(-400.0, spawn_half_extent)
		)
		if absf(pos.x) < 38.0 and pos.y < -315.0:
			continue
		var blocked := false
		for child in get_children():
			if child is Node2D and child.position.distance_to(pos) < grass_min_spacing:
				blocked = true
				break
		if not blocked:
			var tuft := GRASS_TUFT_SCENE.instantiate()
			tuft.position = pos
			add_child(tuft)
			return


func _try_spawn(kind: String) -> void:
	var pos := _find_free_position()
	if pos == Vector2.INF:
		return

	var scene := TREE_SCENE if kind == "tree" else ROCK_SCENE
	var node: Harvestable = scene.instantiate()
	node.position = pos
	node.destroyed.connect(_on_resource_destroyed.bind(kind))
	add_child(node)


func _on_resource_destroyed(_node: Harvestable, kind: String) -> void:
	var timer := get_tree().create_timer(8.0)
	timer.timeout.connect(_try_spawn.bind(kind))


func _find_free_position() -> Vector2:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var player_pos := player.global_position if player else Vector2(8, 8)

	for _attempt in range(30):
		var candidate := Vector2(
			_rng.randf_range(-spawn_half_extent, spawn_half_extent),
			_rng.randf_range(-400.0, spawn_half_extent)
		)
		if absf(candidate.x) < 38.0 and candidate.y < -315.0:
			continue
		if candidate.distance_to(player_pos) < player_safe_radius:
			continue

		var blocked := false
		for child in get_children():
			if child is Node2D and child.position.distance_to(candidate) < min_spacing:
				blocked = true
				break
		if not blocked:
			return candidate

	return Vector2.INF
