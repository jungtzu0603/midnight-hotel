extends SceneTree
const C=preload("res://scripts/cases.gd")
const S=preload("res://scripts/story.gd")
const P=preload("res://scripts/progression.gd")
var game
func _init():call_deferred("run")
func click(pos: Vector2):
	var motion=InputEventMouseMotion.new()
	motion.position=pos
	motion.global_position=pos
	root.push_input(motion,true)
	Input.flush_buffered_events()
	var press=InputEventMouseButton.new()
	press.position=pos
	press.global_position=pos
	press.button_index=MOUSE_BUTTON_LEFT
	press.pressed=true
	root.push_input(press,true)
	Input.flush_buffered_events()
	await process_frame
	var release=press.duplicate()
	release.pressed=false
	root.push_input(release,true)
	Input.flush_buffered_events()
	await process_frame
func run():
	game=load("res://game/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.qa=true
	game.muted=true
	game.rain.stop()
	var seed_value=0
	while true:
		var guests=C.generate(P.seed_for(seed_value,1),5,.25)
		S.decorate(guests,1,P.seed_for(seed_value,1))
		if guests[0].has("story_id"):break
		seed_value+=1
	game.start_game(seed_value)
	game.advance_world(5)
	await process_frame
	await click(game.skip_button.get_global_rect().get_center())
	assert(game.phase=="active")
	game.player=Vector2(640,310)
	game.interact()
	await process_frame
	await click(game.hotspots().chat.get_center())
	assert(game.overlay=="chat")
	await click(Vector2(500,505))
	assert(game.journal.size()==1 and game.conversations[-1].text==game.current().opening_followup)
	await click(Vector2(990,665))
	assert(game.overlay=="")
	await click(Vector2(1120,678))
	assert(game.overlay=="journal")
	await click(Vector2(990,665))
	assert(game.overlay=="" and game.journal.size()==1)
	await click(game.hotspots().decision.get_center())
	assert(game.overlay=="decision")
	print("PASS: actual viewport clicks skip opener, open fixed chat button, collect story via followup button, open/close journal, then open decision without losing progress.")
	game.queue_free()
	await process_frame
	quit()
