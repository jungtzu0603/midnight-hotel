extends SceneTree
var game
func _init():call_deferred("run")
func run():
	game=load("res://game/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.muted=true
	game.rain.stop()
	assert(not FileAccess.file_exists("res://tests/test_revision.gd"))
	assert(not FileAccess.file_exists("res://server/server.py"))
	game.start_game(42)
	for n in range(5):
		for i in range(game.guests.size()):
			step()
			game.player=Vector2(640,310)
			game.interact()
			game.open_overlay("shadow")
			game.activate_inspection()
			game.close_overlay()
			var g=game.current()
			if g.has("story_id"):game.ask("307 的信是什麼？")
			game.selected_reason="" if g.human else g.flaws[0]
			game.decide(g.human)
			step()
		game.advance_world(20)
		if n<4:
			game.open_shop()
			for item in game.offers.duplicate(true):
				if game.purchase_block(item)=="":game.buy_upgrade(item.id)
			game.next_night()
	if game.phase!="ending" or game.all_records().size()!=26 or game.purchases.is_empty() or game.journal.size()!=5:
		push_error("Packaged campaign failed")
		quit(1)
		return
	print("PASS: delivered PCK loads JSON/assets, runs all five nights and 26 guests, executes inspections, buys upgrades, collects five story chapters, reaches final ending; test/server files excluded from PCK.")
	game.queue_free()
	await process_frame
	quit()

func step():
	if game.phase=="arrival":
		game.advance_world(5)
		game.finish_opening()
	else:game.advance_world(4)
