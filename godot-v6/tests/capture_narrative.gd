extends SceneTree
const C=preload("res://scripts/cases.gd")
const N=preload("res://scripts/narrative.gd")
const P=preload("res://scripts/progression.gd")
var game
func _init():call_deferred("run")
func snap(name_value: String):
	game._process(0)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/"+name_value+".png")
	print("CAPTURE ",name_value)
func receive():
	if game.phase=="arrival":game.advance_world(5)
	game.finish_opening()
func decide_perfect():
	var g=game.current()
	game.selected_reason="" if g.human else g.flaws[0]
	game.decide(g.human)
	game.advance_world(4)
func run():
	game=load("res://game/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.qa=true
	game.muted=true
	game.rain.stop()
	root.set_disable_input(true)
	var incident_seed=0
	while true:
		var g=C.generate(P.seed_for(incident_seed,1),5,.25)[0]
		if not g.incident.is_empty() and g.incident.trigger=="desk":break
		incident_seed+=1
	game.start_game(incident_seed)
	game.advance_world(5)
	assert(game.phase=="opening")
	await snap("16_guest_opener")
	game.finish_opening()
	game.player=Vector2(640,310)
	game.interact()
	assert(game.incident_remaining>0)
	await snap("17_incident_desk")
	game.open_overlay("mirror")
	game.activate_inspection()
	await snap("17b_incident_tool")
	var seed_value=0
	while true:
		var guests=C.generate(P.seed_for(seed_value,1),5,.25)
		var records=[]
		for g in guests:
			var r=C.judge(g,not g.human,"mirror")
			r.guest=g
			records.append(r)
		var n={"night":1,"guests":guests,"records":records}
		if guests.any(func(g):return not g.human) and not N.return_candidate(P.seed_for(seed_value,2),[n]).is_empty():break
		seed_value+=1
	game.start_game(seed_value)
	while game.index<game.guests.size():
		receive()
		game.selected_reason="mirror"
		game.decide(not game.current().human)
		game.advance_world(4)
	game.advance_world(20)
	game.open_shop()
	game.next_night()
	assert(game.traces.size()>0 and not game.returnee.is_empty())
	await snap("18_traces_lobby")
	while game.index<game.guests.size():
		game.advance_world(5)
		if game.current().returning:
			assert(game.phase=="opening")
			await snap("19_returning_guest")
		game.finish_opening()
		decide_perfect()
	game.advance_world(20)
	assert(game.records.any(func(r):return r.reward_parts.apology==5))
	await snap("20_apology_summary")
	for n in range(3,6):
		game.open_shop()
		game.next_night()
		while game.index<game.guests.size():
			receive()
			decide_perfect()
		game.advance_world(20)
	game.show_night_detail(1)
	await snap("21_consequence_record")
	var f=FileAccess.open("res://evidence/consequence_sample.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(game.export_data(),"  "))
	f.close()
	print("PASS: narrative evidence captured from generated campaign seed ",seed_value," and incident seed ",incident_seed,"; no identity/prop overrides.")
	game.queue_free()
	await process_frame
	quit()
