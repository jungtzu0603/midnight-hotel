extends RefCounted
const N=preload("res://scripts/narrative.gd")
# Upgrades use generic operations on a documented set of gameplay parameters.
static var upgrade_data: Array=[]
static var event_data: Array=[]
static func upgrades() -> Array:
	if upgrade_data.is_empty():upgrade_data=JSON.parse_string(FileAccess.get_file_as_string("res://data/upgrades.json"))
	return upgrade_data

static func events() -> Array:
	if event_data.is_empty():event_data=JSON.parse_string(FileAccess.get_file_as_string("res://data/events.json"))
	return event_data

static func apply_upgrade_effects(owned: Dictionary, definitions: Array = []) -> Dictionary:
	var result={"energy_bonus":0,"mirror_auto":false,"mirror_cost":1,"shadow_cost":1,"bell_cost":1,
		"bell_duration":6.0,"intuition_uses":0,"intuition_cost":1,"damage_multiplier":1.0,"correct_bonus":0}
	var data=upgrades() if definitions.is_empty() else definitions
	for item in data:
		assert(result.has(item.effect_target),"Unknown upgrade target")
		assert(item.effect_type in ["add","set","multiply"],"Unknown upgrade operation")
		var count=clampi(int(owned.get(item.id,0)),0,int(item.max_stacks))
		for level in range(count):
			match item.effect_type:
				"add":result[item.effect_target]+=item.effect_value
				"set":result[item.effect_target]=item.effect_value
				"multiply":result[item.effect_target]*=item.effect_value
	return result

static func seed_for(run_seed: int, night: int, stream: int = 0) -> int:
	# Separate streams: buying or inspecting never changes future guests.
	return (run_seed % 2000000000 + night * 104729 + stream * 130363) % 2147483647

static func shop_offers(shop_seed: int, owned: Dictionary, definitions: Array = []) -> Array:
	var data=upgrades() if definitions.is_empty() else definitions
	var available: Array=[]
	for item in data:
		if int(owned.get(item.id,0))<int(item.max_stacks):available.append(item)
	var rng=RandomNumberGenerator.new()
	rng.seed=shop_seed
	var result: Array=[]
	while not available.is_empty() and result.size()<3:
		var at=rng.randi_range(0,available.size()-1)
		result.append(available[at].duplicate(true))
		available.remove_at(at)
	return result

static func coin_reward(verdict: Dictionary, effects: Dictionary) -> int:
	if verdict.correct:
		return 10+int(effects.correct_bonus) if verdict.supported else int(N.read("balance").unsupported_reject_reward)
	return int(N.read("balance").human_reject_coins) if verdict.human else -10

static func owned_text(owned: Dictionary) -> String:
	var names: Array=[]
	for item in upgrades():
		var count=int(owned.get(item.id,0))
		if count>0:names.append(item.name+(" ×%d" % count if count>1 else ""))
	return "、".join(names) if not names.is_empty() else "尚無升級"

static func energy_penalty(nights: Array, settings: Dictionary) -> int:
	return int(settings.low_safety_energy_penalty) if not nights.is_empty() and int(nights[-1].safety)<int(settings.low_safety_threshold) else 0

static func reward_parts(verdict: Dictionary, effects: Dictionary, returning: bool, apology_value: int) -> Dictionary:
	var base=coin_reward(verdict,{"correct_bonus":0})
	var overtime=int(effects.correct_bonus) if verdict.correct and verdict.supported else 0
	var apology=apology_value if returning and verdict.human and verdict.allow else 0
	return {"base":base,"overtime":overtime,"apology":apology,"total":base+overtime+apology}

static func base_energy(guest_count: int) -> int:
	return maxi(int(N.read("balance").minimum_base_energy),int(ceil(guest_count*float(N.read("balance").energy_per_guest))))
