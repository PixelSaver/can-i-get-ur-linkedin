extends Node
class_name NPCMovementComponent

enum MoveMode { IDLE, NAVIGATE, WANDER, HOLD }
enum RecoveryPhase { NONE, BACKOFF, NUDGE }

var _mode := MoveMode.IDLE
var _resume_mode := MoveMode.IDLE
var _hold_anchor := Vector2.ZERO

var _recovery_phase := RecoveryPhase.NONE
var _recovery_time_left := 0.0
var _recovery_heading := Vector2.ZERO
var _navigation_elapsed := 0.0

var _wander_time_left := 0.0
var _wander_leg_time_left := 0.0

var _station_anchor: Marker2D

@export var npc: NPC
@export var movement_speed := 100.
@export_range(0.0, 1.0) var wander_speed_ratio := 0.5
@export var wander_radius := 80.0
@export var hold_radius := 10.
@export var hold_return_speed := 45.0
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
var _nudge_side := 1.0
var _recovery_waypoint := Vector2.INF

var _watched_waypoint := Vector2.INF
var _best_distance := INF
var _no_progress_time := 0.0
var _safe_velocity := Vector2.ZERO
var _has_safe_velocity := false
var _submitted_avoidance_velocity := false
var _submitted_velocity := Vector2.ZERO
var _sample_requested_velocity := Vector2.ZERO


func _ready() -> void:
	_progress_origin = npc.global_position
	npc.nav_agent.velocity_computed.connect(_apply_safe_velocity)


#region Public API
func move_to_position(target: Vector2) -> void:
	cancel_move()
	_set_command_mode(MoveMode.NAVIGATE)
	_navigation_elapsed = 0.0
	_recovery_waypoint = Vector2.INF
	_reset_progress_samples()
	npc.nav_agent.target_position = target


func wander(wander_time: float) -> void:
	cancel_move()
	_set_command_mode(MoveMode.WANDER)
	_wander_time_left = maxf(wander_time, 0.0)
	_wander_leg_time_left = 0.0


## Setting anchor so that npc walks back if pushed.
## Set it to null to clear
func set_anchor(anchor: Marker2D) -> void:
	_station_anchor = anchor


## Function to make npc stop and hold position
## so that they can talk
func hold_position() -> void:
	if _mode == MoveMode.HOLD:
		return
	_resume_mode = _mode
	_mode = MoveMode.HOLD
	_hold_anchor = npc.global_position
	_clear_avoidance_sample()


func release_hold() -> void:
	if _mode != MoveMode.HOLD:
		return
	_mode = _resume_mode
	_resume_mode = MoveMode.IDLE
	_clear_avoidance_sample()
	_reset_progress_samples()


## Delete current movement and reset
func cancel_move() -> void:
	_set_command_mode(MoveMode.IDLE)
	_recovery_phase = RecoveryPhase.NONE
	_recovery_time_left = 0.0
	_clear_avoidance_sample()

	if npc.nav_agent.avoidance_enabled:
		npc.nav_agent.velocity = Vector2.ZERO


func stop_move() -> void:
	var command := _resume_mode if _mode == MoveMode.HOLD else _mode
	if command == MoveMode.NAVIGATE or command == MoveMode.WANDER:
		_end_move(false)


#endregion


func _set_command_mode(next_mode: MoveMode) -> void:
	if _mode == MoveMode.HOLD:
		_resume_mode = next_mode
	else:
		_mode = next_mode


func _end_move(success: bool) -> void:
	cancel_move()
	npc.angular_velocity = 0.0
	movement_ended.emit(success)


#region Movement ticks


func _physics_process(delta: float) -> void:
	match _mode:
		MoveMode.IDLE:
			if is_instance_valid(_station_anchor):
				_steer_toward_anchor(_station_anchor.global_position)
				return
		MoveMode.HOLD:
			_tick_hold()
		MoveMode.WANDER:
			_tick_wander(delta)
		MoveMode.NAVIGATE:
			_navigation_elapsed += delta
			if _navigation_elapsed >= move_timeout:
				_end_move(false)
			elif _recovery_phase != RecoveryPhase.NONE:
				_tick_recovery(delta)
			else:
				_tick_follow_path(delta)


func _tick_hold() -> void:
	_steer_toward_anchor(_hold_anchor)


func _tick_follow_path(delta: float) -> void:
	var agent := npc.nav_agent
	if agent.is_navigation_finished():
		_end_move(agent.is_target_reached())
		return

	var waypoint := agent.get_next_path_position()
	var heading := npc.global_position.direction_to(waypoint)

	if (
		agent.avoidance_enabled
		and (not _has_safe_velocity or _is_yielding(_sample_requested_velocity, _safe_velocity))
	):
		_reset_progress_samples()
	elif _try_handle_stall(waypoint, heading, delta):
		return

	_steer(heading, _arrival_speed())


func _tick_recovery(delta: float) -> void:
	_recovery_time_left -= delta
	if _recovery_time_left <= 0.0:
		if _recovery_phase == RecoveryPhase.BACKOFF and can_nudge:
			_recovery_phase = RecoveryPhase.NUDGE
			_recovery_time_left = 0.18
		else:
			if _recovery_phase == RecoveryPhase.NUDGE:
				_nudge_side *= -1.0
			_recovery_phase = RecoveryPhase.NONE
			_reset_progress_samples()
			_clear_avoidance_sample()
			_tick_follow_path(delta)
			return

	if _recovery_phase == RecoveryPhase.BACKOFF:
		_steer(-_recovery_heading, movement_speed)
	else:
		_steer(_recovery_heading.orthogonal() * _nudge_side, movement_speed)


func _tick_wander(delta: float) -> void:
	_wander_time_left -= delta
	if _wander_time_left <= 0.0:
		_end_move(true)
		return
	#DEBUG
	var agent := npc.nav_agent
	var map := agent.get_navigation_map()
	if not map.is_valid() or NavigationServer2D.map_get_iteration_id(map) == 0:
		return

	_wander_leg_time_left -= delta
	if _wander_leg_time_left <= 0.0 or agent.is_navigation_finished():
		if not _pick_wander_destination(map):
			_end_move(false)
			return
		_wander_leg_time_left = 4.0

	var waypoint := agent.get_next_path_position()
	var heading := npc.global_position.direction_to(waypoint)
	_steer(heading, _arrival_speed() * wander_speed_ratio)


func _pick_wander_destination(map: RID) -> bool:
	var agent := npc.nav_agent
	var origin := npc.global_position
	var min_distance := maxf(16.0, agent.target_desired_distance + 1.0)
	if wander_radius < min_distance:
		return false

	for attempt in range(8):
		var direction := Vector2.from_angle(randf_range(-PI, PI))
		var candidate := origin + direction * randf_range(min_distance, wander_radius)
		var target := NavigationServer2D.map_get_closest_point(map, candidate)
		var distance := origin.distance_to(target)
		if distance < min_distance or distance > wander_radius:
			continue

		var path := NavigationServer2D.map_get_path(
			map, origin, target, true, agent.navigation_layers
		)
		if not path.is_empty() and path[-1].distance_to(target) <= 4.0:
			agent.target_position = target
			return true

	return false


#endregion


func _is_yielding(requested: Vector2, safe: Vector2) -> bool:
	var requested_speed := requested.length()
	if requested_speed < 3.0:
		return false

	var forward_speed := safe.dot(requested / requested_speed)
	return forward_speed < requested_speed * 0.25


## true means recovery, warp, or completion
func _try_handle_stall(waypoint: Vector2, heading: Vector2, delta: float) -> bool:
	var pos := npc.global_position
	var dist := pos.distance_to(waypoint)

	if not waypoint.is_equal_approx(_watched_waypoint):
		_watched_waypoint = waypoint
		_best_distance = dist
		_no_progress_time = 0.0
	elif dist <= _best_distance - 3.0:
		_best_distance = dist
		_no_progress_time = 0.0
	else:
		_no_progress_time += delta

	if _no_progress_time >= 1.5:
		if _warp_ahead():
			return true
		if can_stop:
			_end_move(false)
			return true

	if pos.distance_squared_to(_progress_origin) >= 9.0:
		_progress_origin = npc.global_position
		_stuck_time = 0.0
		return false

	if waypoint.is_equal_approx(_recovery_waypoint):
		return false

	_stuck_time += delta
	if _stuck_time < 0.35 or heading == Vector2.ZERO:
		return false
	if not (can_backoff or can_nudge):
		return false

	_begin_recovery(waypoint, heading)
	return true


func _begin_recovery(waypoint: Vector2, heading: Vector2) -> void:
	_recovery_waypoint = waypoint
	_recovery_heading = heading
	_stuck_time = 0.0
	_progress_origin = npc.global_position

	if can_backoff:
		_recovery_phase = RecoveryPhase.BACKOFF
		_recovery_time_left = 0.12
		_steer(-heading, movement_speed)
	else:
		_recovery_phase = RecoveryPhase.NUDGE
		_recovery_time_left = 0.18
		_steer(heading.orthogonal() * _nudge_side, movement_speed)


func _arrival_speed() -> float:
	var agent := npc.nav_agent
	var path := agent.get_current_navigation_path()
	if path.is_empty() or agent.get_current_navigation_path_index() != path.size() - 1:
		return movement_speed

	var remaining = npc.global_position.distance_to(path[-1])
	var slowdown_distance := maxf(arrival_slowdown_distance, 1.0)
	var t := clampf(remaining / slowdown_distance, 0.0, 1.0)
	return movement_speed * lerpf(0.0, 1., t)


func _steer(heading: Vector2, speed: float) -> void:
	var desired_velocity := _adjust_for_wall(heading) * speed
	if npc.nav_agent.avoidance_enabled:
		_submitted_velocity = desired_velocity
		_submitted_avoidance_velocity = true
		npc.nav_agent.velocity = desired_velocity
	else:
		_clear_avoidance_sample()
		_apply_steering_force(desired_velocity)


func _steer_toward_anchor(anchor_position: Vector2) -> void:
	var offset := anchor_position - npc.global_position
	var distance := offset.length()
	var outside := distance - hold_radius

	if outside <= 0.0:
		_steer(Vector2.ZERO, 0.0)
	else:
		var speed = minf(hold_return_speed, outside * 5.0)
		_steer(offset / distance, speed)


func _adjust_for_wall(heading: Vector2) -> Vector2:
	if not can_avoid_walls or heading == Vector2.ZERO:
		return heading

	var hit := KinematicCollision2D.new()
	if not npc.test_move(npc.global_transform, heading * 6.0, hit):
		return heading

	var normal := hit.get_normal()
	if heading.dot(normal) >= 0.0:
		return heading

	var along_wall := heading.slide(normal)
	if along_wall.length_squared() > 0.01:
		return (along_wall.normalized() + normal * 0.1).normalized()

	return normal if can_backoff else heading


func _reset_progress_samples() -> void:
	_watched_waypoint = Vector2.INF
	_best_distance = INF
	_no_progress_time = 0.0
	_progress_origin = npc.global_position
	_stuck_time = 0.0


func _clear_avoidance_sample() -> void:
	_submitted_avoidance_velocity = false
	_has_safe_velocity = false
	_safe_velocity = Vector2.ZERO
	_submitted_velocity = Vector2.ZERO
	_sample_requested_velocity = Vector2.ZERO


func _apply_safe_velocity(safe_velocity: Vector2) -> void:
	if not _submitted_avoidance_velocity:
		return
	if _mode == MoveMode.IDLE and not is_instance_valid(_station_anchor):
		return
	_submitted_avoidance_velocity = false
	_sample_requested_velocity = _submitted_velocity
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

	var target := npc.nav_agent.target_position
	npc.linear_velocity = Vector2.ZERO
	npc.angular_velocity = 0.0
	npc.global_position = landing
	_clear_avoidance_sample()
	_reset_progress_samples()
	npc.nav_agent.target_position = target
	return true
