extends Area2D

@export var lantern_name: String = "Lantern"

var player_near: bool = false
var is_lit: bool = false

@onready var lantern_light: PointLight2D = get_parent().find_child("PointLight2D*", false, false)
@onready var lantern_sprite: Sprite2D = get_parent().get_node("Sprite2D")
@onready var prompt_label: Label = get_node_or_null("PromptLabel")


func _ready():
	is_lit = false
	if lantern_light:
		lantern_light.visible = false
	if lantern_sprite:
		lantern_sprite.modulate = Color.WHITE
	if prompt_label:
		prompt_label.visible = false
	print("%s Ready" % lantern_name)


func _process(_delta):
	if player_near and Input.is_action_just_pressed("interaction"):
		is_lit = !is_lit
		if lantern_light:
			lantern_light.visible = is_lit

		if lantern_sprite:
			if is_lit:
				lantern_sprite.modulate = Color(1.5, 1.5, 1.3)
				print("%s ON!" % lantern_name)
			else:
				lantern_sprite.modulate = Color.WHITE
				print("%s OFF!" % lantern_name)


func _on_body_entered(body: Node2D):
	if body.is_in_group("player") or body.is_in_group("lumi"):
		player_near = true
		if prompt_label:
			prompt_label.visible = true
		print("Player near %s - Press E" % lantern_name)


func _on_body_exited(body: Node2D):
	if body.is_in_group("player") or body.is_in_group("lumi"):
		player_near = false
		if prompt_label:
			prompt_label.visible = false
		print("Player left %s" % lantern_name)
