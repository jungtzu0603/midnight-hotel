extends RefCounted

const Narrative=preload("res://scripts/narrative.gd")

const IDS = ["mirror", "shadow", "bell"]

static func pools() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/pools.json"))

static func pick(items: Array, rng: RandomNumberGenerator):
	return items[rng.randi_range(0, items.size()-1)]

static func generate(night_seed: int, guest_count: int = 5, mimic_probability: float = 0.45, returning: Dictionary = {}) -> Array:
	var data = pools()
	var rng = RandomNumberGenerator.new()
	rng.seed = night_seed
	var guests: Array = []
	var used_names: Array = []
	for i in range(guest_count):
		var person_name = pick(data.surnames, rng)+pick(data.given, rng)
		while person_name in used_names:
			person_name = pick(data.surnames, rng)+pick(data.given, rng)
		used_names.append(person_name)
		var profession: Dictionary = pick(data.jobs, rng)
		var human = rng.randf() >= mimic_probability
		var flaws: Array = []
		if not human:
			flaws.append(pick(IDS, rng))
			if rng.randf() < 0.3:
				var second = pick(IDS, rng)
				if second not in flaws: flaws.append(second)
		var appearance = {"coat":pick(data.coats,rng), "hair":pick(data.hairs,rng), "skin":pick(data.skins,rng), "style":rng.randi_range(0,3), "accessory":rng.randi_range(0,2)}
		var reflection = appearance.duplicate(true)
		var mirror_missing = false
		if "mirror" in flaws:
			if rng.randf()<0.45: mirror_missing = true
			else:
				var other = data.coats.duplicate()
				other.erase(appearance.coat)
				reflection.coat = pick(other,rng)
				reflection.style = (appearance.style+1)%4
		var guest = {"id":"%s-%d" % [night_seed,i], "name":person_name, "job":profession.job, "purpose":profession.purpose,
			"personality":pick(data.personalities,rng), "human":human, "flaws":flaws, "appearance":appearance,
			"reflection":reflection,"mirror_missing":mirror_missing,"shadow_missing":"shadow" in flaws,"white_eyes":"bell" in flaws}
		guest["opening"]="你好，我叫%s。來這裡%s，想住一晚。" % [person_name,profession.purpose]
		guest["answers"]={"工作":"我是%s，這次來%s。" % [profession.job,profession.purpose],
			"心情":pick(["今天累得不太想說話，希望房間安靜一點。","這裡比我想像的暗。你每天都值夜班嗎？","雨一直沒停，我想早點休息。"],rng),
			"檢查":"你可以使用櫃檯的檢查工具。請讓我知道什麼時候結束。",
			"外觀":"鏡子就在旁邊，你可以自己看看。我只想先辦好入住。"}
		guests.append(guest)
	return Narrative.decorate(guests,night_seed,returning)

static func violations(g: Dictionary) -> Array:
	var result: Array = []
	if g.mirror_missing or g.appearance != g.reflection: result.append("mirror")
	if g.shadow_missing: result.append("shadow")
	if g.white_eyes: result.append("bell")
	return result

static func judge(g: Dictionary, allow: bool, reason: String = "") -> Dictionary:
	var correct = g.human == allow
	var supported = allow or (reason in IDS and reason in violations(g))
	return {"name":g.name,"human":g.human,"allow":allow,"reason":reason,"correct":correct,"supported":supported,
		"delta":(10 if supported else int(Narrative.read("balance").unsupported_reject_reward)) if correct else (-5 if g.human else -10),"damage":20 if allow and not g.human else 0,
		"flaws":violations(g)}

static func ending(records: Array) -> String:
	var perfect = true
	for r in records:
		if r.allow and not r.human: return "有人留在旅館裡"
		if not r.correct or not r.supported: perfect = false
	return "平安天亮" if perfect else "安靜的遺憾"

static func offline(g: Dictionary, question: String) -> String:
	# Inspection-specific words win over broad phrases such as "怎麼了".
	for word in ["鏡", "倒影", "衣服", "頭髮", "長相"]:
		if word in question:return g.answers["外觀"]
	for word in ["燈", "鈴", "檢查", "影子", "眼睛", "異常"]:
		if word in question:return g.answers["檢查"]
	for word in ["剛才", "開場", "意思", "哥哥", "行李", "昨天", "怎麼了", "307", "那封信", "夜班員"]:
		if word in question:return g.opening_followup
	for word in ["工作", "職業", "目的", "做什麼"]:
		if word in question:return g.answers["工作"]
	if "名字" in question or "姓名" in question:return "我叫"+g.name+"。"
	return g.answers["心情"]

static func public_profile(g: Dictionary) -> Dictionary:
	var result = {}
	for key in ["name","job","purpose","personality","answers"]:
		result[key]=g[key]
	return result
