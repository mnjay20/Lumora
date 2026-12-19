@tool
extends StaticBody2D
## Configures a teleporter's child InteractionZone from root-level inspector exports.

@export var prompt_text: String = "Enter Mini-Game":
	set(value):
		prompt_text = value
		_sync_interaction_zone()

@export_file("*.tscn") var target_scene: String = "":
	set(value):
		target_scene = value
		_sync_interaction_zone()

@export var spawn_tag: StringName = &"":
	set(value):
		spawn_tag = value
		_sync_interaction_zone()

@export var empty_target_toast: String = "This mini-game is coming soon!"

@onready var _interaction_zone: InteractableArea = get_node_or_null("InteractionZone") as InteractableArea


func _ready() -> void:
	_sync_interaction_zone()
	if not Engine.is_editor_hint() and _interaction_zone != null:
		_interaction_zone.interacted.connect(_on_interacted)


func _sync_interaction_zone() -> void:
	var zone: InteractableArea = _interaction_zone if _interaction_zone != null else (get_node_or_null("InteractionZone") as InteractableArea)
	if zone == null:
		return
	zone.prompt_text = prompt_text
	zone.target_scene = target_scene
	zone.spawn_tag = spawn_tag


func _on_interacted(_actor: Node2D) -> void:
	if target_scene.is_empty() and not empty_target_toast.is_empty():
		var hud_mgr: Node = get_node_or_null("/root/HudManager")
		if hud_mgr != null and hud_mgr.has_method(&"show_toast"):
			hud_mgr.call(&"show_toast", empty_target_toast, 2.0)
