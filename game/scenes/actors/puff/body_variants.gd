class_name BodyVariants
extends RefCounted
## Alternative paintings of Puff's body drawings shown while a motion value holds (data/puff_rig.json
## "poses.variants": FEVER's star-eyed puff-up, boost and Mega drawings). Each entry maps strips to their variant
## strips; drawing n of a strip is shown as drawing n of its variant, so a change lands on the same size step. A
## variant strip that hasn't been cut is skipped, and its plain drawings stay.

## Every variant drawing's pose name (each once), for building the poses.
var names: Array[String] = []
## The variant on now (index into the data), -1 for the plain drawings.
var on: int = -1
## True on the step the variant came on or went.
var changed: bool = false

var _cfg: Array
## Per variant: plain pose name -> its variant's, and back.
var _to: Array[Dictionary] = []
var _from: Array[Dictionary] = []


func _init(rules: Dictionary) -> void:
	_cfg = rules.get("variants", [])
	for entry: Dictionary in _cfg:
		var to: Dictionary = {}
		var from: Dictionary = {}
		var strips: Dictionary = entry["map"]
		for plain: String in strips:
			var other: String = String(strips[plain])
			if not FrameAnim.has(plain) or not FrameAnim.has(other):
				continue
			var count: int = mini(_count(plain), _count(other))
			for n: int in count:
				var a: String = "%s_%d" % [plain.get_slice(".", 1), n]
				var b: String = "%s_%d" % [other.get_slice(".", 1), n]
				to[a] = b
				from[b] = a
				if not names.has(b):
					names.append(b)
		_to.append(to)
		_from.append(from)


func reset() -> void:
	on = -1
	changed = false


func step(m: PuffMotion) -> void:
	var want: int = -1
	for i: int in _cfg.size():
		if BodySwaps.holds(m, _cfg[i]["when"], i == on, 1.0):
			want = i
			break
	changed = want != on
	on = want


## The drawing shown for plain pose `name` now.
func shown(name: String) -> String:
	return String(_to[on].get(name, name)) if on >= 0 else name


## The plain pose whose weight drawing `name` shows with now, or "" when it is not on screen at all (a variant not
## on, or a plain drawing its variant stands in for).
func source(name: String) -> String:
	if on >= 0:
		if (_from[on] as Dictionary).has(name):
			return _from[on][name]
		if (_to[on] as Dictionary).has(name):
			return ""
	return "" if names.has(name) else name


static func _count(strip: String) -> int:
	return (FrameAnim.anim(strip)["frames"] as Array).size()
