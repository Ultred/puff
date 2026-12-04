class_name FxSpawner
extends Node2D
## Effects cut from the approved VFX sheet, all from data/fx.json. A run event ("bonk", or "hazard_hit.jelly" before
## plain "hazard_hit") or a view ("taken.pearl", "seabird.splash") names a trigger; "on" maps it to effects, each an
## art piece with a size, place, life, fade, growth, rise and spin. Effects on Puff sit at a share of his radius and
## may follow him; the rest stay where they happened and scroll with the sea. "held" effects (the shield's shimmer,
## FEVER's aura) show as long as one of the rig's motion values is up, faded by it. The rig's face cues ("gasp") are
## triggers too.

var _puff: PuffRig
var _back: Node2D
var _scroll: float = 0.0
var _live: Array[Dictionary] = []
var _held: Dictionary[String, ArtSprite] = {}


## `back` holds the effects drawn behind Puff (data "behind").
func setup(puff: PuffRig, back: Node2D) -> void:
	_puff = puff
	_back = back
	var held: Dictionary = Tuning.data.table("fx.held")
	for name: String in held:
		var look: Dictionary = held[name]
		var sprite: ArtSprite = ArtSprite.make(look, Vector2(1.0, 0.0))
		sprite.visible = false
		_layer(look).add_child(sprite)
		_held[name] = sprite


func on_event(event: Dictionary) -> void:
	var name: String = String(event[Events.KEY_NAME])
	var named: String = "%s.%s" % [name, event.get(Hazard.KEY_HAZARD, "")]
	trigger(named if Tuning.data.table("fx.on").has(named) else name)


## Starts every effect the trigger names; `world` places it there, else it goes on Puff.
func trigger(key: String, world: Vector2 = Vector2.INF) -> void:
	var on: Dictionary = Tuning.data.table("fx.on")
	if not on.has(key):
		return
	var ids: Variant = on[key]
	for id: String in (ids if ids is Array else [ids]):
		_spawn(Tuning.data.table("fx.effects." + id), world)


## Places and fades every live effect for this frame; `scroll` is the world x at the screen's left edge.
func show_at(scroll: float, delta: float) -> void:
	_scroll = scroll
	# Puff's face fires its own cues (gasp bubbles while out of air).
	if not _puff.cue().is_empty():
		trigger(_puff.cue())
	for i: int in range(_live.size() - 1, -1, -1):
		var fx: Dictionary = _live[i]
		fx["t"] = float(fx["t"]) + delta
		if not _place(fx):
			(fx["sprite"] as ArtSprite).queue_free()
			_live.remove_at(i)
	for name: String in _held:
		_show_held(_held[name], Tuning.data.table("fx.held." + name))


func clear() -> void:
	for fx: Dictionary in _live:
		(fx["sprite"] as ArtSprite).queue_free()
	_live.clear()


func _spawn(look: Dictionary, world: Vector2) -> void:
	var on_puff: bool = world == Vector2.INF
	var r: float = _puff.motion.r
	var width: float = float(look.get("size_px", 0.0)) + float(look.get("size_r", 0.0)) * r
	var sprite: ArtSprite = ArtSprite.make(look, Vector2(width, 0.0))
	_layer(look).add_child(sprite)
	var fx: Dictionary = {"sprite": sprite, "look": look, "t": 0.0, "follow": on_puff and look.get("follow", false)}
	fx["world"] = _on_puff(look) + Vector2(_scroll, 0.0) if on_puff else world + _vec(look, "at_px")
	_live.append(fx)
	_place(fx)


# False once the effect has run its life.
func _place(fx: Dictionary) -> bool:
	var look: Dictionary = fx["look"]
	var t: float = fx["t"]
	var life: float = float(look["life_s"])
	if t >= life:
		return false
	var k: float = t / life
	var sprite: ArtSprite = fx["sprite"]
	var at: Vector2 = _on_puff(look) if fx["follow"] else Vector2(fx["world"]) - Vector2(_scroll, 0.0)
	var size: float = lerpf(float(look.get("from", 1.0)), float(look.get("grow", 1.0)), ease(k, 0.4))
	sprite.pose(Vector2(size, size), deg_to_rad(float(look.get("spin_deg_s", 0.0))) * t,
		at - Vector2(0.0, float(look.get("rise_px", 0.0)) * k))
	var fade: float = float(look.get("fade_s", 0.0))
	sprite.modulate.a = float(look.get("alpha", 1.0)) * (clampf((life - t) / fade, 0.0, 1.0) if fade > 0.0 else 1.0)
	return true


func _show_held(sprite: ArtSprite, look: Dictionary) -> void:
	var amount: float = float(_puff.motion.get(String(look["motion"])))
	sprite.visible = amount > 0.01
	if not sprite.visible:
		return
	var r: float = _puff.motion.r
	var pulse: float = 1.0 + float(look.get("pulse", 0.0)) * sin(_puff.motion.clock(float(look.get("pulse_hz", 1.0))))
	var size: float = float(look["size_r"]) * r * pulse
	sprite.pose(Vector2(size, size), 0.0, _on_puff(look))
	sprite.modulate.a = float(look.get("alpha", 1.0)) * amount


# Where an effect on Puff sits: his middle plus at_r shares of his radius.
func _on_puff(look: Dictionary) -> Vector2:
	return _puff.position + _vec(look, "at_r") * _puff.motion.r


func _layer(look: Dictionary) -> Node2D:
	return _back if look.get("behind", false) else self


static func _vec(look: Dictionary, key: String) -> Vector2:
	var v: Array = look.get(key, [0.0, 0.0])
	return Vector2(float(v[0]), float(v[1]))
