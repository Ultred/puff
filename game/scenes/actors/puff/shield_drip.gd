class_name ShieldDrip
extends Sprite2D
## A little bubble that forms on the shield bubble's rim, clings a while, then lets go and floats up and away, and
## after a seeded gap another forms: one bubble cropped from the stream's bubble art (data/views.json "bubble").
## Numbers: data/puff_rig.json "shield.drip".

enum State { WAIT, FORM, HOLD, FLOAT }

var state: State = State.WAIT

var _cfg: Dictionary
var _fill: float
var _rng := RandomNumberGenerator.new()
var _t: float = 0.0
var _until: float = 0.0
var _angle: float = 0.0
var _r: float = 0.0
var _drift := Vector2.ZERO


func setup(cfg: Dictionary, look: Dictionary) -> void:
	_cfg = cfg
	texture = ArtSprite.texture_of(String(look["art"]))
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var crop: Array = look["crop_px"]
	region_enabled = true
	region_rect = Rect2(crop[0], crop[1], crop[2], crop[3])
	_fill = float(look["radius_share"])
	reset()


func reset() -> void:
	_rng.seed = int(_cfg["seed"])
	state = State.WAIT
	_until = _gap("first_s")
	visible = false


## `rim` maps a point on the unit circle (the bubble's rim) to where it is drawn now; `size` is the rim's radius.
## `on` false (no bubble, or a hit) puts it away at once.
func step(rim: Transform2D, size: float, on: bool, dt: float) -> void:
	if not on:
		if state != State.WAIT:
			state = State.WAIT
			_until = _gap("gap_s")
		visible = false
		return
	_t += dt
	_until -= dt
	match state:
		State.WAIT:
			if _until <= 0.0:
				state = State.FORM
				_t = 0.0
				var span: Array = _cfg["angle_deg"]
				_angle = deg_to_rad(_rng.randf_range(float(span[0]), float(span[1])))
		State.FORM:
			if _t >= float(_cfg["form_s"]):
				state = State.HOLD
				_t = 0.0
				_until = _gap("hold_s")
		State.HOLD:
			if _until <= 0.0:
				state = State.FLOAT
				_t = 0.0
		State.FLOAT:
			if _t >= float(_cfg["life_s"]):
				state = State.WAIT
				_until = _gap("gap_s")
	visible = state != State.WAIT
	if not visible:
		return
	if state != State.FLOAT:
		_r = float(_cfg["r_share"]) * size
		position = rim * Vector2.from_angle(_angle)
		var grow: float = ease(clampf(_t / float(_cfg["form_s"]), 0.0, 1.0), 0.4) if state == State.FORM else 1.0
		_show(grow, 1.0)
		_drift = Vector2(-float(_cfg["drift_r"]), -float(_cfg["rise_r"])) * size
		return
	# Let go: it rises and drifts back with the water, wobbling a little, and fades at the end of its life.
	position += _drift * dt
	position.x += sin(_t * TAU * float(_cfg["sway_hz"])) * float(_cfg["sway_r"]) * size * dt
	var life: float = float(_cfg["life_s"])
	_show(1.0, clampf((life - _t) / float(_cfg["fade_s"]), 0.0, 1.0))


func _show(grow: float, alpha: float) -> void:
	var px: float = maxf(region_rect.size.x, 1.0)
	scale = Vector2.ONE * (2.0 * _r / _fill / px) * maxf(grow, 0.001)
	modulate.a = float(_cfg["alpha"]) * alpha


func _gap(key: String) -> float:
	var span: Array = _cfg[key]
	return _rng.randf_range(float(span[0]), float(span[1]))
