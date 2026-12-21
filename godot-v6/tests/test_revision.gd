extends SceneTree
const C=preload("res://scripts/cases.gd")
const N=preload("res://scripts/narrative.gd")
const P=preload("res://scripts/progression.gd")
const S=preload("res://scripts/story.gd")
var game
var checks=0
var failures=[]
func _init():call_deferred("run")
func check(ok: bool, message: String):
	checks+=1
	if not ok:failures.append(message)
func receive():
	if game.phase=="arrival":game.advance_world(5)
	game.finish_opening()
	game.player=Vector2(640,310)
	game.interact()
func setup_bell(upgraded: bool):
	game.start_game(42)
	game.owned={"silent_bell":1} if upgraded else {}
	game.start_night()
	var seed_value=0
	while true:
		var candidate=C.generate(seed_value,5,1)[0]
		if candidate.white_eyes:
			game.guests[0]=candidate
			break
		seed_value+=1
	receive()
	game.open_overlay("bell")
func run():
	game=load("res://game/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.qa=true
	game.muted=true
	game.rain.stop()
	check(game.credits_text().contains("113029415") and game.credits_text().contains("113029402"),"both student IDs")
	for upgraded in [false,true]:
		setup_bell(upgraded)
		var onset=float(game.current().bell_onset)
		check(onset>=2 and onset<=5,"reproducible 2-5 second onset")
		game.activate_inspection()
		check(not game.bell_reaction_visible() and not game.cached_results.bell.observed_white,"no instant white eyes")
		game._process(onset-.1)
		check(not game.bell_reaction_visible(),"no reaction before scheduled onset")
		game._process(.2)
		check(game.bell_reaction_visible() and game.cached_results.bell.observed_white,"visible reaction recorded after onset")
		check(not game.cached_results.bell.has("white_eyes"),"bell cache contains observation not secret answer")
		game._process(6.1-(onset+.1))
		check(game.bell_reaction_visible()==upgraded,"upgrade extends visible window past six seconds")
		game._process(4.1)
		check(not game.bell_reaction_visible(),"all reactions end by ten seconds")
		var before=game.energy
		game.close_overlay()
		game.open_overlay("bell")
		check(game.review_mode and not game.bell_reaction_visible() and game.energy==before,"free review never replays eyes")
		check(game.bell_observation_text().contains("有看到"),"positive observation survives review")
	setup_bell(false)
	game.activate_inspection()
	game._process(1)
	game.close_overlay()
	game.open_overlay("bell")
	check(not game.bell_reaction_visible() and not game.cached_results.bell.observed_white,"early close cannot reveal hidden answer")
	check(game.bell_observation_text().contains("提前中止"),"incomplete review warns about missed reaction")
	game.activate_inspection()
	game._process(float(game.current().bell_onset)+.1)
	check(game.cached_results.bell.observed_white,"paid retry records actually displayed reaction")
	game.activate_inspection()
	game.close_overlay()
	game.open_overlay("bell")
	check(game.cached_results.bell.observed_white and not game.bell_reaction_visible(),"early repeat cannot erase previously observed evidence")
	var human=C.generate(123,5,0)[0]
	check(C.offline(human,"你眼睛怎麼了？")==human.answers["檢查"],"inspection keywords precede story")
	check(C.offline(human,"剛才那句話是什麼意思？")==human.opening_followup,"explicit story followup")
	for reverse in [false,true]:
		game.start_game(42)
		game.guests=C.generate(123,2,0)
		for i in range(2):
			receive()
			game.selected_reason="mirror"
			game.decide((i==0) if reverse else (i==1))
			game.advance_world(4)
		game.advance_world(20)
		check(game.score==5 and game.nights[0].raw_score==5,"score order independence")
	var mimic=C.generate(3,5,1)[0]
	var bad_reason=""
	for key in C.IDS:
		if key not in mimic.flaws:bad_reason=key
	check(P.coin_reward(C.judge(human,false,"mirror"),P.apply_upgrade_effects({}))==-5,"human false rejection costs five")
	check(P.coin_reward(C.judge(mimic,false,bad_reason),P.apply_upgrade_effects({}))==0,"wrong reason earns nothing")
	check(P.base_energy(5)==8 and P.base_energy(6)==9,"energy scales with count")
	game.start_game(42)
	for n in range(1,6):
		var carriers=game.guests.filter(func(g):return g.has("story_id"))
		check(carriers.size()==1,"one story carrier each night")
		var reproduce=C.generate(game.night_seed,int(game.event.guest_count),float(game.event.mimic_probability),game.returnee)
		S.decorate(reproduce,n,game.night_seed)
		check(reproduce==game.guests,"story preserves seeded campaign")
		while game.index<game.guests.size():
			receive()
			var g=game.current()
			if g.has("story_id"):
				var before=game.journal.size()
				game.ask("你眼睛怎麼了？")
				check(game.journal.size()==before,"inspection question does not collect story")
				game.ask("你剛才說的話是什麼意思？")
				check(game.journal.size()==before+1 and game.conversations[-1].text==g.opening_followup,"dialogue collects the actual chapter")
				game._process(0)
				check(game.story_progress_label.text.contains("已收錄"),"collected story gets visible feedback")
				game.ask("307 的信是什麼？")
				check(game.journal.size()==before+1,"chapter collected only once")
				check(C.public_profile(g).keys()==["name","job","purpose","personality","answers"],"story ID and truth excluded from profile")
			game.selected_reason="" if g.human else g.flaws[0]
			game.decide(g.human)
			game.advance_world(4)
		game.advance_world(20)
		check(game.nights[-1].story_clues.size()==1,"night snapshot stores chapter clue")
		if n<5:
			game.open_shop()
			game.next_night()
	check(game.journal.size()==5 and game.phase=="ending","five linked chapters reach final")
	check(S.epilogue(game.journal,C.ending(game.all_records())).contains("終於知道"),"complete story resolution")
	check(S.epilogue([],"安靜的遺憾").contains("還沒有拼完"),"no unearned full resolution")
	check(game.export_data().story_journal.size()==5,"export includes story progress")
	game.start_game(42)
	check(game.journal.is_empty(),"restart clears story progress")
	if failures.is_empty():print("PASS: ",checks," v6 revision checks: delayed observable bell/review, ten-second upgrade, score order, economics, energy, credits, offline priority, five story chapters and endings, whitelist and restart.")
	else:
		for message in failures:push_error(message)
	game.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
