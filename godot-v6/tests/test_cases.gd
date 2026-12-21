extends SceneTree
const Cases=preload("res://scripts/cases.gd")
const Progression=preload("res://scripts/progression.gd")
func _init():
	var seen={"mirror":0,"shadow":0,"bell":0}
	var rates=[]
	for e in Progression.events():
		var mimics=0
		for seed_value in range(1000):
			var guests=Cases.generate(seed_value,int(e.guest_count),float(e.mimic_probability))
			assert(guests==Cases.generate(seed_value,int(e.guest_count),float(e.mimic_probability)))
			assert(guests.size()==int(e.guest_count))
			var names=[]
			for g in guests:
				assert(g.name not in names)
				names.append(g.name)
				var flaws=Cases.violations(g)
				assert(flaws.size()==g.flaws.size())
				for flaw in flaws:
					assert(flaw in g.flaws)
					seen[flaw]+=1
				assert(flaws.is_empty() if g.human else flaws.size() in [1,2])
				if not g.human:mimics+=1
				assert(Cases.public_profile(g).keys()==["name","job","purpose","personality","answers"])
				var verdict=Cases.judge(g,g.human,"" if g.human else flaws[0])
				assert(verdict.correct and verdict.supported and verdict.delta==10)
		var rate=float(mimics)/(1000*int(e.guest_count))
		assert(absf(rate-float(e.mimic_probability))<.04)
		rates.append({"event":e.id,"actual_rate":rate})
	for feature in seen:assert(seen[feature]>0)
	print("PASS: 1000 seeds × 5 event settings = 26,000 guests. Reproducibility, unique names, 0 human flaws, 1–2 mimic flaws, all three flaws, per-event counts/probabilities, AI whitelist. ",rates)
	quit()
