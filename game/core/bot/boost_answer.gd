class_name BoostAnswer
extends BotAnswer
## Puff and let go in rhythm to boost away (the tiger shark): puffing alone won't scare it.


func read(_hazard: Hazard, _puff: PuffModel, _field: HazardField, _aim: float) -> BotIntent:
	return BotIntent.new(param("urgency_s"), BotIntent.Want.BOOST)
