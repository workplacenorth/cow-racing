extends Node

@export var victory: AudioStreamPlayer2D
@export var loser: AudioStreamPlayer2D

func play_result(player_won: bool) -> void:
	victory.stop()
	loser.stop()
	if player_won:
		victory.play()
	else:
		loser.play()
