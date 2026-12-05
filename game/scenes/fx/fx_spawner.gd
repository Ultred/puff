class_name FxSpawner
extends Node2D
## Effects cut from the approved VFX sheet, all from data/fx.json. A run event ("bonk", or "hazard_hit.jelly" before
## plain "hazard_hit") or a view ("taken.pearl", "seabird.splash") names a trigger; "on" maps it to effects, each an
## art piece ("art") or a cut strip played as a frame animation ("anim", FrameAnim), with a size, place, life, fade,
## growth, rise and spin; a strip may name an event it sends Puff's rig on one of its frames ("cue_frame", "cue": the
## burst of Mega's power-up squashes him). Effects on Puff sit at a share of his radius and may follow him; the rest
## stay where they happened and scroll with the sea. "held" effects (Mega's bow wave and streaks) show as long as the
## rig's motion values they name are up ("when": value -> [from, to], multiplied) and those in "unless" are down, faded
## and scaled by that; one with "flow_r" slides that far (in Puff's radii) over each "flow_s", from "flow_phase" on,
## fading in and out, again and again. The rig's own cues ("gasp") are triggers too.

var _puff: PuffRig
var _back: Node2D
var _scroll: float = 0.0
var _live: Array[Dictionary] = []
var _held: Dictionary[String, ArtSprite] = {}
var _clock: float = 0.0


## `back` holds the effects drawn behind Puff (data "behind").
func setup(puff: PuffRig, back: Node2D) -> void:
	_puff = puff
	_back = back
	var held: Dictionary = Tuning.data.table("fx.held")
	for name: String in held:
		var look: Dictionary = held[name]
		var sprite: ArtSprite = FrameAnim.sprite_of(look, Vector2(1.0, 0.0))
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
	# Puff fires his own cues (gasp bubbles while out of air).
	if not _puff.cue().is_empty():
		trigger(_puff.cue())
	for i: int in range(_live.size() - 1, -1, -1):
		var fx: Dictionary = _live[i]
		fx["t"] = float(fx["t"]) + delta
		_play(fx, delta)
		if not _place(fx):
			(fx["sprite"] as ArtSprite).queue_free()
			_live.remove_at(i)
	_clock += delta
	for name: String in _held:
		_show_held(_held[name], Tuning.data.table("fx.held." + name), delta)


func clear() -> void:
	for fx: Dictionary in _live:
		(fx["sprite"] as ArtSprite).queue_free()
	_live.clear()


func _spawn(look: Dictionary, world: Vector2) -> void:
	var on_puff: bool = world == Vector2.INF
	var r: float = _puff.motion.r
	var width: float = float(look.get("size_px", 0.0)) + float(look.get("size_r", 0.0)) * r
	var sprite: ArtSprite = FrameAnim.sprite_of(look, Vector2(width, 0.0))
	_layer(look).add_child(sprite)
	if sprite is FrameAnim:
		(sprite as FrameAnim).play()
	var fx: Dictionary = {"sprite": sprite, "look": look, "t": 0.0, "follow": on_puff and look.get("follow", false),
		"cued": false}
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


func _show_held(sprite: ArtSprite, look: Dictionary, delta: float) -> void:
	var amount: float = 1.0
	var when: Dictionary = look["when"]
	for value: String in when:
		var span: Array = when[value]
		amount *= smoothstep(float(span[0]), float(span[1]), float(_puff.motion.get(value)))
	var unless: Dictionary = look.get("unless", {})
	for value: String in unless:
		var span: Array = unless[value]
		amount *= 1.0 - smoothstep(float(span[0]), float(span[1]), float(_puff.motion.get(value)))
	var was: bool = sprite.visible
	sprite.visible = amount > 0.01
	if not sprite.visible:
		return
	if sprite is FrameAnim:
		var anim: FrameAnim = sprite
		if not was:
			anim.play(anim.at)
		anim.advance(delta)
	var r: float = _puff.motion.r
	var pulse: float = 1.0 + float(look.get("pulse", 0.0)) * sin(TAU * float(look.get("pulse_hz", 1.0)) * _clock)
	var size: float = float(look["size_r"]) * r * pulse * lerpf(float(look.get("scale_from", 1.0)), 1.0, amount)
	var at: Vector2 = _on_puff(look)
	if look.has("flow_r"):
		var k: float = fposmod(_clock / float(look["flow_s"]) + float(look.get("flow_phase", 0.0)), 1.0)
		at += _vec(look, "flow_r") * r * k
		amount *= sin(PI * k)
	sprite.pose(Vector2(size, size), 0.0, at)
	sprite.modulate.a = float(look.get("alpha", 1.0)) * amount


# A strip steps its frames, and sends its cue to Puff's rig once, on its cue frame.
func _play(fx: Dictionary, delta: float) -> void:
	var anim: FrameAnim = fx["sprite"] as FrameAnim
	if anim == null:
		return
	anim.advance(delta)
	var look: Dictionary = fx["look"]
	if look.has("cue") and not fx["cued"] and anim.at >= int(look["cue_frame"]):
		fx["cued"] = true
		_puff.react({Events.KEY_NAME: StringName(look["cue"])})


# Where an effect on Puff sits: his middle plus at_r shares of his radius.
func _on_puff(look: Dictionary) -> Vector2:
	return _puff.position + _vec(look, "at_r") * _puff.motion.r


func _layer(look: Dictionary) -> Node2D:
	return _back if look.get("behind", false) else self


static func _vec(look: Dictionary, key: String) -> Vector2:
	var v: Array = look.get(key, [0.0, 0.0])
	return Vector2(float(v[0]), float(v[1]))
