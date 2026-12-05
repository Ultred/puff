class_name PuffSize
extends RefCounted
## How puffed Puff is (amount 0 tiny .. 1 fully puffed) and the radius that follows it.

var amount: float = 0.0
## The drawn and collided radius: eases toward the size's radius, and grows past it during Mega.
var radius: float

var _previous: float = 0.0
var _radius_min: float
var _radius_max: float
var _small: float
var _big: float
var _inflate: float
var _deflate: float
var _ease: float
var _mega_extra: float
var _mega_ease: float
var _small_mul: float
var _big_mul: float


func _init(tuning: TuningData) -> void:
	_radius_min = tuning.num("puff.size.radius_min")
	_radius_max = tuning.num("puff.size.radius_max")
	_small = tuning.num("puff.size.small_radius")
	_big = tuning.num("puff.size.big_radius")
	_inflate = tuning.num("puff.size.inflate_per_s")
	_deflate = tuning.num("puff.size.deflate_per_s")
	_ease = tuning.num("puff.size.radius_ease_per_s")
	_mega_extra = tuning.num("puff.size.mega_radius_extra")
	_mega_ease = tuning.num("puff.size.mega_radius_ease_per_s")
	_small_mul = tuning.num("puff.speed.small_mul")
	_big_mul = tuning.num("puff.speed.big_mul")
	radius = _radius_min


func inflate(dt: float) -> void:
	amount = minf(1.0, amount + _inflate * dt)


func deflate(dt: float) -> void:
	amount = maxf(0.0, amount - _deflate * dt)


## During Mega the size follows the meter left (1 .. 0); the air let out that way is Mega's, not a jet.
func follow_mega(share: float) -> void:
	amount = clampf(share, 0.0, 1.0)
	_previous = amount


func fill() -> void:
	amount = 1.0
	_previous = 1.0


func is_full() -> bool:
	return amount >= 1.0


## Air let out since the last call: what the jet is made of.
func take_released() -> float:
	var released: float = maxf(0.0, _previous - amount)
	_previous = amount
	return released


func size_radius() -> float:
	return lerpf(_radius_min, _radius_max, amount)


func is_big() -> bool:
	return size_radius() >= _big


func is_small() -> bool:
	return size_radius() <= _small


## Run speed multiplier from size alone: small is fast, big is slow.
func speed_multiplier() -> float:
	return lerpf(_small_mul, _big_mul, amount)


func ease_radius(mega_share: float, dt: float) -> void:
	var mega: bool = mega_share > 0.0
	var target: float = size_radius() + _mega_extra * mega_share if mega else size_radius()
	radius = lerpf(radius, target, minf(1.0, dt * (_mega_ease if mega else _ease)))
