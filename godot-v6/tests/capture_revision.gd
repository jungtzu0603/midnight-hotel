extends SceneTree
const C=preload("res://scripts/cases.gd")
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
	game.player=Vector2(640,310)
	game.interact()
func run():
	game=load("res://game/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.qa=true
	game.muted=true
	game.rain.stop()
	root.set_disable_input(true)
	game.start_game(42)
	game.show_journal()
	await snap("22_story_briefing")
	game.close_overlay()
	var captured=false
	for n in range(1,6):
		while game.index<game.guests.size():
			receive()
			var g=game.current()
			if g.has("story_id"):
				if not captured:await snap("23_clear_desk")
				game.open_overlay("chat")
				game.ask("你剛才說的話是什麼意思？")
				if not captured:await snap("24_story_dialogue")
				game.close_overlay()
				if not captured:
					game.show_journal()
					await snap("25_story_clue")
					game.close_overlay()
					captured=true
			game.selected_reason="" if g.human else g.flaws[0]
			game.decide(g.human)
			game.advance_world(4)
		game.advance_world(20)
		if n<5:
			game.open_shop()
			game.next_night()
	assert(game.journal.size()==5)
	await snap("26_story_final_summary")
	game.show_journal()
	await snap("27_story_resolution")
	var f=FileAccess.open("res://evidence/story_campaign_sample.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(game.export_data(),"  "))
	f.close()
	# A naturally generated first guest with a bell flaw, not a modified identity.
	var seed_value=0
	while true:
		game.start_game(seed_value)
		if game.current().white_eyes:break
		seed_value+=1
	receive()
	game.open_overlay("bell")
	game.activate_inspection()
	await snap("28_bell_before_reaction")
	game._process(float(game.current().bell_onset)+.1)
	assert(game.bell_reaction_visible())
	await snap("29_bell_during_reaction")
	game.close_overlay()
	game.open_overlay("bell")
	assert(not game.bell_reaction_visible())
	await snap("30_bell_review_only")
	game.close_overlay()
	await snap("31_observation_record")
	print("PASS: five collected chapters, final story resolution, new desk layout and delayed bell/review screenshots from generated seed ",seed_value,".")
	game.queue_free()
	await process_frame
	quit()
