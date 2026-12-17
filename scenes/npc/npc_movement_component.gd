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
var _recovery_waypoint := Vector2.INF
var _backoff_direction := Vector2.ZERO
var _moving := false
var _watched_waypoint := Vector2.INF
var _best_distance := INF
var _no_progress_time := 0.0
var _move_elapsed := 0.0
var _safe_velocity := Vector2.ZERO
var _has_safe_velocity := false
var _submitted_avoidance_velocity := false
var _wander_timer := 0.0
var _is_wandering := false
var _wander_dir := Vector2.ZERO


func _ready() -> void:
	_progress_origin = npc.global_position
	npc.nav_agent.velocity_computed.connect(_apply_safe_velocity)


func move_to_position(target: Vector2) -> void:
	_moving = true
	_move_elapsed = 0.0
	_recovery_waypoint = Vector2.INF
	_has_safe_velocity = false
	_submitted_avoidance_velocity = false
	_reset_progress_tracking()
	npc.nav_agent.target_position = target


func wander(wander_time: float) -> void:
	_wander_dir = Vector2.from_angle(randf() * PI * 2)
	_is_wandering = true
	await get_tree().create_timer(wander_time).timeout
	_end_move(true)


func _reset_progress_tracking() -> void:
	_watched_waypoint = Vector2.INF
	_best_distance = INF
	_no_progress_time = 0.0
	_progress_origin = npc.global_position
	_stuck_time = 0.0
	_nudge_time = 0.0
	_is_wandering = false
	_wander_dir = Vector2.ZERO
	_wander_timer = 0.0


func _end_move(success: bool) -> void:
	_moving = false
	_submitted_avoidance_velocity = false
	if npc.nav_agent.avoidance_enabled:
		npc.nav_agent.velocity = Vector2.ZERO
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

	if _wander_dir.length() > .01:
		_wander_dir = _wander_dir.rotated(randf() * .5)
		self._apply_safe_velocity(_wander_dir * movement_speed * randfn(1, 0.2))

	var next_position = npc.nav_agent.get_next_path_position()
	var distance := npc.global_position.distance_to(next_position)
	var direction := npc.global_position.direction_to(next_position)
	# Recovery deliberately steers off the path, so let an active maneuver finish.
	var yielding := (
		npc.nav_agent.avoidance_enabled
		and _nudge_time <= 0.0
		and (not _has_safe_velocity or _safe_velocity.dot(direction) < 3.0)
	)

	if yielding:
		_reset_progress_tracking()
	elif not next_position.is_equal_approx(_watched_waypoint):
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

	if _nudge_time > 0.0 and (can_nudge or can_backoff):
		if can_backoff and (not can_nudge or _nudge_time > 0.18):
			direction = _backoff_direction
		else:
			direction = _nudge_dir
		_nudge_time -= delta
	elif yielding or npc.global_position.distance_squared_to(_progress_origin) >= 9.0:
		_progress_origin = npc.global_position
		_stuck_time = 0.0
	elif not next_position.is_equal_approx(_recovery_waypoint):
		_stuck_time += delta
		if _stuck_time >= 0.35 and direction != Vector2.ZERO and (can_nudge or can_backoff):
			# Don't repeat the same recovery until the path advances or the move is retried.
			_recovery_waypoint = next_position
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
	if npc.nav_agent.avoidance_enabled:
		_submitted_avoidance_velocity = true
		npc.nav_agent.velocity = desired_velocity
	else:
		_has_safe_velocity = false
		_apply_steering_force(desired_velocity)


func _apply_safe_velocity(safe_velocity: Vector2) -> void:
	if not _moving or not _submitted_avoidance_velocity:
		return
	_submitted_avoidance_velocity = false
	_safe_velocity = safe_velocity
	_has_safe_velocity = true
	_apply_steering_force(safe_velocity)


func _apply_steering_force(velocity: Vector2) -> void:
	npc.apply_central_force((velocity - npc.linear_velocity) * npc.mass)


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
