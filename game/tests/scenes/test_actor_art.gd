extends GutTest
## Hazards, pickups and effects show cut art: every kind has a view and a look, every look and effect names a piece
## that was cut, and every effect trigger is one something actually fires (a typo would drop the effect silently).

const TuningScript := preload("res://autoload/tuning.gd")


func test_every_kind_has_a_view_and_cut_art() -> void:
	var data: TuningData = TuningScript.load_all()
	_check_kinds(data, HazardRegistry.classes().keys(), HazardViews.classes(), "views.hazards")
	_check_kinds(data, PickupRegistry.classes().keys(), PickupViews.classes(), "views.pickups")
	_assert_look(data.table("views.bubble"))


func test_every_effect_is_cut_art_fired_by_something_real() -> void:
	var data: TuningData = TuningScript.load_all()
	var events: Array = Events.new().get_script().get_script_constant_map().values()
	var hazards: Array = HazardRegistry.classes().keys()
	var effects: Dictionary = data.table("fx.effects")
	var on: Dictionary = data.table("fx.on")
	var cues: Array = data.list("puff_rig.cues.list").map(func(c: Dictionary) -> String: return c["cue"])
	for trigger: String in on:
		var head: String = trigger.get_slice(".", 0)
		var tail: String = trigger.get_slice(".", 1)
		var real: bool = events.has(StringName(trigger)) or (events.has(StringName(head)) and hazards.has(StringName(tail)))
		# A swallowed air bubble is not a pickup kind, but bursts like one.
		real = real or (head == "taken" and (PickupRegistry.classes().has(StringName(tail)) or tail == BubbleStream.KIND))
		real = real or (hazards.has(StringName(head)) and tail == "splash")
		# Puff's own cues (data/puff_rig.json "cues") are fired by the rig.
		real = real or cues.has(trigger)
		assert_true(real, "fx.json fires %s, which nothing sends" % trigger)
		var ids: Variant = on[trigger]
		for id: String in (ids if ids is Array else [ids]):
			assert_has(effects, id, "fx.json %s names no effect %s" % [trigger, id])
	var reactions: Dictionary = data.table("puff_rig.reactions")
	for id: String in effects:
		_assert_look(effects[id])
		if effects[id].has("cue"):
			assert_has(reactions, String(effects[id]["cue"]), "effect %s cues a reaction the rig lacks" % id)
	var motion := PuffMotion.new(data)
	var held: Dictionary = data.table("fx.held")
	for name: String in held:
		_assert_look(held[name])
		for value: String in held[name]["when"]:
			assert_true(value in motion, "the rig has no motion value %s" % value)


func _assert_look(look: Dictionary) -> void:
	if look.has("anim"):
		_assert_anim(String(look["anim"]))
	else:
		_assert_cut(String(look["art"]))


func _check_kinds(data: TuningData, kinds: Array, views: Dictionary, root: String) -> void:
	for kind: StringName in kinds:
		assert_has(views, kind, "%s has no view" % kind)
		var looks: Dictionary = data.table("%s.%s" % [root, kind])
		for key: String in looks:
			if looks[key] is Dictionary and (looks[key] as Dictionary).has("art"):
				_assert_cut(String(looks[key]["art"]))
			if looks[key] is Dictionary and (looks[key] as Dictionary).has("anim"):
				_assert_anim(String(looks[key]["anim"]))
			if key in ["trap", "pieces"]:
				_assert_anim(String(looks[key]))


func _assert_cut(art: String) -> void:
	var entry: Dictionary = ArtSprite.entry(art)
	assert_true(ResourceLoader.exists(String(entry["texture"])), "%s's texture is missing" % art)


## A cut animation or set of pieces (art/hazard_anims): every frame's and piece's texture is there.
func _assert_anim(id: String) -> void:
	var entry: Dictionary = FrameAnim.anim(id)
	var textures: Array = []
	for frame: Dictionary in entry.get("frames", []):
		textures.append(frame["texture"])
	for key: String in entry:
		if entry[key] is Dictionary and (entry[key] as Dictionary).has("texture"):
			textures.append(entry[key]["texture"])
	assert_gt(textures.size(), 0, "%s has no frames or pieces" % id)
	for path: String in textures:
		assert_true(ResourceLoader.exists(path), "%s's %s is missing" % [id, path])
