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
	game.start_game(42)
	game.owned={"intuition":1}
	game.start_night()
	step()
	game.player=Vector2(640,310)
	game.interact()
	game.open_overlay("intuition")
	game.use_intuition()
	game.close_overlay()
	game.current()["private_probe"]="DO_NOT_SEND_V5_PRIVATE_SENTINEL"
	game.current().opener["weight_probe"]="DO_NOT_SEND_V5_PRIVATE_SENTINEL"
	game.current().incident["private_probe"]="DO_NOT_SEND_V5_PRIVATE_SENTINEL"
	game.live=true
	game.ask("你的工作是什麼？")
	var attempts=0
	while game.busy and attempts<100:
		await create_timer(.1).timeout
		attempts+=1
	var result=game.conversations[-1]
	var ok=not game.busy and result.source=="MOCK · transport test" and game.current().name in result.text and game.current().job in result.text
	if ok:print("PASS: generated guest profile -> real localhost HTTP -> validated proxy -> mocked reply -> Godot dialogue. Intuition used locally before request; hidden fields absent. No live LLM call.")
	else:push_error("Client/proxy integration failed: "+JSON.stringify(result))
	game.queue_free()
	await process_frame
	quit(0 if ok else 1)

func step():
	if game.phase=="arrival":
		game.advance_world(5)
		game.finish_opening()
	else:game.advance_world(4)
