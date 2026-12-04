class_name LifeRingButton
extends PressableButton
## The big life ring from the kit (PLAY on Home): the caption sits on the ring's hole.


func _ready() -> void:
	var side: float = UiTokens.size(&"life_ring")
	custom_minimum_size = Vector2(side, side)
	super()


func _make_art() -> Control:
	return UiArt.icon(&"life_ring", UiTokens.size(&"life_ring"))
