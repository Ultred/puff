class_name BubbleLayer
extends Node2D
## The bubble stream: each bubble a wobbling air bubble (the looping frames cut from the lit pickups sheet,
## data/views.json "bubble"), sized to its radius and shifted by the run's scroll, each at its own start frame, speed
## and bob, drifting a touch up and sideways. A bubble that leaves the stream while still on screen was swallowed: it
## bursts (data/fx.json "taken.bubble") and the layer says so.

## `count` bubbles were swallowed since the last frame.
signal swallowed(count: int)

var _stream: BubbleStream
var _scroll: float = 0.0
var _blend: float = 1.0
var _clock: float = 0.0
var _look: Dictionary
var _fps: float
var _textures: Array[Texture2D] = []
var _frames: Array = []
var _fx: FxSpawner
# Each bubble's world spot at the last frame, by its radius (its own, so a stand-in for an id).
var _last: Dictionary[float, Vector2] = {}


func _ready() -> void:
	_look = Tuning.data.table("views.bubble")
	var entry: Dictionary = FrameAnim.anim(String(_look["anim"]))
	_frames = entry["frames"]
	_fps = float(entry["fps"])
	for frame: Dictionary in _frames:
		_textures.append(FrameAnim.piece_texture(frame))
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## `fx` takes the bursts.
func setup(fx: FxSpawner) -> void:
	_fx = fx


## `blend` is how far between the last two steps the picture is (0 .. 1), as for Puff.
func show_stream(stream: BubbleStream, scroll: float, blend: float, delta: float) -> void:
	if stream != _stream:
		_last.clear()
	_stream = stream
	_scroll = scroll
	_blend = blend
	_clock += delta
	_burst_swallowed()
	queue_redraw()


func _draw() -> void:
	if _stream == null:
		return
	for i: int in _stream.positions.size():
		_draw_bubble(_stream.radii[i], _stream.previous[i].lerp(_stream.positions[i], _blend) - Vector2(_scroll, 0.0))


# One bubble at screen `at`; its radius gives it its own luck, so its frame, speed, bob and drift are its own.
func _draw_bubble(r: float, at: Vector2) -> void:
	var luck: float = fposmod(r * 977.13, 1.0)
	var other: float = fposmod(r * 331.7, 1.0)
	var frame: int = (int(other * _frames.size()) + int(_clock * _fps * _share("fps_spread", luck))) % _frames.size()
	var wave: float = _clock * TAU * float(_look["bob_hz"]) * _share("hz_spread", other)
	var drift: Array = _look["drift_px"]
	var rise: float = 0.5 + 0.5 * sin(_clock * TAU * float(_look["drift_hz"]) * (0.8 + luck * 0.4) + other * TAU)
	at += Vector2(sin(wave * 0.6 + luck * TAU) * float(drift[0]), sin(wave + other * TAU) * float(_look["bob_px"]))
	at.y -= float(drift[1]) * rise
	var fit: float = r / float(_look["radius_share"]) * 2.0 / float(_look["body_src_px"])
	var piece: Dictionary = _frames[frame]
	var pivot := Vector2(piece["pivot"][0], piece["pivot"][1]) * fit
	draw_texture_rect(_textures[frame], Rect2(at - pivot, Vector2(piece["size"][0], piece["size"][1]) * fit), false)


# 1 +- the look's spread, by a bubble's luck (0 .. 1): each bubble keeps its own speed.
func _share(spread_key: String, luck: float) -> float:
	return 1.0 + float(_look[spread_key]) * (luck * 2.0 - 1.0)


# What was in the stream last frame and isn't now, still on screen, went into Puff's mouth.
func _burst_swallowed() -> void:
	var now: Dictionary[float, Vector2] = {}
	for i: int in _stream.positions.size():
		now[_stream.radii[i]] = _stream.positions[i]
	var count: int = 0
	for r: float in _last:
		if not now.has(r) and _last[r].x - _scroll > 0.0:
			count += 1
			if _fx != null:
				_fx.trigger("taken.bubble", _last[r])
	_last = now
	if count > 0:
		swallowed.emit(count)
