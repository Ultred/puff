class_name PickupView
extends ActorView
## The view of one Pickup: its cut art (data/views.json "pickups"), bobbing, swaying and pulsing as its look says. A
## frame-animation body loops at its own start frame and speed, and a light ray (glint) now and then crosses the
## world and flashes each pickup it passes in turn, so a row never moves in lockstep. A look with a "magnet" shies
## from Puff and chases him once core has taken it (PickupMagnet); the pop (data fx.json "taken.<kind>") comes when
## it arrives. Faded once lost.

## Core took it: the sound and the counter's say.
signal taken_now(kind: StringName)
## It popped, at `at` on the canvas.
signal popped(kind: StringName, at: Vector2)

var pickup: Pickup:
	get:
		return item as Pickup

var _body: ArtSprite
var _taken: bool = false
var _popped: bool = false
var _magnet: PickupMagnet
var _start_frame: int = 0
var _fps: float = 0.0
var _touch: float = 0.0


func anchor() -> Vector2:
	return pickup.position


func _build() -> void:
	_body = add_art()
	var luck: float = fposmod(_phase_offset * 3.7, 1.0)
	var anim := _body as FrameAnim
	if anim != null:
		_start_frame = int(luck * anim.count())
		_fps = anim.fps * rate("fps_spread")
	if has_look("magnet"):
		_magnet = PickupMagnet.new(Tuning.data.table(_path + "magnet"), 1.0 if luck < 0.5 else -1.0)
	var touch_path: String = "pickups.kinds.%s.touch_px" % pickup.kind
	_touch = Tuning.data.num(touch_path) if Tuning.data.has(touch_path) else 0.0


func show_at(scroll: float, width: float) -> void:
	if pickup.taken and not _taken:
		_taken = true
		taken_now.emit(pickup.kind)
	super.show_at(scroll, width)
	if _taken and not _popped and not _chasing():
		_pop()
	visible = not _popped
	modulate.a = Tuning.data.num("views.lost_alpha") if pickup.lost else 1.0


func _animate(dt: float) -> void:
	var shift: Vector2 = bob()
	var stretch := Vector2.ONE
	var turn: float = sway()
	if has_look("pulse"):
		var pulse: float = 1.0 + look("pulse") * sin(clock * TAU * look("pulse_hz"))
		stretch = Vector2(pulse, pulse)
	if _magnet != null and puff_at != Vector2.INF:
		_magnet.step(dt, position, puff_at, _close(), pickup.taken, pickup.lost)
		shift += _magnet.offset
		stretch *= _magnet.stretch() * _magnet.pop_scale()
		turn += _magnet.turn()
	_show_frame()
	_body.pose(stretch, turn, shift)


# Whether it is still on its way to Puff (a pickup with no magnet pops where it was taken).
func _chasing() -> bool:
	return _magnet != null and puff_at != Vector2.INF and _magnet.phase != PickupMagnet.Phase.ARRIVED


func _close() -> bool:
	return position.distance_to(puff_at) < puff_r + _touch + look("magnet.lead_px")


func _pop() -> void:
	_popped = true
	var local_at: Vector2 = _body.position
	burst("taken.%s" % pickup.kind, anchor() + local_at)
	popped.emit(pickup.kind, get_global_transform_with_canvas() * local_at)


func _show_frame() -> void:
	var anim := _body as FrameAnim
	if anim != null:
		anim.show_frame(int(look("glint.frame")) if _glinting() else (_start_frame + int(clock * _fps)) % anim.count())


# The light ray passes each pickup `width_s` long, one after the next along x, every `period_s`.
func _glinting() -> bool:
	if not has_look("glint"):
		return false
	var passed: float = Time.get_ticks_msec() * 0.001 - anchor().x / look("glint.speed_px_s")
	return fposmod(passed, look("glint.period_s")) < look("glint.width_s")
