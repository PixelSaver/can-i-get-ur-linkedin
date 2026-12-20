@tool
extends InteractibleBody
class_name NPC
enum Accessory {
	ALL_ACCESSORIES,
	ANTENNAE,
	AVIATORS,
	BANDANA,
	BOW_BLUE,
	BOW_GREEN,
	BOW_PINK,
	BOWLHAT_GRAY,
	BOWLHAT_RED,
	CAT_EARS,
	CROWN,
	DAISIES,
	FLOWERS,
	HAT,
	HEADPHONES,
	PARTYHAT_BLUE,
	WIZARD,
}
const ACCESSORIES: Dictionary[Accessory, Texture2D] = {
	Accessory.ALL_ACCESSORIES:
	preload("res://assets/characters/master-npc-char/all accessories.png"),
	Accessory.ANTENNAE: preload("res://assets/characters/master-npc-char/antannae.png"),
	Accessory.AVIATORS: preload("res://assets/characters/master-npc-char/aviators.png"),
	Accessory.BANDANA: preload("res://assets/characters/master-npc-char/bandana.png"),
	Accessory.BOW_BLUE: preload("res://assets/characters/master-npc-char/bow-blue.png"),
	Accessory.BOW_GREEN: preload("res://assets/characters/master-npc-char/bow-green.png"),
	Accessory.BOW_PINK: preload("res://assets/characters/master-npc-char/bow-pink.png"),
	Accessory.BOWLHAT_GRAY: preload("res://assets/characters/master-npc-char/bowlhat-gray.png"),
	Accessory.BOWLHAT_RED: preload("res://assets/characters/master-npc-char/bowlhat-red.png"),
	Accessory.CAT_EARS: preload("res://assets/characters/master-npc-char/cat-ears.png"),
	Accessory.CROWN: preload("res://assets/characters/master-npc-char/crown.png"),
	Accessory.DAISIES: preload("res://assets/characters/master-npc-char/daisies.png"),
	Accessory.FLOWERS: preload("res://assets/characters/master-npc-char/flowers.png"),
	Accessory.HAT: preload("res://assets/characters/master-npc-char/hat.png"),
	Accessory.HEADPHONES: preload("res://assets/characters/master-npc-char/headphones.png"),
	Accessory.PARTYHAT_BLUE: preload("res://assets/characters/master-npc-char/partyhat-blue.png"),
	Accessory.WIZARD: preload("res://assets/characters/master-npc-char/wizard.png"),
}

const LOG_NPC_THINKING := true
const BUMPED_PLAYER: DialogueResource = preload("res://assets/dialog/bumped_player.dialogue")
const BUMP_CONTACT_SECONDS := 1.0
const BUMP_COOLDOWN_MSEC := 4000
@export var worn_accessories: Array[Accessory] = []:
	set(val):
		worn_accessories = val
		_apply_appearance()
@export var accessory_parent: Node2D

#TODO apply clothing to the lil buds
# @export var wear_clothing := false:
# 	set(val):
# 		wear_clothing = val
# 		_apply_appearance()
@export var npc_id := -1
@export var nav_agent: NavigationAgent2D
@export var state_machine: NPCStateMachine
# var _thought_bubble: ThoughtBubble
var _bump_timers: Dictionary[int, SceneTreeTimer] = {}
var _next_bump_msec := 0
var memory: NPCMemory
var _last_direction := Vector2.DOWN
var _accessory_sprites: Array[Sprite2D] = []
var t: Tween
var _is_focused_npc := false


func _ready() -> void:
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)
		body_exited.connect(_on_body_exited)
		RelationshipManager.friendship_changed.connect(_on_friendship_changed)
		PromiseManager.promise_started.connect(_on_promise)
		PromiseManager.promise_progressed.connect(_on_promise)
		PromiseManager.promise_resolved.connect(_on_promise)
	_apply_appearance()
	var animated_sprite := sprite as AnimatedSprite2D
	if not is_instance_valid(animated_sprite):
		return
	animated_sprite.animation_changed.connect(_sync_sprite_shader)
	animated_sprite.frame_changed.connect(_sync_sprite_shader)


func add_accessory(a: Accessory) -> void:
	if not worn_accessories.has(a):
		worn_accessories.append(a)
		_apply_appearance()


func clear_accessories() -> void:
	worn_accessories.clear()
	_apply_appearance()


func _apply_appearance() -> void:
	var animated_sprite := sprite as AnimatedSprite2D
	if not is_node_ready() or not is_instance_valid(animated_sprite):
		return

	for overlay in _accessory_sprites:
		overlay.hide()
		overlay.queue_free()
	_accessory_sprites.clear()

	for accessory in worn_accessories:
		var overlay := Sprite2D.new()
		overlay.texture = ACCESSORIES[accessory]
		accessory_parent.add_child(overlay)
		_accessory_sprites.append(overlay)


func _on_promise(p: Promise) -> void:
	_is_focused_npc = p.is_active() and not p.is_finished() and p.get_target_npc_id() == npc_id
	set_tint(Tint.YELLOW if _is_focused_npc else Tint.WHITE)


func set_highlight(do_highlight: bool = false, tint: Tint = Tint.WHITE) -> void:
	super(do_highlight, Tint.YELLOW if _is_focused_npc else tint)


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

	var flip_h := facing.ends_with("right") and _last_direction.x < 0.0
	animated_sprite.flip_h = flip_h
	for overlay in _accessory_sprites:
		overlay.flip_h = flip_h
	var animation_name := StringName(("walk-" if moving else "idle-") + facing)
	if animated_sprite.animation != animation_name or not animated_sprite.is_playing():
		animated_sprite.play(animation_name)
	animated_sprite.speed_scale = maxf(1.0, self.linear_velocity.length() / 50.0)

	# the accessory stuff
	var f := animated_sprite.frame
	if moving:
		accessory_parent.position.y = 1 if f % 2 == 0 else 0
	else:
		accessory_parent.position.y = 1 if f == 1 or f == 2 else 0


func initialize_npc(mem: NPCMemory) -> void:
	if mem == null:
		push_warning("No registered NPC memory for character id")
		return
	if state_machine == null:
		push_error("NPC %s is missing it's state machine" % self.name)
		return
	memory = mem
	worn_accessories = mem.character.worn_accessories.duplicate()
	npc_id = mem.character.id
	log_thinking("Ready to choose a task.")
	await get_tree().process_frame
	mem.populate_relationships()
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


func think(_cue: String, _interrupt: bool = false) -> void:
	return
	# @warning_ignore("unreachable_code")
	# if Engine.is_editor_hint() or (not interrupt and is_instance_valid(_thought_bubble)):
	# 	return
	# var line := await DialogueManager.get_next_dialogue_line(THOUGHTS, cue)
	# if line == null or not is_inside_tree():
	# 	return
	# if is_instance_valid(_thought_bubble):
	# 	if not interrupt:
	# 		return
	# 	_thought_bubble.queue_free()
	# _thought_bubble = Global.bubble(self, line.text)


## Writes NPC thoughts to the debug output.
func log_thinking(message: String) -> void:
	if LOG_NPC_THINKING and OS.is_debug_build() and not Engine.is_editor_hint():
		print("[NPC %s | %s] %s" % [npc_id, name, message])


func interact() -> void:
	if not can_interact or Global.has_dialog:
		return
	var balloon = Global.start_npc_dialogue(npc_id, Global.SMALL_TALK_DIALOG)
	if balloon == null:
		return
	state_machine.hold_movement()
	can_interact = false
	set_highlight(false)
	await balloon.dialogue_ended
	state_machine.resume_movement()
	await get_tree().create_timer(randfn(5, 0.4)).timeout
	can_interact = true
	if is_instance_valid(Global.player) and Global.player.focused == self:
		set_highlight(true)
