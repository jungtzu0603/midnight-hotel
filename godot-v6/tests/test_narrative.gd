extends SceneTree
const C=preload("res://scripts/cases.gd")
const N=preload("res://scripts/narrative.gd")
const P=preload("res://scripts/progression.gd")
var game
var checks=0
var failures=[]
func check(value: bool, message: String):
	checks+=1
	if not value and message not in failures:failures.append(message)
func _init():call_deferred("run")
func receive():
	if game.phase=="arrival":game.advance_world(5)
	game.finish_opening()
func texts(node: Node) -> String:
	var result=""
	if node is Label or node is RichTextLabel:result+=node.text+"\n"
	for child in node.get_children():result+=texts(child)
	return result
func snapshot(seed_value: int) -> Array:
	var nights=[]
	for n in range(1,6):
		var event=P.events()[n-1]
		var seed_n=P.seed_for(seed_value,n)
		var returning=N.return_candidate(seed_n,nights)
		var guests=C.generate(seed_n,int(event.guest_count),event.mimic_probability,returning)
		var records=[]
		for g in guests:
			var r=C.judge(g,g.returning or not g.human,"mirror")
			r.guest=g
			records.append(r)
		nights.append({"night":n,"guests":guests,"records":records,"traces":N.traces_for(seed_value,nights),"returnee":returning})
	return nights
func run():
	var tones={true:{},false:{}}
	var props={true:{},false:{}}
	var incidents={true:{},false:{}}
	var humans=0
	var false_alarms=0
	var mimics=0
	var misses=0
	for seed_value in range(1000):
		var guests=C.generate(seed_value,6,.5)
		check(guests==C.generate(seed_value,6,.5),"same seed narrative")
		var openings=[]
		var incident_count=0
		for g in guests:
			check(g.opener.id not in openings,"unique opener per night")
			openings.append(g.opener.id)
			tones[g.human][g.opener.tone]=true
			props[g.human][g.prop.id]=true
			check(g.appearance.prop==g.reflection.prop,"prop reflection consistent")
			var before=C.violations(g)
			if not g.incident.is_empty():
				incident_count+=1
				incidents[g.human][g.incident.id]=true
				check(not C.judge(g,false,g.incident.id).supported,"incident is not a rejection reason")
			g.incident={"id":"arbitrary","bias":1.0}
			check(C.violations(g)==before,"incident does not mutate flaws")
			if g.human:
				humans+=1
				if g.intuition_alarm:false_alarms+=1
			else:
				mimics+=1
				if not g.intuition_alarm:misses+=1
			var public=C.public_profile(g)
			check(public.keys()==["name","job","purpose","personality","answers"],"public profile exact whitelist")
			for forbidden in ["human","flaws","intuition_alarm","incident","bias","weight_human","weight_mimic"]:
				check(not public.has(forbidden),"private key excluded "+forbidden)
		check(incident_count in [1,2],"one or two incident guests")
	for human in [true,false]:
		check(tones[human].size()==3,"all tones for each identity")
		check(props[human].size()>=6,"all props for each identity")
		check(incidents[human].size()>=8,"all incidents for each identity")
	var miss_rate=float(misses)/mimics
	check(miss_rate>.12 and miss_rate<.18,"mimic intuition about 15 percent misses")
	var rate=float(false_alarms)/humans
	check(rate>.12 and rate<.18,"human intuition about 15 percent")
	var human_guest=C.generate(123,5,0)[0]
	var rejected=C.judge(human_guest,false,"mirror")
	rejected.guest=human_guest
	var last={"night":1,"guests":[human_guest],"records":[rejected],"safety":100}
	var returns=0
	var returning_example={}
	for seed_value in range(1000):
		var r=N.return_candidate(seed_value,[last])
		check(r==N.return_candidate(seed_value,[last]),"return reproducibility")
		if r.is_empty():continue
		returns+=1
		returning_example=r
		var guests=C.generate(seed_value,6,.6,r)
		var names=[]
		var count=0
		for g in guests:
			check(g.name not in names,"return keeps unique names")
			names.append(g.name)
			if g.returning:
				count+=1
				check(g.human and C.violations(g).is_empty(),"returner human without flaws")
				check(g.name==human_guest.name and g.prop==human_guest.prop and g.appearance==human_guest.appearance,"return preserves person")
		check(count==1 and guests.size()==6,"return replaces one slot")
	check(returns>450 and returns<550,"return about 50 percent")
	var second_rejection=C.judge(returning_example,false,"mirror")
	second_rejection.guest=returning_example
	var again={"night":2,"guests":[returning_example],"records":[second_rejection],"safety":100}
	for seed_value in range(50):check(N.return_candidate(seed_value,[last,again]).is_empty(),"same person cannot return twice")
	var mimic=C.generate(87,5,1)[0]
	var bad=C.judge(mimic,true,"")
	bad.guest=mimic
	check(N.traces_for(42,[]).is_empty(),"no trace before first night")
	var trace_night={"night":1,"records":[bad]}
	var trace1=N.traces_for(42,[trace_night])
	check(trace1.size()==1 and trace1[0].visible_from_night==2,"trace next night")
	trace_night.records=[bad,bad,bad,bad,bad]
	var trace3=N.traces_for(42,[trace_night])
	check(trace3.size()==3 and trace3[0]==trace1[0],"trace limit and stable prefix")
	check(trace3==N.traces_for(42,[trace_night]),"trace reproducibility")
	check(P.energy_penalty([{"safety":49}],N.read("consequences"))==1,"safety below50 penalty")
	check(P.energy_penalty([{"safety":50}],N.read("consequences"))==0,"safety exactly50 no penalty")
	check(P.energy_penalty([],N.read("consequences"))==0,"firstnight no penalty")
	for item in P.upgrades():
		if item.id=="intuition":check(item.price==50,"intuition price50")
	check(snapshot(42)==snapshot(42),"full five-night consequences reproducible")
	game=load("res://game/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.muted=true
	game.rain.stop()
	game.start_game(42)
	game.advance_world(5)
	check(game.phase=="opening" and game.story_panel.visible,"opening visible before reception")
	game.advance_world(4.1)
	check(game.phase=="active","opening auto completes")
	game.selected_reason="ceiling"
	game.decide(false)
	check(game.phase=="active" and game.records.is_empty(),"runtime rejects incident reason")
	# Deliver a real return guest through the campaign transition.
	var found=-1
	for seed_value in range(100):
		if not N.return_candidate(P.seed_for(seed_value,2),[last]).is_empty():found=seed_value;break
	game.start_game(found)
	game.nights=[last.duplicate(true)]
	game.night_number=2
	game.owned={"battery":1,"overtime":1}
	game.nights[0].safety=49
	game.start_night()
	check(game.energy==7 and game.low_safety_penalty==1,"event battery safety stack")
	check(game.guests.size()==5 and not game.returnee.is_empty(),"actual campaign returner")
	while game.index<game.guests.size():
		receive()
		var g=game.current()
		var before=game.coins
		game.selected_reason="" if g.human else g.flaws[0]
		game.decide(g.human)
		if g.returning:
			check(game.coins-before==18,"return10 overtime3 apology5")
			check(game.records[-1].reward_parts.apology==5 and game.records[-1].reward_parts.overtime==3,"separate reward parts")
		game.advance_world(4)
	game.advance_world(20)
	check(texts(game.ui).contains("賠罪酬勞 +5"),"apology visible at dawn")
	check(C.ending(game.all_records())=="安靜的遺憾","return redemption does not erase original error")
	check(game.export_data().nights[-1].returnee.human,"export returner")
	# Fuse changes next-night capacity through the actual safety calculation.
	for fused in [false,true]:
		game.start_game(42)
		game.owned={"fuse":1} if fused else {}
		game.start_night()
		var victims=C.generate(900,5,1)
		var residents=C.generate(901,5,0)
		game.guests=[victims[0],victims[1],victims[2],residents[0],residents[1]]
		while game.index<game.guests.size():
			receive()
			game.decide(true)
			game.advance_world(4)
		game.advance_world(20)
		check(game.safety==(70 if fused else 40),"fuse nightly safety outcome")
		game.open_shop()
		game.next_night()
		check(game.energy==(7 if fused else 6),"fuse prevents next-night energy penalty")
		check(game.traces.size()==3,"three actual admissions produce three next-night traces")
	game.start_game(42)
	check(game.traces.is_empty() and game.returnee.is_empty() and game.incident_log.is_empty(),"reset narrative progress")
	game.queue_free()
	await process_frame
	if failures.is_empty():print("PASS: ",checks," narrative checks; 1000 seeds, tone/prop/incident overlap, returns ",returns,"/1000, human intuition rate ",rate,", traces, rewards, privacy, reset, deterministic campaign.")
	else:
		for f in failures:push_error(f)
	quit(0 if failures.is_empty() else 1)
