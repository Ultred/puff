class_name ThreadAnswer
extends BotAnswer
## Stay small and aim for the middle of the gap (the giant clam, where its pearl sits).


func read(hazard: Hazard, puff: PuffModel, _field: HazardField, aim: float) -> BotIntent:
	return BotIntent.new(eta(hazard, puff), BotIntent.Want.SMALL, hazard.y + aim)
