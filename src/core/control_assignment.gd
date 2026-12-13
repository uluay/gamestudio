class_name ControlAssignment
extends RefCounted
## Maps hero ids to the IntentSource that currently controls them.
## Hero switching only changes this mapping; the simulation is untouched.

var _sources: Dictionary = {}
var _idle: Intent = Intent.new()


## Gives [param source] control of [param hero_id], replacing any previous source.
func assign(hero_id: int, source: IntentSource) -> void:
	_sources[hero_id] = source


## Returns the source controlling [param hero_id], or null.
func source_of(hero_id: int) -> IntentSource:
	return _sources.get(hero_id)


## Exchanges the sources of two heroes (player switches to a bot-controlled hero).
func swap(hero_a: int, hero_b: int) -> void:
	var a: IntentSource = _sources.get(hero_a)
	var b: IntentSource = _sources.get(hero_b)
	_sources[hero_a] = b
	_sources[hero_b] = a


## Fills [param out] with one intent per hero for [param tick] (no allocation
## when sources reuse their Intent). Bot-controlled heroes can never request a
## super attack. Returned intents are only valid until the next call.
## Example: [code]assignment.gather_into(_intents, hero_ids, sim.tick)[/code]
func gather_into(out: Dictionary, hero_ids: Array, tick: int) -> void:
	for id in hero_ids:
		var src: IntentSource = _sources.get(id)
		var intent: Intent = _idle if src == null else src.get_intent(id, tick)
		if src != null and src.kind() == &"bot":
			intent.super_attack = false
		out[id] = intent


## Allocating convenience version of [method gather_into] (tests, tools).
func gather(hero_ids: Array, tick: int) -> Dictionary:
	var out: Dictionary = {}
	gather_into(out, hero_ids, tick)
	return out
