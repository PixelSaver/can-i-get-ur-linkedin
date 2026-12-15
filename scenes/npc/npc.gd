extends RigidBody2D
class_name NPC

@export var movement_speed := 100.
@export var nav_agent: NavigationAgent2D
signal nav_finished

var _progress_origin: Vector2
var _stuck_time := 0.0
var _nudge_time := 0.0
var _nudge_dir := Vector2.ZERO
var _nudge_side := 1.0
var _backoff_direction := Vector2.ZERO


func _ready() -> void:
	_progress_origin = global_position
	nav_finished.connect(
		func():
			if Global.player != null:
				move_to_position(Global.player.global_position)
	)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("2") and OS.is_debug_build():
		move_to_position(Global.player.global_position)


func move_to_position(target: Vector2) -> void:
	nav_agent.target_position = target


func _physics_process(delta: float) -> void:
	if nav_agent.is_navigation_finished():
		_progress_origin = global_position
		_stuck_time = 0.0
		_nudge_time = 0.0
		nav_finished.emit()

	var next_position = nav_agent.get_next_path_position()
	var direction := global_position.direction_to(next_position)

	if _nudge_time > 0.0:
		direction = _backoff_direction if _nudge_time > 0.18 else _nudge_dir
		_nudge_time -= delta
	elif global_position.distance_squared_to(_progress_origin) >= 9.0:
		_progress_origin = global_position
		_stuck_time = 0.0
	else:
		_stuck_time += delta
		if _stuck_time >= 0.35 and direction != Vector2.ZERO:
			_backoff_direction = -direction
			_nudge_dir = direction.orthogonal() * _nudge_side
			_nudge_side *= -1.0
			_nudge_time = 0.2 + randfn(0.0, 0.1)
			_stuck_time = 0.0
			_progress_origin = global_position
			direction = _backoff_direction

	if direction != Vector2.ZERO:
		var hit = KinematicCollision2D.new()

		if test_move(global_transform, direction * 6.0, hit):
			var normal := hit.get_normal()
			if direction.dot(normal) < 0.0:
				var along_wall := direction.slide(normal)
				if along_wall.length_squared() > 0.01:
					direction = (along_wall.normalized() + normal * 0.25).normalized()
				else:
					direction = normal
	var desired_velocity := direction * movement_speed
	self.apply_central_force((desired_velocity - linear_velocity) * mass * 1.0)
