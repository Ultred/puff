class_name PickupView
extends ActorView
## The view of one Pickup: its cut art (data/views.json "pickups"), bobbing, swaying and pulsing as its look says;
## faded once lost, and gone with its effect (data/fx.json "taken.<kind>") once taken.

var pickup: Pickup:
	get:
		return item as Pickup

var _body: ArtSprite
var _taken: bool = false


func anchor() -> Vector2:
	return pickup.position


func _build() -> void:
	_body = add_art()


func show_at(scroll: float, width: float) -> void:
	if pickup.taken and not _taken:
		_taken = true
		burst("taken.%s" % pickup.kind, pickup.position)
	visible = not pickup.taken
	modulate.a = Tuning.data.num("views.lost_alpha") if pickup.lost else 1.0
	super.show_at(scroll, width)


func _animate(_dt: float) -> void:
	var pulse: float = 1.0
	if has_look("pulse"):
		pulse += look("pulse") * sin(clock * TAU * look("pulse_hz"))
	_body.pose(Vector2(pulse, pulse), sway(), bob())
