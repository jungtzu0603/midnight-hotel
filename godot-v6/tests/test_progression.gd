extends SceneTree
const Cases=preload("res://scripts/cases.gd")
const P=preload("res://scripts/progression.gd")
var game
var failures: Array=[]
var checks=0
func check(value: bool, message: String):
	checks+=1
	if not value:failures.append(message)
func _init():call_deferred("run")
func setup(owned: Dictionary = {}):
	game.start_game(42)
	game.owned=owned.duplicate(true)
	game.start_night()
	step()
	game.player=Vector2(640,310)
	game.interact()
func fixture(human: bool) -> Dictionary:
	var seed_value=0
	while true:
		for g in Cases.generate(seed_value):
			if g.human==human:return g.duplicate(true)
		seed_value+=1
	return {}
func set_guest(human: bool):game.guests[game.index]=fixture(human)
func complete_night(mode: String = "perfect"):
	for i in range(game.guests.size()):
		if game.phase=="arrival":step()
		var g=game.current()
		var allow=g.human
		game.selected_reason="" if g.human else g.flaws[0]
		if mode=="allow":allow=true
		elif mode=="wrong_reason" and not g.human:
			for key in Cases.IDS:
				if key not in g.flaws:game.selected_reason=key;break
		game.decide(allow)
		step()
	game.advance_world(20)
func run():
	game=load("res://game/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.qa=true
	game.muted=true
	game.rain.stop()
	setup()
	check(game.coins==0 and game.energy==8,"starts with 0 coins and 8 energy")
	game.open_overlay("mirror")
	check(game.energy==8 and not game.inspection_active,"opening tool costs nothing")
	game.activate_inspection()
	check(game.energy==7 and game.energy_log.size()==1,"execution costs one")
	game.close_overlay()
	game.open_overlay("mirror")
	check(game.energy==7 and game.review_mode and game.inspection_active,"reopen shows cached result free")
	game.activate_inspection()
	check(game.energy==6 and not game.review_mode,"repeat execution costs another")
	game.open_overlay("bell")
	game.activate_inspection()
	check(game.bell_remaining==6,"base bell six seconds")
	game._process(6.1)
	check(not game.inspection_active,"live bell ends")
	game.review_inspection()
	check(game.review_mode and game.energy==5,"bell static review free")
	while game.energy>0:game.activate_inspection()
	check(game.energy==0 and game.inspect_button.disabled,"button disabled at zero")
	var log_size=game.energy_log.size()
	game.activate_inspection()
	check(game.energy==0 and game.energy_log.size()==log_size,"runtime guard cannot overspend")
	game.open_overlay("shadow")
	check(game.inspect_button.disabled and not game.inspection_active,"unseen tool blocked at zero")
	game.open_overlay("chat")
	game.ask("今天心情如何？")
	check(game.energy==0 and game.questions==1,"dialogue free")
	game.close_overlay()
	game.selected_reason=Cases.IDS[0]
	game.decide(false)
	step()
	step()
	check(game.cached_results.is_empty(),"cache reset for next guest")
	setup({"battery":3})
	check(game.energy_capacity==11 and game.energy==11,"battery stacks to +3")
	check(P.apply_upgrade_effects({"battery":99}).energy_bonus==3,"effects clamp to stack cap")
	setup({"wide_mirror":1})
	game.open_overlay("mirror")
	check(game.inspection_active and game.review_mode and game.energy==8,"wide mirror automatic and free")
	game.activate_inspection()
	check(game.energy==8,"wide mirror cannot charge")
	setup({"bulb":1})
	game.energy=0
	game.open_overlay("shadow")
	check(not game.inspect_button.disabled,"free lamp enabled at zero")
	game.activate_inspection()
	check(game.energy==0 and game.inspection_active and game.energy_log[-1].cost==0,"lamp upgrade zero-cost execution")
	setup({"silent_bell":1})
	game.open_overlay("bell")
	game.activate_inspection()
	check(game.bell_remaining==10,"upgraded bell ten seconds")
	game._process(9.9)
	check(game.inspection_active,"ten-second effect not early")
	game._process(.2)
	check(not game.inspection_active,"ten-second effect ends")
	for human in [true,false]:
		setup({"intuition":1})
		set_guest(human)
		game.open_overlay("intuition")
		game.use_intuition()
		check(game.intuition_results[game.current().id]==("有異常" if game.current().intuition_alarm else "無明顯異常"),"intuition exact non-specific wording")
		check(game.energy==7 and game.intuition_remaining==0,"intuition consumes one energy and one use")
		game.use_intuition()
		check(game.energy==7,"intuition cannot repeat")
		check(Cases.public_profile(game.current()).keys()==["name","job","purpose","personality","answers"],"intuition not in AI profile")
	setup({"intuition":1})
	game.energy=0
	game.open_overlay("intuition")
	game.use_intuition()
	check(game.intuition_remaining==1 and game.intuition_results.is_empty(),"intuition blocked without energy")
	game.night_number=2
	game.start_night()
	check(game.intuition_remaining==1 and game.energy==7,"intuition/energy reset next night")
	setup({"fuse":1})
	set_guest(false)
	game.decide(true)
	check(game.safety==90 and game.records[-1].base_damage==20,"fuse halves safety damage")
	check(game.pending_anomalies.size()==1 and game.anomaly_level==0,"fuse still schedules delayed anomaly")
	check(game.pending_anomalies[0]-game.elapsed>=9 and game.pending_anomalies[0]-game.elapsed<=16,"delay 9–16 seconds")
	check(Cases.ending(game.records)=="有人留在旅館裡","fuse does not conceal infiltration ending")
	for overtime in [false,true]:
		for scenario in ["human_allow","mimic_reject","wrong_reason","human_reject","mimic_allow"]:
			setup({"overtime":1} if overtime else {})
			set_guest(scenario in ["human_allow","human_reject"])
			game.coins=30
			var allow=scenario in ["human_allow","mimic_allow"]
			if not allow:
				game.selected_reason="mirror"
				if scenario=="mimic_reject":game.selected_reason=game.current().flaws[0]
				if scenario=="wrong_reason":
					for key in Cases.IDS:
						if key not in game.current().flaws:game.selected_reason=key;break
			game.decide(allow)
			var expected={"human_allow":10,"mimic_reject":10,"wrong_reason":0,"human_reject":-5,"mimic_allow":-10}[scenario]
			if overtime and scenario in ["human_allow","mimic_reject"]:expected+=3
			check(game.coins==30+expected,"coins + overtime rules: "+scenario)
			check(game.income==expected,"night net actual change: "+scenario)
	setup()
	set_guest(false)
	game.coins=3
	game.decide(true)
	check(game.coins==0 and game.income==-3 and game.coin_losses==3,"coin floor and actual loss")
	setup()
	for n in range(1,6):
		game.night_number=n
		game.start_night()
		check(game.energy==[8,7,9,8,9][n-1],"event energy night %d" % n)
		check(game.guests.size()==[5,5,6,5,5][n-1],"event count night %d" % n)
		check(game.event.mimic_probability==[.25,.45,.45,.6,.5][n-1],"event probability")
	var first=P.shop_offers(42,{})
	check(first==P.shop_offers(42,{}),"shop reproducibility")
	var ids=[]
	for item in first:ids.append(item.id)
	check(ids.size()==3 and ids[0]!=ids[1] and ids[1]!=ids[2] and ids[0]!=ids[2],"shop unique three offers")
	var full={}
	for item in P.upgrades():full[item.id]=item.max_stacks
	check(P.shop_offers(42,full).is_empty(),"all maxed produces empty shop")
	full.battery=2
	var remaining=P.shop_offers(42,full)
	check(remaining.size()==1 and remaining[0].id=="battery","maxed excluded, fewer than three")
	var custom={"id":"custom_battery","name":"測試電池","description":"資料驅動測試","price":1,"max_stacks":2,"effect_type":"add","effect_target":"energy_bonus","effect_value":2}
	check(P.apply_upgrade_effects({"custom_battery":2},[custom]).energy_bonus==4,"new JSON item uses generic effect function")
	# Full campaigns cover all event transitions and the sixth guest.
	for mode in ["perfect","wrong_reason","allow"]:
		game.start_game(42)
		var seen_guests=0
		for n in range(1,6):
			complete_night(mode)
			seen_guests+=game.guests.size()
			check(game.nights.size()==n,"one snapshot per night")
			game.finish_night()
			check(game.nights.size()==n,"no duplicate nightly payout")
			if n<5:
				check(game.phase=="night_summary","night summary before shop")
				game.open_shop()
				var saved=game.offers.duplicate(true)
				game.open_shop()
				check(game.offers==saved,"shop reopening does not reroll")
				game.next_night()
				check(game.score==0 and game.safety==100,"night score/safety reset")
		check(seen_guests==26 and game.all_records().size()==26,"26 sequential guests across five nights")
		var expected={"perfect":"平安天亮","wrong_reason":"安靜的遺憾","allow":"有人留在旅館裡"}[mode]
		check(game.phase=="ending" and Cases.ending(game.all_records())==expected,"full campaign ending "+mode)
		game.open_shop()
		check(game.phase=="ending","no final-night shop")
		var data=game.export_data()
		check(data.seed==42 and data.nights.size()==5 and data.has("purchases"),"campaign export")
		for night in data.nights:
			check(night.has("event") and night.has("guests") and night.has("energy_log"),"export night fields")
			for r in night.records:check(r.has("note") and r.has("conversation") and r.has("guest"),"export guest fields")
	# A real-human rejection must never count as a perfect ending.
	var hr=Cases.judge(fixture(true),false,"mirror")
	check(Cases.ending([hr])=="安靜的遺憾","human rejection ending")
	# Five wrong admissions, even at safety zero, still reach dawn.
	setup()
	for i in range(game.guests.size()):game.guests[i]=fixture(false)
	complete_night("allow")
	check(game.safety==0 and game.phase=="night_summary","zero safety reaches dawn")
	# Real purchases and limits with a deterministic shop containing a battery.
	game.coins=100
	game.open_shop()
	game.offers=[P.upgrades()[0],P.upgrades()[1],P.upgrades()[2]]
	game.buy_upgrade("battery")
	game.buy_upgrade("battery")
	check(game.owned.battery==2 and game.shop_buys==2 and game.coins==70,"two stack purchases per shop")
	game.buy_upgrade("battery")
	check(game.owned.battery==2 and game.coins==70,"third purchase blocked")
	game.open_shop()
	check(game.shop_buys==2,"reopen preserves purchase limit")
	game.next_night()
	check(game.energy==8 and game.low_safety_penalty==1 and game.coins==70 and game.owned.battery==2,"owned upgrades and coins carry into power outage night")
	check(game.energy_log.is_empty(),"energy log resets nightly")
	game.start_game(42)
	check(game.night_number==1 and game.coins==0 and game.owned.is_empty() and game.nights.is_empty() and game.purchases.is_empty() and game.energy_log.is_empty(),"restart clears campaign")
	if failures.is_empty():print("PASS: ",checks," progression checks: energy/cache, seven upgrades, intuition privacy, income/floor, events, deterministic shop, stack/cap, all three five-night endings, export and restart.")
	else:
		for message in failures:push_error(message)
	game.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)

func step():
	if game.phase=="arrival":
		game.advance_world(5)
		game.finish_opening()
	else:game.advance_world(4)
