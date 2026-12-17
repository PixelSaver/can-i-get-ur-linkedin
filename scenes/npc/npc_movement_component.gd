extends Node
class_name NPCMovementComponent

@export var npc: NPC
@export var movement_speed := 100.
@export var can_warp := false
@export var can_stop := false
@export var can_nudge := true
@export var can_backoff := true
@export var can_avoid_walls := false
@export var move_timeout := 15.0
## Distance at which npc will slow down before arriving
@export var arrival_slowdown_distance := 50.
signal movement_ended(success: bool)

var _progress_origin: Vector2
var _stuck_time := 0.0
var _nudge_time := 0.0
var _nudge_dir := Vector2.ZERO
var _nudge_side := 1.0
var _backoff_direction := Vector2.ZERO
var _moving := false
var _watched_waypoint := Vector2.INF
var _best_distance := INF
var _no_progress_time := 0.0
var _move_elapsed := 0.0


func _ready() -> void:
	_progress_origin = npc.global_position


func move_to_position(target: Vector2) -> void:
	_moving = true
	_move_elapsed = 0.0
	_reset_progress_tracking()
	npc.nav_agent.target_position = target


func _reset_progress_tracking() -> void:
	_watched_waypoint = Vector2.INF
	_best_distance = INF
	_no_progress_time = 0.0
	_progress_origin = npc.global_position
	_stuck_time = 0.0
	_nudge_time = 0.0


func _end_move(success: bool) -> void:
	_moving = false
	# npc.linear_velocity = Vector2.ZERO
	npc.angular_velocity = 0.0
	movement_ended.emit(success)


func _physics_process(delta: float) -> void:
	if not _moving:
		return

	if npc.nav_agent.is_navigation_finished():
		_end_move(npc.nav_agent.is_target_reached())
		return

	_move_elapsed += delta
	if _move_elapsed >= move_timeout:
		_end_move(false)
		return

	var next_position = npc.nav_agent.get_next_path_position()
	var distance := npc.global_position.distance_to(next_position)

	if not next_position.is_equal_approx(_watched_waypoint):
		_watched_waypoint = next_position
		_best_distance = distance
		_no_progress_time = 0.0
	elif distance <= _best_distance - 3.0:
		_best_distance = distance
		_no_progress_time = 0.0
	else:
		_no_progress_time += delta
		if _no_progress_time >= 1.5:
			if _warp_ahead():
				return
			if can_stop:
				_end_move(false)
				return

	var direction := npc.global_position.direction_to(next_position)

	if _nudge_time > 0.0 and (can_nudge or can_backoff):
		if can_backoff and (not can_nudge or _nudge_time > 0.18):
			direction = _backoff_direction
		else:
			direction = _nudge_dir
		_nudge_time -= delta
	elif npc.global_position.distance_squared_to(_progress_origin) >= 9.0:
		_progress_origin = npc.global_position
		_stuck_time = 0.0
	else:
		_stuck_time += delta
		if _stuck_time >= 0.35 and direction != Vector2.ZERO and (can_nudge or can_backoff):
			_backoff_direction = -direction
			_nudge_dir = direction.orthogonal() * _nudge_side
			_nudge_side *= -1.0
			_nudge_time = (0.12 if can_backoff else 0.0) + (0.18 if can_nudge else 0.0)
			_stuck_time = 0.0
			_progress_origin = npc.global_position
			direction = _backoff_direction if can_backoff else _nudge_dir

	if can_avoid_walls and direction != Vector2.ZERO:
		var hit = KinematicCollision2D.new()

		if npc.test_move(npc.global_transform, direction * 6.0, hit):
			var normal := hit.get_normal()
			if direction.dot(normal) < 0.0:
				var along_wall := direction.slide(normal)
				if along_wall.length_squared() > 0.01:
					direction = (along_wall.normalized() + normal * 0.1).normalized()
				elif can_backoff:
					direction = normal

	var speed := movement_speed
	var path := npc.nav_agent.get_current_navigation_path()
	if not path.is_empty() and npc.nav_agent.get_current_navigation_path_index() == path.size() - 1:
		var remaining = npc.global_position.distance_to(path[-1])
		var t := clampf(remaining / maxf(arrival_slowdown_distance, 1.0), 0.0, 1.0)
		speed *= lerpf(0.0, 1., t)

	var desired_velocity := direction * speed
	npc.apply_central_force((desired_velocity - npc.linear_velocity) * npc.mass * 1.0)


func _warp_ahead() -> bool:
	if not can_warp:
		return false
	var path := npc.nav_agent.get_current_navigation_path()
	var index := npc.nav_agent.get_current_navigation_path_index()
	if index >= path.size():
		return false

	var landing := path[index]
	var remaining := 24.0
	for i in range(index + 1, path.size()):
		var segment := path[i] - landing
		var length := segment.length()
		if length > remaining:
			landing += segment * (remaining / length)
			break
		remaining -= length
		landing = path[i]

	if landing.distance_squared_to(npc.global_position) < 1.0:
		return false

	npc.linear_velocity = Vector2.ZERO
	npc.angular_velocity = 0.0
	npc.global_position = landing
	move_to_position(npc.nav_agent.target_position)
	return true
