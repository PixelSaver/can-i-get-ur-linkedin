@tool
extends InteractibleBody
class_name NPC

const LOG_NPC_THINKING := true
const THOUGHTS: DialogueResource = preload("res://assets/dialog/thoughts.dialogue")
const BUMPED_PLAYER: DialogueResource = preload("res://assets/dialog/bumped_player.dialogue")
const BUMP_CONTACT_SECONDS := 1.0
const BUMP_COOLDOWN_MSEC := 4000

@export var npc_id := -1
@export var nav_agent: NavigationAgent2D
@export var state_machine: NPCStateMachine
var _thought_bubble: ThoughtBubble
var _bump_timers: Dictionary[int, SceneTreeTimer] = {}
var _next_bump_msec := 0
var memory: NPCMemory
var _last_direction := Vector2.DOWN
var t: Tween


func _ready() -> void:
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)
		body_exited.connect(_on_body_exited)
	var animated_sprite := sprite as AnimatedSprite2D
	if not is_instance_valid(animated_sprite):
		return
	animated_sprite.animation_changed.connect(_sync_sprite_shader)
	animated_sprite.frame_changed.connect(_sync_sprite_shader)
	RelationshipManager.friendship_changed.connect(_on_friendship_changed)


func _on_friendship_changed(character_id: int, old_value: int, new_value: int) -> void:
	if character_id != npc_id or old_value == new_value:
		return
	if t and t.is_running():
		t.kill()
	t = create_tween().set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_IN_OUT)
	t.set_loops(2)
	if new_value > old_value:
		t.tween_property(sprite, "modulate", Color.MEDIUM_SEA_GREEN, 0.3)
		t.set_ease(Tween.EASE_IN_OUT)
		t.tween_property(sprite, "modulate", Color.WHITE, 0.3)
	else:
		t.tween_property(sprite, "modulate", Color.TOMATO, 0.3)
		t.set_ease(Tween.EASE_IN_OUT)
		t.tween_property(sprite, "modulate", Color.WHITE, 0.3)


func _process(delta: float) -> void:
	if not Engine.is_editor_hint():
		_sync_animation(linear_velocity)
	super(delta)


func _sync_animation(velocity: Vector2) -> void:
	var animated_sprite := sprite as AnimatedSprite2D
	if not is_instance_valid(animated_sprite):
		return

	var moving := velocity.length_squared() >= 3
	if moving:
		_last_direction = velocity.normalized()

	var angle := absf(_last_direction.angle_to(Vector2.DOWN))
	var facing: String
	if angle < PI / 8.0:
		facing = "front"
	elif angle < 3.0 * PI / 8.0:
		facing = "front-right"
	elif angle < 5.0 * PI / 8.0:
		facing = "right"
	elif angle < 7.0 * PI / 8.0:
		facing = "back-right"
	else:
		facing = "back"

	animated_sprite.flip_h = facing.ends_with("right") and _last_direction.x < 0.0
	var animation_name := StringName(("walk-" if moving else "idle-") + facing)
	if animated_sprite.animation != animation_name or not animated_sprite.is_playing():
		animated_sprite.play(animation_name)
	animated_sprite.speed_scale = maxf(1.0, self.linear_velocity.length() / 50.0)


func initialize_npc(mem: NPCMemory) -> void:
	if mem == null:
		push_warning("No registered NPC memory for character id")
		return
	if state_machine == null:
		push_error("NPC %s is missing it's state machine" % self.name)
		return
	memory = mem
	npc_id = mem.character.id
	log_thinking("Ready to choose a task.")
	state_machine.initialize_state_machine(mem)


func _on_body_entered(body: Node) -> void:
	if memory == null or not (body is Player or body is NPC):
		return
	var body_id := body.get_instance_id()
	var timer := get_tree().create_timer(BUMP_CONTACT_SECONDS, false, true)
	_bump_timers[body_id] = timer
	await timer.timeout
	if _bump_timers.get(body_id) != timer:
		return
	_bump_timers.erase(body_id)
	if not is_instance_valid(body) or not get_colliding_bodies().has(body):
		return
	var now := Time.get_ticks_msec()
	if now < _next_bump_msec:
		return
	_next_bump_msec = now + BUMP_COOLDOWN_MSEC
	think("bumped", true)
	if body is Player:
		var b := Global.start_npc_dialogue(npc_id, BUMPED_PLAYER)
		if not b:
			return
		state_machine.hold_movement()
		b.dialogue_ended.connect(func(_r): state_machine.resume_movement())


func _on_body_exited(body: Node) -> void:
	_bump_timers.erase(body.get_instance_id())


func think(cue: String, interrupt: bool = false) -> void:
	return
	@warning_ignore("unreachable_code")
	if Engine.is_editor_hint() or (not interrupt and is_instance_valid(_thought_bubble)):
		return
	var line := await DialogueManager.get_next_dialogue_line(THOUGHTS, cue)
	if line == null or not is_inside_tree():
		return
	if is_instance_valid(_thought_bubble):
		if not interrupt:
			return
		_thought_bubble.queue_free()
	_thought_bubble = Global.bubble(self, line.text)


## Writes NPC thoughts to the debug output.
func log_thinking(message: String) -> void:
	if LOG_NPC_THINKING and OS.is_debug_build() and not Engine.is_editor_hint():
		print("[NPC %s | %s] %s" % [npc_id, name, message])


func interact() -> void:
	super()
	var balloon = Global.start_npc_dialogue(npc_id, Global.SMALL_TALK_DIALOG)
	if balloon == null:
		return
	state_machine.hold_movement()
	balloon.dialogue_ended.connect(
		func(_res: DialogueResource) -> void: state_machine.resume_movement()
	)
