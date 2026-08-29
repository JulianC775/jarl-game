extends Node3D

const PLATFORM_SCENE := preload("res://scenes/platform.tscn")
const PLATFORM_SIZE := 2.5

@export var player_path: NodePath
@export var max_platforms := 6
@export var start_lifetime := 7.5
@export var min_lifetime := 2.8
## Seconds of play before the level reaches full difficulty.
@export var ramp_seconds := 100.0
## Fraction of the true jump reach we are willing to demand. Keeps every required
## jump comfortably inside what the player can actually do at walking speed.
@export var reach_safety := 0.88
## A platform needs at least this long left to count as somewhere worth jumping to.
@export var escape_min_life := 2.0
## Reachable platforms kept available at all times. Holding two means one ageing out
## never drops the count to zero, so the guarantee never even briefly lapses.
@export var min_escape_routes := 2
@export var start_height := 4.0

var _player: CharacterBody3D
var _gravity := 9.8
var _elapsed := 0.0
var _check_timer := 0.0
## The platform the player is standing on, and where it was. The position outlives
## the node, so a player mid-jump still has a valid origin to measure reach from.
var _anchor: Node = null
var _anchor_pos := Vector3.ZERO


func _ready() -> void:
	_player = get_node(player_path)
	_gravity = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
	_anchor_pos = Vector3(0.0, start_height, 0.0)
	_anchor = _add_platform(_anchor_pos, start_lifetime * 1.6)


func _physics_process(delta: float) -> void:
	_elapsed += delta
	_update_anchor()
	# Checked every frame, not on a timer: a reactive timer leaves the player with
	# nowhere to go for however long the timer has left to run.
	_ensure_escape()
	_check_timer -= delta
	if _check_timer > 0.0:
		return
	_check_timer = 0.12
	_top_up()


## Horizontal distance the player can cover in one jump while ending dy above the
## takeoff point. Derived from the player's own exported values, so retuning the
## character retunes the level with it.
func _reach_for_height(dy: float) -> float:
	var v: float = _player.jump_velocity
	var disc := v * v - 2.0 * _gravity * dy
	if disc <= 0.0:
		return 0.0
	var window := 2.0 * sqrt(disc) / _gravity
	return window * _player.walk_speed


func _is_reachable(from: Vector3, to: Vector3) -> bool:
	var allowed := _reach_for_height(to.y - from.y) * reach_safety
	if allowed <= 0.0:
		return false
	return Vector2(to.x - from.x, to.z - from.z).length() <= allowed


func _update_anchor() -> void:
	if not _player.is_on_floor():
		return
	var from: Vector3 = _player.global_position + Vector3.UP * 0.3
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 1.2)
	query.exclude = [_player.get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var col: Node = hit.get("collider")
	if col is Platform:
		_anchor = col
		_anchor_pos = col.global_position


## The core promise of the level: from wherever the player is standing there are
## always platforms they can reach that will outlast the jump.
func _ensure_escape() -> void:
	var routes := 0
	for p in _live_platforms():
		if p == _anchor or not p.is_viable(escape_min_life):
			continue
		if _is_reachable(_anchor_pos, p.global_position):
			routes += 1
	# One spawn per frame keeps it from bursting when several expire together.
	if routes < min_escape_routes:
		_spawn_from(_anchor_pos, true)


func _top_up() -> void:
	var live := _live_platforms()
	var guard := 0
	while live.size() < max_platforms and guard < max_platforms:
		guard += 1
		var origin := _anchor_pos
		if not live.is_empty():
			origin = live[randi() % live.size()].global_position
		_spawn_from(origin, false)
		live = _live_platforms()


func _spawn_from(origin: Vector3, urgent: bool) -> void:
	var d := _difficulty()
	# Urgent spawns sit closer in: this is the lifeline, not a stretch goal.
	var frac := lerpf(0.5, 0.8, d) if urgent else lerpf(0.65, 0.98, d)
	# A lifeline must stay viable long enough to actually be used. At full difficulty
	# the normal lifetime is barely above escape_min_life, which would make the
	# guarantee flicker in and out instead of holding.
	var life := maxf(_current_lifetime(), escape_min_life + 2.5) if urgent else -1.0
	for attempt in 18:
		var target_y := clampf(origin.y + randf_range(-1.2, 0.5), 2.5, 8.0)
		var allowed := _reach_for_height(target_y - origin.y) * reach_safety
		if allowed < PLATFORM_SIZE + 0.6:
			continue
		var dist := lerpf(PLATFORM_SIZE + 0.6, allowed, frac)
		var ang := randf() * TAU
		var pos := Vector3(origin.x + cos(ang) * dist, target_y, origin.z + sin(ang) * dist)
		if _too_close(pos):
			continue
		_add_platform(pos, life)
		return
	# Never leave the player stranded because spacing could not be satisfied.
	var fallback := _reach_for_height(0.0) * reach_safety * 0.55
	var a := randf() * TAU
	_add_platform(Vector3(origin.x + cos(a) * fallback, origin.y, origin.z + sin(a) * fallback), life)


func _too_close(pos: Vector3) -> bool:
	for p in _live_platforms():
		var q: Vector3 = p.global_position
		if Vector2(pos.x - q.x, pos.z - q.z).length() < PLATFORM_SIZE + 0.5:
			return true
	return false


func _add_platform(pos: Vector3, life := -1.0) -> Platform:
	var p: Platform = PLATFORM_SCENE.instantiate()
	# Set before add_child so the platform's _ready sees the right lifetime.
	p.lifetime = _current_lifetime() if life < 0.0 else life
	add_child(p)
	p.global_position = pos
	return p


func _live_platforms() -> Array:
	var out: Array = []
	for c in get_children():
		if c is Platform and not c.is_queued_for_deletion():
			out.append(c)
	return out


func _difficulty() -> float:
	return clampf(_elapsed / ramp_seconds, 0.0, 1.0)


func _current_lifetime() -> float:
	return lerpf(start_lifetime, min_lifetime, _difficulty())
