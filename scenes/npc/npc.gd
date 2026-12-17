@tool
extends InteractibleBody
class_name NPC

const LOG_NPC_THINKING := true

@export var npc_id := -1
@export var nav_agent: NavigationAgent2D
@export var state_machine: NPCStateMachine
var memory: NPCMemory


func _ready() -> void:
	super()
	if Engine.is_editor_hint() or npc_id < 0 or memory != null:
		return
	initialize_npc(RelationshipManager.get_memory(npc_id))


func initialize_npc(mem: NPCMemory) -> void:
	if mem == null:
		push_warning("No registered NPC memory for character id %s" % CharacterData)
		return
	if state_machine == null:
		push_error("NPC %s is missing it's state machine" % self.name)
		return
	memory = mem
	log_thinking("Ready to choose a task.")
	state_machine.initialize_state_machine(mem)


func log_thinking(message: String) -> void:
	if LOG_NPC_THINKING and OS.is_debug_build() and not Engine.is_editor_hint():
		print("[NPC %s | %s] %s" % [npc_id, name, message])


func interact() -> void:
	super()
	Global.start_npc_dialogue(npc_id, Global.SMALL_TALK_DIALOG)
