# Title screen: the first thing you see. "Start job" starts the pest-control
# prototype. (Multiplayer is hidden for now; it belonged to the old square game.) In the web version, a link with
# ?join=CODE skips straight to that game's lobby.
extends Control


func _ready() -> void:
	%SinglePlayerButton.pressed.connect(_on_single_player)
	%MultiplayerButton.pressed.connect(_on_multiplayer)
	# Multiplayer belonged to the old square game; hidden until the new game has it.
	%MultiplayerButton.visible = false

	var code := Net.code_from_page_address()
	if code != "":
		Net.clear_page_address()
		Net.is_host = false
		Net.wanted_code = code
		get_tree().change_scene_to_file.call_deferred("res://scenes/ui/lobby.tscn")


func _on_single_player() -> void:
	get_tree().change_scene_to_file("res://scenes/game.tscn")


func _on_multiplayer() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/multiplayer_menu.tscn")
