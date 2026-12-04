class_name BotAnswers
extends RefCounted
## Every bot answer's class, keyed by its id in data/bot.json; one line per answer.


static func classes() -> Dictionary[StringName, GDScript]:
	return {
		&"big": BigAnswer,
		&"boost": BoostAnswer,
		&"thread": ThreadAnswer,
		&"slip": SlipAnswer,
	}


## The answer for each hazard kind data/bot.json names.
static func by_kind(tuning: TuningData) -> Dictionary[StringName, BotAnswer]:
	var found: Dictionary[StringName, GDScript] = classes()
	var out: Dictionary[StringName, BotAnswer] = {}
	var table: Dictionary = tuning.table("bot.answers")
	for kind: String in table:
		var params: Dictionary = table[kind]
		var id := StringName(params["answer"])
		assert(found.has(id), "unknown bot answer %s" % id)
		out[StringName(kind)] = found[id].new(tuning, params)
	return out
