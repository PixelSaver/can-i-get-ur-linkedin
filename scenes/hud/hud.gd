extends CanvasLayer
class_name HUD

@export_subgroup("Nodes")
@export var friendship_label: RichTextLabel
@export var time_label: RichTextLabel
@export_group("Hud tweaks")
## Length of one day in seconds
@export_range(0., 3600,) var length_of_day: float = 30
var _feedback := ""
var _feedback_time := 0.

var _day_timer := 0.0
var _current_day := 0:
	set(val):
		if _current_day == val:
			return
		_current_day = val
		SignalBus.day_changed.emit(val)
var current_hour := 0:
	set(val):
		if current_hour == val:
			return
		current_hour = val
		SignalBus.hour_changed.emit(val, _current_day)


func _ready() -> void:
	Global.hud = self
	RelationshipManager.friendship_changed.connect(_on_friendship_changed)
	PromiseManager.promise_started.connect(func(_p): update_friendship_label())
	PromiseManager.promise_progressed.connect(func(_p): update_friendship_label())
	PromiseManager.promise_resolved.connect(func(_p): update_friendship_label())
	SignalBus.day_changed.connect(func(_d): update_friendship_label())
	await get_tree().process_frame
	if is_instance_valid(Global.player):
		Global.player.focused_changed.connect(func(_x): update_friendship_label())
	update_friendship_label()


func _on_friendship_changed(id: int, old_value: int, new_value: int) -> void:
	var who := RelationshipManager.get_character(id)
	_feedback = "%s %+d (%d)" % [who.first_name, new_value - old_value, new_value]
	_feedback_time = 2.5
	update_friendship_label()


func update_friendship_label() -> void:
	var lines := PackedStringArray()
	var total := RelationshipManager.get_total_friendship()
	lines.append("total friendship: %d/%d" % [total, Global.goal])
	if _feedback_time > 0.:
		lines.append(_feedback)
	elif is_instance_valid(Global.player) and Global.player.focused is NPC:
		var mem := (Global.player.focused as NPC).memory
		if mem != null:
			lines.append("%s: %d" % [mem.character.first_name, mem.friendship])
	var p := PromiseManager.active_promise
	if p != null and not p.is_finished():
		lines.append("[font_size=10][/font_size]")
		lines.append("%s" % p.favor.display_name)
		lines.append("%s" % p.get_current_objective())
		if p.deadline_day == _current_day:
			lines.append("[color=tomato][shake level=3]due today![/shake][/color]")
		lines.append("due day %s" % (p.deadline_day + 1))
	var text := "\n".join(lines)
	friendship_label.text = text


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if not Global.has_dialog:
		_day_timer += delta
		if _feedback_time > 0:
			_feedback_time -= delta
			if _feedback_time <= 0:
				update_friendship_label()
	_current_day = floor(_day_timer / length_of_day)
	var day_progress = fmod(_day_timer, length_of_day) / length_of_day

	var hours = floori(day_progress * 24.)
	current_hour = hours + 1
	var hour_str = "%s%s" % [(hours + 11) % 12 + 1, "am" if hours < 12 else "pm"]
	var time_str = "day %d/%d, %s" % [_current_day + 1, Global.total_days, hour_str]
	time_label.text = time_str
