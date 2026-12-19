extends Control
## Gameplay HUD with Lumi chat, task checklist, pause, interaction button, and virtual joystick.

signal lumi_chat_pressed()
signal task_toggled(is_open: bool)
signal pause_pressed()
signal interact_pressed()

const PROP_UNIVERSE: String = "Overworld"
const PROP_TASKS: Array[Dictionary] = [
	{"title": "Talk to Lumi", "done": true},
	{"title": "Rest at the Campfire", "done": false},
	{"title": "Enter the Puzzle Portal", "done": false},
]

@onready var lumi_chat_button: TextureButton = %LumiChatButton
@onready var task_button: TextureButton = %TaskButton
@onready var pause_button: TextureButton = %PauseButton
@onready var interact_button: TextureButton = %InteractButton
@onready var joystick: Control = %VirtualJoystick

@onready var task_box: PanelContainer = %TaskBox
@onready var universe_title: Label = %UniverseTitle
@onready var progress_label: Label = %ProgressLabel
@onready var task_progress_bar: ProgressBar = %TaskProgressBar
@onready var task_list: VBoxContainer = %TaskList


func _ready() -> void:
	_bind_button(lumi_chat_button, &"lumi_chat", lumi_chat_pressed)
	_bind_button(pause_button, &"pause", pause_pressed)
	_bind_button(interact_button, &"interact", interact_pressed)
	task_button.pressed.connect(_on_task_button_pressed)
	set_tasks(PROP_UNIVERSE, PROP_TASKS)


func set_tasks(universe_name: String, tasks: Array[Dictionary]) -> void:
	universe_title.text = universe_name
	for child: Node in task_list.get_children():
		child.queue_free()

	var done_count: int = 0
	for task: Dictionary in tasks:
		var is_done: bool = bool(task.get("done", false))
		if is_done:
			done_count += 1
		var item := Label.new()
		item.text = "%s  %s" % ["[x]" if is_done else "[ ]", String(task.get("title", ""))]
		item.add_theme_font_size_override("font_size", 15)
		item.add_theme_color_override("font_color", Color(0.35, 0.45, 0.52) if is_done else Color(0.14, 0.22, 0.3))
		task_list.add_child(item)

	var total: int = tasks.size()
	progress_label.text = "%d/%d" % [done_count, total]
	task_progress_bar.max_value = max(1, total)
	task_progress_bar.value = done_count


func _on_task_button_pressed() -> void:
	task_box.visible = not task_box.visible
	task_toggled.emit(task_box.visible)
	var hud_mgr: Node = get_node_or_null("/root/HudManager")
	if hud_mgr != null and hud_mgr.has_method(&"notify_button_pressed"):
		hud_mgr.call(&"notify_button_pressed", &"tasks")


func _bind_button(btn: TextureButton, id: StringName, sig: Signal) -> void:
	btn.pressed.connect(func() -> void:
		sig.emit()
		var hud_mgr: Node = get_node_or_null("/root/HudManager")
		if hud_mgr != null and hud_mgr.has_method(&"notify_button_pressed"):
			hud_mgr.call(&"notify_button_pressed", id)
	)
