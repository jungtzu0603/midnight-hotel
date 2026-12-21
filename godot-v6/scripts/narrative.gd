extends RefCounted
static var cache: Dictionary={}
static func read(name_value: String):
	if not cache.has(name_value):cache[name_value]=JSON.parse_string(FileAccess.get_file_as_string("res://data/"+name_value+".json"))
	return cache[name_value]

static func rng_for(seed_value: int, stream: int) -> RandomNumberGenerator:
	var rng=RandomNumberGenerator.new()
	rng.seed=(seed_value % 2000000000+stream*15485863)%2147483647
	return rng

static func weighted(items: Array, key: String, rng: RandomNumberGenerator) -> Dictionary:
	var total=0.0
	for item in items:total+=float(item[key])
	var at=rng.randf()*total
	for item in items:
		at-=float(item[key])
		if at<0:return item.duplicate(true)
	return items[-1].duplicate(true)

static func decorate(guests: Array, seed_value: int, returning: Dictionary = {}) -> Array:
	var opener_rng=rng_for(seed_value,1)
	var prop_rng=rng_for(seed_value,2)
	var incident_rng=rng_for(seed_value,3)
	var intuition_rng=rng_for(seed_value,4)
	var available: Array=read("openers").duplicate(true)
	if not returning.is_empty():
		var slot=rng_for(seed_value,5).randi_range(0,guests.size()-1)
		# Reuse an existing matching name's slot to preserve nightly uniqueness.
		for i in range(guests.size()):
			if guests[i].name==returning.name:slot=i
		var visitor=returning.duplicate(true)
		visitor.id=guests[slot].id
		visitor.returning=true
		guests[slot]=visitor
	for g in guests:
		g["person_id"]=g.get("person_id",g.id)
		g["returning"]=g.get("returning",false)
		g["return_from_night"]=g.get("return_from_night",0)
		if not g.returning:
			var props: Array=read("pools").props
			g["prop"]=props[prop_rng.randi_range(0,props.size()-1)].duplicate(true)
		g.appearance["prop"]=g.prop.id
		g.reflection["prop"]=g.prop.id
		var opener: Dictionary
		if g.returning:
			var lines: Array=read("consequences").return_lines
			opener=lines[opener_rng.randi_range(0,lines.size()-1)].duplicate(true)
			opener["tone"]="normal"
		else:
			opener=weighted(available,"weight_human" if g.human else "weight_mimic",opener_rng)
			available=available.filter(func(item):return item.id!=opener.id)
		g["opener"]=opener
		g.opening=opener.text
		g["opening_followup"]=opener.followup
		g.answers["心情"]=opener.followup
		g["incident"]={}
		var intuition_roll=intuition_rng.randf()
		g["intuition_alarm"]=(intuition_roll<float(read("consequences").intuition_false_positive)) if g.human else (intuition_roll>=float(read("balance").intuition_miss_rate))
		g["bell_onset"]=rng_for(seed_value,200+int(guests.find(g))).randf_range(float(read("balance").bell_onset_min),float(read("balance").bell_onset_max))
		g["anomaly_delay"]=rng_for(seed_value,100+int(guests.find(g))).randf_range(9,16)
	var slots: Array=[]
	for i in range(guests.size()):slots.append(i)
	var count=mini(guests.size(),incident_rng.randi_range(1,2))
	var incident_pool: Array=read("incidents").duplicate(true)
	for n in range(count):
		var pos=incident_rng.randi_range(0,slots.size()-1)
		var g: Dictionary=guests[slots.pop_at(pos)]
		for item in incident_pool:
			# Both identities have strictly positive weight, even at bias endpoints.
			item["weight"]=1.2-float(item.bias) if g.human else .2+float(item.bias)
		var selected=weighted(incident_pool,"weight",incident_rng)
		selected.erase("weight")
		g.incident=selected
		incident_pool=incident_pool.filter(func(item):return item.id!=selected.id)
	return guests

static func return_candidate(seed_value: int, nights: Array) -> Dictionary:
	if nights.is_empty():return {}
	var already: Array=[]
	for night in nights:
		for g in night.guests:
			if g.get("returning",false):already.append(g.get("person_id",g.id))
	var candidates: Array=[]
	for r in nights[-1].records:
		if r.human and not r.allow and not r.guest.get("returning",false) and r.guest.get("person_id",r.guest.id) not in already:
			candidates.append(r.guest)
	if candidates.is_empty():return {}
	var rng=rng_for(seed_value,6)
	if rng.randf()>=float(read("consequences").return_probability):return {}
	var result: Dictionary=candidates[rng.randi_range(0,candidates.size()-1)].duplicate(true)
	result["returning"]=true
	result["return_from_night"]=nights[-1].night
	return result

static func traces_for(run_seed: int, nights: Array) -> Array:
	var admissions: Array=[]
	for night in nights:
		for r in night.records:
			if r.allow and not r.human:admissions.append({"guest_id":r.guest.id,"night":night.night})
	var pool: Array=read("consequences").traces.duplicate(true)
	var rng=rng_for(run_seed,7)
	var result: Array=[]
	for i in range(mini(admissions.size(),int(read("consequences").trace_limit))):
		var item: Dictionary=pool.pop_at(rng.randi_range(0,pool.size()-1))
		item["origin_guest_id"]=admissions[i].guest_id
		item["visible_from_night"]=int(admissions[i].night)+1
		result.append(item)
	return result
