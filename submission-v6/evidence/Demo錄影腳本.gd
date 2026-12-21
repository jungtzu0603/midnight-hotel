extends SceneTree
var game
var caption: Label
var badge: Label
var cover: ColorRect
var cover_text: Label
var cursor: Polygon2D
var frame=0
var cues: Array=[]
const FPS=30
const OUT="/Users/nono/Documents/Codex/2026-11-30/113029415-ai-2d-ai-ai-ai/outputs/v6_交件資料/"
func _init():call_deferred("run")
func tick(seconds: float):
	for i in range(int(round(seconds*FPS))):
		game._process(1.0/FPS)
		frame+=1
		await process_frame
func cap(title: String, body: String):
	badge.text=title+"    ｜    v6 實機畫面 · 離線模式 · 自動操作展示"
	caption.text=body
	cues.append({"frame":frame,"title":title,"text":body})
	print("DEMO ",frame/30.0," ",title," / ",body)
func click(pos: Vector2):
	cursor.visible=true
	cursor.position=pos
	await tick(.25)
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
	await tick(.1)
	var release=press.duplicate()
	release.pressed=false
	root.push_input(release,true)
	Input.flush_buffered_events()
	await tick(.3)
	cursor.visible=false
func key_e():
	var e=InputEventKey.new()
	e.keycode=KEY_E
	e.physical_keycode=KEY_E
	e.pressed=true
	root.push_input(e,true)
	Input.flush_buffered_events()
	await tick(.1)
	e=e.duplicate()
	e.pressed=false
	root.push_input(e,true)
	Input.flush_buffered_events()
func close():
	await click(Vector2(990,665))
func desk():
	game.player=Vector2(640,310)
	await key_e()
	assert(game.view=="desk")
func receive_fast():
	if game.phase=="arrival":game.advance_world(5)
	game.finish_opening()
func judge_fast(reverse=false):
	receive_fast()
	if game.current().has("story_id"):
		game.ask("你剛才說的話是什麼意思？")
	game.selected_reason="mirror" if reverse or game.current().human else game.current().flaws[0]
	game.decide(not game.current().human if reverse else game.current().human)
	game.advance_world(4)
func finish_fast(reverse=false):
	while game.index<game.guests.size():judge_fast(reverse)
	game.advance_world(20)
func card(title: String, body: String):
	cover.visible=true
	cover_text.text=title+"\n\n"+body
	await tick(2)
func reveal():cover.visible=false
func save_data(name_value: String):
	var f=FileAccess.open(OUT+name_value,FileAccess.WRITE)
	f.store_string(JSON.stringify(game.export_data(),"  "))
	f.close()
func run():
	root.content_scale_size=Vector2i(1280,920)
	root.size=Vector2i(1280,920)
	game=load("res://game/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.qa=true
	game.live=false
	var layer=CanvasLayer.new()
	layer.layer=100
	root.add_child(layer)
	var band=ColorRect.new()
	band.position=Vector2(0,800)
	band.size=Vector2(1280,120)
	band.color=Color("0a1118")
	band.mouse_filter=Control.MOUSE_FILTER_IGNORE
	layer.add_child(band)
	badge=game.text(band,"",Vector2(32,12),1216,16,Color("cbb789"))
	caption=game.text(band,"",Vector2(32,43),1216,25,Color("f1f0e7"))
	cover=ColorRect.new()
	cover.size=Vector2(1280,800)
	cover.color=Color("101a21")
	cover.mouse_filter=Control.MOUSE_FILTER_IGNORE
	cover.visible=false
	layer.add_child(cover)
	cover_text=game.text(cover,"",Vector2(100,260),1080,32)
	cursor=Polygon2D.new()
	cursor.polygon=PackedVector2Array([Vector2(0,0),Vector2(0,27),Vector2(7,20),Vector2(13,32),Vector2(19,29),Vector2(13,18),Vector2(24,18)])
	cursor.color=Color("ffe7a1")
	cursor.visible=false
	layer.add_child(cursor)
	cap("01 作品與玩法","五個夜晚，三條固定守則。透過交談與檢查，決定誰能入住。")
	await tick(5)
	game.start_game(42)
	cap("種子 42 · 第一晚","客人逐一進門，各有開場白、外觀與道具。語氣只能當弱線索。")
	await tick(5.5)
	await click(Vector2(1150,66))
	await desk()
	cap("靠近櫃檯後按 E","固定五個操作入口，右側保留觀察結果；上方持續顯示能量。")
	await tick(4)
	await click(Vector2(155,590))
	await click(Vector2(500,505))
	cap("02 故事與對話","追問信封的來歷，收集第一段故事。此處使用離線預設回答。")
	assert(game.journal.size()==1)
	await tick(8)
	await close()
	await click(Vector2(1120,678))
	cap("307 號房的未寄出信件","每晚一段故事，追問才收進手札；故事內容不會改變客人的真假。")
	await tick(6)
	await close()
	await click(Vector2(400,590))
	await tick(1)
	await click(Vector2(340,598))
	cap("03 三項檢查 · 鏡子","執行檢查才扣 1 點能量。這位客人的倒影正常。")
	await tick(4)
	await close()
	await click(Vector2(640,590))
	await click(Vector2(340,598))
	cap("檢查燈","開燈後觀察影子。疲倦、緊張和抱怨，都不是拒絕依據。")
	await tick(4)
	await close()
	await click(Vector2(880,590))
	await click(Vector2(340,598))
	cap("櫃檯鈴","持續觀察六秒。稍後會另外展示偽人的延遲白眼反應。")
	await tick(6)
	await close()
	await click(Vector2(1120,590))
	cap("04 入住判斷","這位客人三項檢查正常，允許入住；每次送出都要再次確認。")
	await tick(2)
	await click(Vector2(410,575))
	await tick(2)
	await click(Vector2(410,585))
	await tick(7.5)
	game.finish_opening()
	await desk()
	await click(Vector2(640,590))
	await click(Vector2(340,598))
	cap("找到一項確定破綻","第二位客人燈下沒有影子。拒絕時必須選擇相符的理由。")
	assert("shadow" in game.current().flaws)
	await tick(4)
	await close()
	await click(Vector2(1120,590))
	await click(Vector2(850,250))
	await click(Vector2(850,575))
	await tick(3)
	await click(Vector2(410,585))
	await tick(4)
	await card("天亮與升級","省略後續接待時間\n剩餘客人由測試腳本完成判斷，並非手動通關示範。")
	finish_fast()
	reveal()
	cap("05 天亮結算","值班中不公布答案與金幣；到天亮才回顧判斷、收入與安全值。")
	await tick(6)
	await click(Vector2(200,710))
	assert(game.phase=="shop")
	cap("升級商店","每次隨機出現三項商品，最多買兩次。金幣與升級會跨晚保留。")
	await tick(4)
	for i in range(game.offers.size()):
		if game.purchase_block(game.offers[i])=="":
			await click(Vector2(240+385*i,510))
			break
	assert(game.purchases.size()==1)
	await tick(3)
	await click(Vector2(220,710))
	cap("第二晚 · 停電夜","每晚事件改變條件；能量重新計算，分數與安全值也會重置。")
	await tick(5)
	save_data("Demo_種子42前兩晚.json")
	await card("插曲示例","另開種子 7 的情境\n插曲只增加氣氛，不能代替三條固定守則。")
	game.start_game(7)
	receive_fast()
	reveal()
	await desk()
	cap("06 插曲仍可操作","接待時發生插曲，仍能開啟工具。詭異現象不等於確定證據。")
	await tick(.5)
	await click(Vector2(400,590))
	await click(Vector2(340,598))
	await tick(4)
	await card("延遲鈴聲示例","另開種子 4 的情境\n此客人的鈴聲反應會在倒數中途才出現。")
	game.start_game(4)
	receive_fast()
	await desk()
	game.open_overlay("bell")
	reveal()
	cap("07 留意雙眼變化","先按鈴，再等反應。靜音鈴升級可將觀察窗口從六秒延長至十秒。")
	await click(Vector2(340,598))
	await tick(5.8)
	await close()
	await click(Vector2(880,590))
	cap("免費回看不重播答案","回看只記錄是否實際看到白眼，不再次顯示異常，也不扣能量。")
	await tick(4)
	await card("決定留下的後果","另開種子 5 的測試情境\n第一晚刻意誤放偽人並誤拒人類，以展示隔晚後果。")
	game.start_game(5)
	finish_fast(true)
	game.open_shop()
	game.next_night()
	reveal()
	cap("08 隔晚大廳痕跡","誤放後，下一晚留下環境痕跡，最多三處；痕跡不改變檢查答案。")
	assert(not game.traces.is_empty())
	await tick(5)
	while not game.current().returning:
		judge_fast()
	game.advance_world(5)
	cap("曾被拒絕的人類再次敲門","回頭客仍是人類。這次正確接待，天亮會另外列出 5 金幣賠罪酬勞。")
	await tick(3)
	game.finish_opening()
	await desk()
	await click(Vector2(155,590))
	await tick(3)
	await close()
	await card("隔晚結算","省略剩餘接待，由測試腳本完成判斷\n回頭客的獎勵與一般收入分開記錄。")
	finish_fast()
	reveal()
	cap("後果可以回顧","結算列出誤判原因與賠罪酬勞；先前犯過的錯不會因此從整局紀錄消失。")
	await tick(6)
	save_data("Demo_種子5後果.json")
	await card("五晚總結與故事收尾","種子 42 · 自動測試情境\n腳本完成 26 位客人與五章收集，展示最終畫面，非玩家實測。")
	game.start_game(42)
	for n in range(1,6):
		finish_fast()
		if n<5:
			game.open_shop()
			game.next_night()
	assert(game.journal.size()==5 and game.nights.size()==5)
	reveal()
	cap("09 五晚總結","第五晚直接結算。結局依整局判斷，另列各晚收入、痕跡與回頭客。")
	await tick(7)
	await click(Vector2(1090,710))
	cap("讀完這封信","手札串起阿岑離開旅館的原因；少收集片段時，故事會保留空白。")
	await tick(7)
	await close()
	await click(Vector2(520,710))
	cap("10 匯出紀錄","可匯出種子、客人、對話、筆記、能量、購買與故事紀錄，方便重現。")
	await tick(4)
	save_data("Demo_種子42完整測試.json")
	await card("展示完成","Godot 2D 像素遊戲 · 程式繪圖 · JSON 資料驅動\n\n本片為實機自動操作，對話採離線模式。\n真實 AI 模型、其他裝置與玩家體驗仍待驗證。")
	cap("驗證範圍","已完成程式與介面測試；「更有趣」是設計目標，尚未經真人玩家驗證。")
	await tick(6)
	var f=FileAccess.open(OUT+"Demo_時間軸.json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"fps":FPS,"frames":frame,"seconds":float(frame)/FPS,"cues":cues},"  "))
	f.close()
	print("DEMO_COMPLETE ",frame," frames")
	quit()
