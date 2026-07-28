extends CanvasLayer

@onready var log_label: RichTextLabel = $Panel/LogLabel
@onready var input_field: LineEdit = $Panel/InputField
@onready var thinking_label: Label = $Panel/ThinkingLabel

var current_npc: Node = null

func open_for(npc_dialogue: Node) -> void:
	current_npc = npc_dialogue
	if not current_npc.npc_replied.is_connected(_on_npc_replied):
		current_npc.npc_replied.connect(_on_npc_replied)
	if not current_npc.npc_unavailable.is_connected(_on_npc_unavailable):
		current_npc.npc_unavailable.connect(_on_npc_unavailable)
	PuzzleUI.set_open(self, true, get_tree())
	thinking_label.visible = false
	input_field.grab_focus()

func close() -> void:
	PuzzleUI.set_open(self, false, get_tree())
	current_npc = null

func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()

func _on_input_submitted(text: String) -> void:
	if text.strip_edges().is_empty() or current_npc == null:
		return
	log_label.append_text("\n[b]You:[/b] %s" % text)
	input_field.text = ""
	thinking_label.visible = true
	current_npc.send_player_message(text)

func _on_npc_replied(text: String) -> void:
	thinking_label.visible = false
	log_label.append_text("\n[b]%s:[/b] %s" % [current_npc.npc_name, text])

func _on_npc_unavailable(_reason: String) -> void:
	thinking_label.visible = false
	log_label.append_text("\n[i]They don't respond right away.[/i]")
