class_name Biomes
extends RefCounted
## The biome journey (data/biomes.json, look only): which area each stretch of the run is in. Every biome after the
## first fades in over fade_m from its from_m; share() is how far that fade has gone at a distance and weight() how much
## of the look is that biome's. A biome's "layers" override keys of the data/depth.json layer with the same id, so the
## last biome may override nothing and look exactly like depth.json.

var list: Array = []
var _px_per_metre: float
var _sand_life: Dictionary


func _init(tuning: TuningData) -> void:
	list = tuning.list("biomes.biomes")
	_px_per_metre = tuning.num("score.px_per_metre")
	_sand_life = tuning.table("depth")["sand_life"]
	assert(not list.is_empty() and float(list[0]["from_m"]) == 0.0, "the first biome starts the run")


## How far biome i has faded in at distance (field px): 0 before its from_m, 1 from from_m + fade_m on.
func share(i: int, distance: float) -> float:
	if i == 0:
		return 1.0
	var biome: Dictionary = list[i]
	var metres: float = distance / _px_per_metre - float(biome["from_m"])
	var fade: float = float(biome["fade_m"])
	if fade <= 0.0:
		return 1.0 if metres >= 0.0 else 0.0
	return smoothstep(0.0, 1.0, metres / fade)


## How much of the look at distance is biome i's; the weights of all biomes add up to 1.
func weight(i: int, distance: float) -> float:
	var w: float = share(i, distance)
	for j: int in range(i + 1, list.size()):
		w *= 1.0 - share(j, distance)
	return w


## The id of the biome with the most weight at distance.
func at(distance: float) -> String:
	var best: int = 0
	for i: int in list.size():
		if weight(i, distance) > weight(best, distance):
			best = i
	return String(list[best]["id"])


## True when any biome overrides this depth layer (it is then built once per biome): by its id, or, for a sand-life
## layer, through a biome's "sand_life" table.
func varies(spec: Dictionary) -> bool:
	for biome: Dictionary in list:
		if biome["layers"].has(String(spec["id"])) or (spec["kind"] == "sand_life" and biome.has("sand_life")):
			return true
	return false


## Biome i's version of a depth layer spec: the spec with the biome's overrides for that layer laid over it. A sand-life
## layer also gets "life", the data/depth.json "sand_life" table with the biome's own "sand_life" keys laid over it.
func layer_spec(i: int, spec: Dictionary) -> Dictionary:
	var out: Dictionary = spec.duplicate()
	out.merge(list[i]["layers"].get(String(spec["id"]), {}), true)
	if spec["kind"] == "sand_life":
		var life: Dictionary = _sand_life.duplicate()
		life.merge(list[i].get("sand_life", {}), true)
		out["life"] = life
	return out
