extends PixelMenu
class_name Cutscene

@export var text_label: RichTextLabel
@export_multiline() var cutscene_message = ""
var t: Tween
var line_index := -1
var lines: PackedStringArray
var _callback: Callable


func _ready() -> void:
	pass


func start_cutscene(message: String, callback: Callable) -> void:
	print("start_cutscene called; message length = ", message.length())
	cutscene_message = message
	_callback = callback
	start_anim()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		end_anim()
	elif event.is_action_pressed("dialog_next"):
		if text_label.visible_ratio < 1.0:
			if t and t.is_running():
				t.kill()
			text_label.visible_ratio = 1.0
			t = default_tween()
			queue_next_line()
		else:
			next_line()


func start_anim() -> void:
	if cutscene_message.length() == 0:
		return
	if t and t.is_running():
		t.kill()
	lines = cutscene_message.split("\n", false)
	line_index = -1
	next_line()


func next_line() -> void:
	if t and t.is_running():
		t.kill()
	line_index += 1
	if line_index >= lines.size():
		end_anim()
		return
	text_label.text = lines[line_index]
	text_label.visible_ratio = 0.0
	var reveal_time := clampf(text_label.get_total_character_count() / 45., 0.15, 1.0)
	t = default_tween()
	t.tween_property(text_label, "visible_ratio", 1.0, reveal_time)
	queue_next_line()


func queue_next_line() -> void:
	var reading_time := maxf(2.0, text_label.get_total_character_count() / 18.)
	t.tween_callback(next_line).set_delay(reading_time)


func end_anim() -> void:
	hide()
	_callback.call()
	queue_free()
