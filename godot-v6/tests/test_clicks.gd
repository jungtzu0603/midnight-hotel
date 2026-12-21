extends SceneTree
const C=preload("res://scripts/cases.gd")
const P=preload("res://scripts/progression.gd")
var game
var failures: Array=[]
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
	game.muted=true
	game.rain.stop()
	var seed_value=0
	while true:
		var guest=C.generate(P.seed_for(seed_value,1),5,.25)[0]
		if not guest.incident.is_empty() and guest.incident.trigger=="desk":break
		seed_value+=1
	game.start_game(seed_value)
	game.advance_world(5)
	await process_frame
	if game.phase!="opening" or not game.story_panel.visible or not game.story_label.text.contains(game.current().opening):failures.append("opening visible")
	await click(game.skip_button.get_global_rect().get_center())
	if game.phase!="active":failures.append("real opening skip click")
	game.player=Vector2(640,310)
	game.interact()
	if game.incident_remaining<=0 or game.incident_log.size()!=1:failures.append("desk incident triggered")
	await process_frame
	for target in ["mirror","shadow","bell","chat","decision"]:
		await click(game.hotspots()[target].get_center())
		if game.incident_remaining<=0:failures.append("incident must remain visible during mouse test")
		if game.overlay!=target:failures.append("mouse hotspot "+target+" opened "+game.overlay)
		if target in ["mirror","shadow","bell"]:
			if game.inspection_active:failures.append("premature result")
			await click(Vector2(340,598))
			if not game.inspection_active:failures.append("tool button "+target)
		# Click the actual GUI close button; the same click must not fall through.
		await click(Vector2(990,665))
		if game.overlay!="":failures.append("close button / fall-through "+target)
	await click(game.hotspots()["decision"].get_center())
	await click(Vector2(400,250))
	if game.selected_reason!="mirror":failures.append("reason selection click")
	await click(Vector2(850,570))
	if game.overlay!="confirm":failures.append("reject opens confirmation")
	await click(Vector2(400,585))
	if game.phase!="departure" or game.records.size()!=1:failures.append("confirm click dispatch")
	# Earn money through a complete night, then purchase using viewport events.
	game.start_game(42)
	for i in range(game.guests.size()):
		step()
		var g=game.current()
		game.selected_reason="" if g.human else g.flaws[0]
		game.decide(g.human)
		step()
	game.advance_world(20)
	await process_frame
	await click(Vector2(210,705))
	if game.phase!="shop":failures.append("actual enter shop click")
	var original=game.offers.duplicate(true)
	var purchased=0
	for i in range(game.offers.size()):
		var item=game.offers[i]
		if game.coins<int(item.price) or purchased>=2:continue
		var before=game.coins
		await click(Vector2(240+i*385,510))
		if game.coins!=before-int(item.price) or not game.owned.has(item.id):failures.append("purchase card mouse dispatch "+item.id)
		purchased+=1
	if purchased==0:failures.append("no purchase exercised")
	if game.offers!=original:failures.append("purchase rerolled cards")
	var coins_before=game.coins
	# Disabled/unaffordable buttons must not spend money.
	for i in range(game.offers.size()):
		if game.purchase_block(game.offers[i])!="":await click(Vector2(240+i*385,510))
	if game.coins!=coins_before:failures.append("disabled shop button spent money")
	await click(Vector2(220,708))
	if game.night_number!=2 or game.phase!="arrival":failures.append("next-night mouse click")
	if failures.is_empty():print("PASS: opening visible/skip via actual click; active incident permits tools and confirmation; viewport mouse events reach all five desk hotspots, GUI close buttons do not fall through, evidence/confirmation work, real shop purchases and disabled buttons, next night.")
	else:
		for fail in failures:push_error(fail)
	game.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)

func step():
	if game.phase=="arrival":
		game.advance_world(5)
		game.finish_opening()
	else:game.advance_world(4)
