extends SceneTree
const Cases=preload("res://scripts/cases.gd")
var game
var failures: Array=[]
func check(value: bool, message: String) -> void:
	if not value:failures.append(message)
func _init() -> void:
	call_deferred("run")
func run() -> void:
	game=load("res://game/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.muted=true
	game.rain.stop()
	game.qa=true
	check(game.phase=="title","title startup")
	game.start_game(12)
	check(game.guests.size()==5 and game.phase=="arrival","five guests, gradual arrival")
	game.player=Vector2(1100,600)
	game.interact()
	check(game.view=="lobby" and game.overlay=="","no distant interaction")
	step()
	check(game.phase=="active","arrival completed")
	game.player=Vector2(215,355)
	check(game.overlay=="","proximity alone must not open content")
	var e=InputEventKey.new()
	e.keycode=KEY_E
	e.physical_keycode=KEY_E
	e.pressed=true
	game._unhandled_input(e)
	check(game.overlay=="rules","E opens nearby rules")
	check(not game.can_move(),"modal blocks movement")
	game.close_overlay()
	game.player=Vector2(640,310)
	game.interact()
	check(game.view=="desk","designated desk position enters first person")
	check(not game.can_move(),"desk blocks world movement")
	for section in ["mirror","shadow","bell","decision","chat"]:
		game.open_overlay(section)
		check(game.overlay==section and is_instance_valid(game.modal),"inspector "+section)
		check(game.ui.get_children().filter(func(c):return c==game.modal).size()==1,"one overlay at a time")
	for tool in ["mirror","shadow","bell"]:
		game.open_overlay(tool)
		check(not game.inspection_active,"must act before result")
		game.activate_inspection()
		check(game.inspection_active and tool in game.inspected,"tool reveals result")
		if tool=="bell":
			game._process(5.9)
			check(game.inspection_active,"bell visible for six seconds")
			game._process(.2)
			check(not game.inspection_active,"bell returns to normal")
			game.activate_inspection()
			check(game.inspection_active,"bell repeatable")
		game.close_overlay()
		check(not game.inspection_active and game.bell_remaining==0,"close resets tool")
	game.open_overlay("chat")
	game.question_box.grab_focus()
	check(not game.can_move(),"typing does not move player")
	game.ask("  ")
	check(game.questions==0,"blank question")
	for i in range(6):game.ask("你今天心情如何？")
	check(game.questions==5 and game.conversations.size()==11,"five question cap")
	game.close_overlay()
	game.open_overlay("decision")
	game.note_box.text="證據".repeat(200)
	game.save_note()
	check(game.notes[game.current().id].length()==300,"note cap")
	game.close_overlay()
	game._process(0)
	check(not game.hud.text.contains("分數") and not game.hud.text.contains("安全") and not game.hud.text.contains("偽人"),"no outcome leak in HUD")
	game.selected_reason=""
	game.decide(false)
	check(game.phase=="active","rejection needs selected evidence")
	# Complete a perfect night and ensure duplicate inputs cannot consume a second guest.
	game.start_game(12)
	for i in range(game.guests.size()):
		step()
		check(game.index==i and game.phase=="active","sequential arrival")
		var g=game.current()
		if not g.human:game.selected_reason=g.flaws[0]
		game.decide(g.human)
		game.decide(g.human)
		check(game.records.size()==i+1,"duplicate decision ignored")
		check(game.phase=="departure" and game.index==i,"wait for guest to leave")
		step()
	check(game.phase=="closing","fifth guest does not end night instantly")
	game.advance_world(20)
	check(game.phase=="night_summary" and game.score==game.guests.size()*10 and game.safety==100,"dawn ending")
	# Misadmission schedules, rather than immediately reveals, consequences.
	var chosen=0
	while Cases.generate(game.Progression.seed_for(chosen,1),5,.25)[0].human:chosen+=1
	game.start_game(chosen)
	step()
	game.decide(true)
	check(game.anomaly_level==0 and game.pending_anomalies.size()==1,"delayed symptoms")
	var delay=game.pending_anomalies[0]-game.elapsed
	check(delay>=9 and delay<=16,"bounded delay")
	game.advance_world(delay-.1)
	check(game.anomaly_level==0,"no symptom before due time")
	game.advance_world(.2)
	check(game.anomaly_level==1,"symptom appears after delay")
	check(game.phase!="ending","misadmission never instant game over")
	# Even an all-mimic night can reach dawn after five wrong approvals.
	var dangerous=0
	while Cases.generate(game.Progression.seed_for(dangerous,1),5,.25).any(func(g):return g.human):dangerous+=1
	game.start_game(dangerous)
	for i in range(game.guests.size()):
		step()
		game.decide(true)
		step()
	check(game.phase=="closing" and game.safety==0,"zero safety still reaches closing")
	game.advance_world(20)
	check(game.phase=="night_summary" and game.records.size()==game.guests.size(),"zero safety reaches dawn")
	game.start_game(99)
	check(game.anomaly_level==0 and game.pending_anomalies.is_empty() and game.records.is_empty() and game.notes.is_empty(),"clean restart")
	step()
	game.player=Vector2(640,310)
	game.move_player(Vector2.DOWN,10)
	check(game.player.y<328,"collision prevents tunneling through desk")
	game.live=true
	game.ask("你今天心情如何？")
	var count=0
	while game.busy and count<270:
		await create_timer(.1).timeout
		count+=1
	check(not game.busy,"HTTP failure completes")
	check(game.conversations[-1].source.begins_with("離線備援"),"honest offline fallback")
	if failures.is_empty():print("PASS: proximity + E, first-person desk, single inspector, modal/input lock, five-question cap, note cap, hidden outcomes, required reason, sequential five guests, delayed symptoms, dawn, reset, collision, actual HTTP fallback.")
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
