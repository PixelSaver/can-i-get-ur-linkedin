extends CanvasLayer
class_name HUD

@export_subgroup("Nodes")
@export var friendship_label: RichTextLabel
@export var time_label: RichTextLabel
@export_group("Hud tweaks")
## Length of one day in seconds
@export_range(0., 3600,) var length_of_day: float = 30

var _day_timer := 0.0
var _current_day := 0:
	set(val):
		if _current_day == val:
			return
		_current_day = val
		SignalBus.day_changed.emit(val)


func _ready() -> void:
	Global.hud = self
	RelationshipManager.friendship_changed.connect(func(_x, _y, _z): update_friendship_label())
	await get_tree().create_timer(1.0).timeout
	update_friendship_label()


func update_friendship_label() -> void:
	friendship_label.text = (
		"Total Friendship: %d/%d" % [RelationshipManager.get_total_friendship(), Global.goal]
	)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	_day_timer += delta
	_current_day = floor(_day_timer / length_of_day)
	var day_progress = fmod(_day_timer, length_of_day) / length_of_day

	var hours = floori(day_progress * 24.)
	var hour_str = "%s%s" % [(hours + 11) % 12 + 1, "am" if hours < 12 else "pm"]
	var time_str = "Day %d/%d, %s" % [_current_day + 1, Global.total_days, hour_str]
	time_label.text = time_str
