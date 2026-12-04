class_name PuffPlaceholder
extends Node2D
## Stand-in for Puff: a circle at the model's size, tinted by its state, with a pop and a flash for events.

@export var idle_color: Color = Color.WHITE
@export var puff_color: Color = Color.WHITE
@export var fever_color: Color = Color.WHITE
@export var mega_color: Color = Color.WHITE
@export var flash_color: Color = Color.WHITE
@export var shield_color: Color = Color.WHITE
@export var shield_gap: float = 6.0
@export var shield_width: float = 3.0
@export var shield_points: int = 32

var _radius: float = 0.0
var _color: Color = Color.WHITE
var _shield: bool = false
var _pop: float = 0.0
var _pop_decay: float = 0.0
var _flash: float = 0.0
var _flash_full: float = 0.0


func _ready() -> void:
	_pop_decay = Tuning.data.num("cues.pop_decay_per_s")


func show_puff(puff: PuffModel) -> void:
	_radius = puff.size.radius
	_shield = puff.has_shield
	_color = idle_color
	if puff.puffing:
		_color = puff_color
	if puff.flow.is_fever():
		_color = fever_color
	if puff.mega.is_active():
		_color = mega_color
	queue_redraw()


## A scale kick (negative squashes) and a flash for `flash_s` seconds.
func cue(pop: float, flash_s: float) -> void:
	_pop += pop
	if flash_s > _flash:
		_flash = flash_s
		_flash_full = flash_s


func clear_cues() -> void:
	_pop = 0.0
	_flash = 0.0


func _process(delta: float) -> void:
	_pop = move_toward(_pop, 0.0, _pop_decay * delta)
	_flash = maxf(0.0, _flash - delta)


func _draw() -> void:
	var r: float = _radius * (1.0 + _pop)
	var lit: float = _flash / _flash_full if _flash > 0.0 else 0.0
	draw_circle(Vector2.ZERO, r, _color.lerp(flash_color, lit))
	if _shield:
		draw_arc(Vector2.ZERO, r + shield_gap, 0.0, TAU, shield_points, shield_color, shield_width)
