extends PixelMenu
class_name StartScreen

@export var buttons: Array[CustomButton]
@export var name_edit: LineEdit
@export var bio_edit: TextEdit
@export var settings_tweenable: Tweenable
@export_multiline() var intro_cutscene := ""
var all_t: Array[Tweenable] = []
var t: Tween


func _ready() -> void:
	all_t = get_all_tweenables(self)
	for but in buttons:
		but.pressed.connect(_on_button_pressed.bind(but.name))
	name_edit.text_changed.connect(_on_text_changed)
	settings_tweenable.tween_value = 0.5


func _on_text_changed(new_string: String) -> void:
	Global.player_name = new_string


func _on_button_pressed(_name: String) -> void:
	match _name.to_lower():
		"play":
			var cutscene: Cutscene = Global.go_to_scene(Global.Scene.CUTSCENE)
			cutscene.start_cutscene(intro_cutscene, func(): Global.go_to_scene(Global.Scene.MAIN))
		"settings":
			if t and t.is_running():
				t.kill()
			t = default_tween()
			t.tween_property(settings_tweenable, "tween_value", 1.0, 0.5)
		"customize":
			if t and t.is_running():
				t.kill()
			t = default_tween()
			t.tween_property(settings_tweenable, "tween_value", 0.0, 0.5)
		"credits":
			var credits: Cutscene = Global.go_to_scene(Global.Scene.CUTSCENE)
			credits.start_cutscene(
				"""can i get ur linkedin - PixelSaver & Ofknee
				art and UI - LimeZu, ToffeeCraft
				fonts - Linternet, Erytau
				SFX - Case Portman
				made with Godot and Dialogue Manager""",
				func(): Global.go_to_scene(Global.Scene.START)
			)
		"quit":
			get_tree().quit()
		"settingsback", "customizeback":
			if t and t.is_running():
				t.kill()
			t = default_tween()
			t.tween_property(settings_tweenable, "tween_value", 0.5, 0.5)
		_:
			push_warning("PixelMenu(%s) failed to find button name <%s>" % [self, _name])


func start_anim() -> void:
	t = default_tween()
	self.modulate.a = 0.0
	t.tween_property(self, "modulate:a", 1.0, 0.7)


func end_anim() -> void:
	await get_tree().process_frame
	queue_free()
