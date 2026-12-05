class_name PearlFlight
extends Control
## Pearls flying from where they popped to the HUD pearl counter (data/theme.json "pearl_flight"): each icon takes
## its own curved arc with a cubic ease in and out, they leave a beat apart, and at most `cap` fly at once. The counter
## lags by the pearls taken but not yet landed (pending), and ticks with a punch as each lands.

var counter: PearlCounter

var _pending: int = 0
var _flights: Array[Dictionary] = []
var _clock: float = 0.0
var _free_at: float = 0.0
# Only the arcs' bend is random, and only to the eye, so it has a seed of its own.
var _bend := RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bend.seed = 1


## Pearls taken that the counter hasn't ticked in yet.
func pending() -> int:
	return _pending


## A pearl was taken: the counter holds it back until its icon lands.
func reserve() -> void:
	_pending += 1


## Sends a reserved pearl's icon from `from` (canvas px); when too many are flying it just lands.
func launch(from: Vector2) -> void:
	if _flights.size() >= UiTokens.num("pearl_flight.cap"):
		_land()
		return
	var side: float = UiTokens.num("pearl_flight.icon_px")
	var icon: TextureRect = UiArt.icon(&"pearl", side)
	icon.size = Vector2.ONE * side
	icon.pivot_offset = icon.size * 0.5
	icon.visible = false
	add_child(icon)
	var wait: float = maxf(0.0, _free_at - _clock)
	_free_at = _clock + wait + UiTokens.num("pearl_flight.stagger_s")
	var arc: Array = UiTokens.list("pearl_flight.arc_px")
	var bend: float = _bend.randf_range(float(arc[0]), float(arc[1])) * (1.0 if _bend.randf() < 0.5 else -1.0)
	_flights.append({"icon": icon, "from": from, "t": -wait, "bend": bend})


## Drops every icon in flight and the pending count (a new run).
func clear() -> void:
	for flight: Dictionary in _flights:
		(flight["icon"] as Control).queue_free()
	_flights.clear()
	_pending = 0


func _process(delta: float) -> void:
	_clock += delta
	for i: int in range(_flights.size() - 1, -1, -1):
		var flight: Dictionary = _flights[i]
		flight["t"] = float(flight["t"]) + delta
		if float(flight["t"]) < 0.0:
			continue
		var k: float = clampf(float(flight["t"]) / UiTokens.num("pearl_flight.fly_s"), 0.0, 1.0)
		var icon: TextureRect = flight["icon"]
		var from: Vector2 = flight["from"]
		var to: Vector2 = counter.icon_centre()
		var control: Vector2 = (from + to) * 0.5 + (to - from).orthogonal().normalized() * float(flight["bend"])
		var at: Vector2 = from.lerp(control, ease_in_out(k)).lerp(control.lerp(to, ease_in_out(k)), ease_in_out(k))
		icon.visible = true
		icon.scale = Vector2.ONE * lerpf(1.0, UiTokens.num("pearl_flight.end_scale"), k)
		icon.global_position = at - icon.size * 0.5
		if k >= 1.0:
			icon.queue_free()
			_flights.remove_at(i)
			_land()


func _land() -> void:
	_pending = maxi(0, _pending - 1)
	counter.punch()


static func ease_in_out(k: float) -> float:
	return 4.0 * k * k * k if k < 0.5 else 1.0 - pow(-2.0 * k + 2.0, 3.0) / 2.0
