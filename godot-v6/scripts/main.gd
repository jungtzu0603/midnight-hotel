extends Control

const Cases = preload("res://scripts/cases.gd")
const Story=preload("res://scripts/story.gd")
const Narrative=preload("res://scripts/narrative.gd")
const Progression = preload("res://scripts/progression.gd")
const Art = preload("res://scripts/art.gd")
const INK = Color("e3e4d9")
const MUTED = Color("9daaa8")
const GOLD = Color("d1b67d")
const RULE_NAMES = {"mirror":"倒影缺失或不一致","shadow":"燈下沒有影子","bell":"鈴響後雙眼全白"}
var journal: Array=[]
var observation_label: Label
var story_progress_label: Label
var traces: Array=[]
var returnee: Dictionary={}
var incident_log: Array=[]
var incident_seen: Array=[]
var incident_remaining=0.0
var incident_effect=""
var incident_text=""
var story_panel: Panel
var story_label: Label
var skip_button: Button
var low_safety_penalty=0
var run_seed = 0
var night_number = 1
var nights: Array = []
var event: Dictionary = {}
var owned: Dictionary = {}
var effects: Dictionary = {}
var coins = 0
var night_start_coins = 0
var income = 0
var coin_gains = 0
var coin_losses = 0
var purchases: Array = []
var energy = 5
var energy_capacity = 5
var energy_log: Array = []
var intuition_remaining = 0
var intuition_results: Dictionary = {}
var cached_results: Dictionary = {}
var review_mode = false
var offers: Array = []
var shop_initialized = false
var shop_buys = 0
var status_bar: Label
var event_bar: Label
var upgrade_bar: Label
var inspect_button: Button
var font: Font
var ui: Control
var modal: Control
var phase = "title"
var view = "lobby"
var overlay = ""
var guests: Array = []
var index = 0
var night_seed = 0
var records: Array = []
var notes: Dictionary = {}
var player = Vector2(640,280)
var guest_position = Vector2(640,725)
var elapsed = 0.0
var phase_time = 0.0
var pending_anomalies: Array = []
var anomaly_level = 0
var darkness = 0.0
var clock_minutes = 0
var pulse = 0.0
var next_ambient = 24.0
var environment_rng = RandomNumberGenerator.new()
var score = 0
var safety = 100
var hud: Label
var hint: Label
var hover_target = ""
var conversations: Array = []
var questions = 0
var busy = false
var live = false
var muted = false
var inspected: Array = []
var inspection_active = false
var bell_remaining = 0.0
var bell_status: Label
var inspection_canvas: Control
var selected_reason = ""
var question_box: LineEdit
var note_box: TextEdit
var chat: RichTextLabel
var request: HTTPRequest
var pending_question = ""
var audio: AudioStreamPlayer
var rain: AudioStreamPlayer
var ambience: AudioStreamPlayer
var qa = false
var bell_sound = preload("res://assets/bell.wav")
var stamp_sound = preload("res://assets/stamp.wav")
var steps_sound = preload("res://assets/footsteps.wav")
var creak_sound = preload("res://assets/creak.wav")

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	font = FontVariation.new()
	font.base_font = load("res://assets/NotoSansTC.ttf")
	font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"):450.0}
	environment_rng.randomize()
	ui=Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(ui)
	request=HTTPRequest.new()
	request.timeout=25
	request.request_completed.connect(_reply)
	add_child(request)
	audio=AudioStreamPlayer.new()
	add_child(audio)
	ambience=AudioStreamPlayer.new()
	add_child(ambience)
	rain=AudioStreamPlayer.new()
	var rain_stream: AudioStreamWAV=load("res://assets/rain.wav").duplicate()
	rain_stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
	rain_stream.loop_end=rain_stream.data.size()/2
	rain.stream=rain_stream
	rain.volume_db=-11
	add_child(rain)
	if DisplayServer.get_name()!="headless":rain.play()
	show_title()

func current() -> Dictionary:
	return guests[index] if index<guests.size() else {}

func panel(parent: Node, rect: Rect2, color: Color = Color("15242c"), border: Color = Color("4d554e")) -> Panel:
	var p=Panel.new()
	p.position=rect.position
	p.size=rect.size
	var s=StyleBoxFlat.new()
	s.bg_color=color
	s.border_color=border
	s.set_border_width_all(1)
	p.add_theme_stylebox_override("panel",s)
	parent.add_child(p)
	return p

func text(parent: Node, value: String, pos: Vector2, width: float, fs: int = 18, color: Color = INK) -> Label:
	var l=Label.new()
	l.text=value
	l.position=pos
	l.size.x=width
	l.add_theme_font_override("font",font)
	l.add_theme_font_size_override("font_size",fs)
	l.add_theme_color_override("font_color",color)
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func button(parent: Node, value: String, rect: Rect2, action: Callable, accent: Color = GOLD) -> Button:
	var b=Button.new()
	b.text=value
	b.position=rect.position
	b.size=rect.size
	b.add_theme_font_override("font",font)
	b.add_theme_font_size_override("font_size",17)
	b.add_theme_color_override("font_color",accent)
	for state in ["normal","hover","pressed","focus","disabled"]:
		var s=StyleBoxFlat.new()
		s.bg_color=Color("243630") if state=="hover" else Color("1b2a2c")
		s.border_color=accent.darkened(.55) if state in ["normal","disabled"] else accent
		s.set_border_width_all(1)
		b.add_theme_stylebox_override(state,s)
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func clear_ui() -> void:
	for child in ui.get_children():
		ui.remove_child(child)
		child.queue_free()
	modal=null
	observation_label=null
	story_progress_label=null
	story_panel=null
	story_label=null
	skip_button=null
	status_bar=null
	event_bar=null
	upgrade_bar=null
	hud=null
	hint=null
	question_box=null
	chat=null
	note_box=null

func show_title() -> void:
	request.cancel_request()
	busy=false
	phase="title"
	traces=[]
	incident_remaining=0
	view="lobby"
	overlay=""
	anomaly_level=0
	darkness=0
	clock_minutes=0
	clear_ui()
	var shade=ColorRect.new()
	shade.color=Color(.025,.04,.06,.7)
	shade.size=Vector2(1280,800)
	shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(shade)
	text(ui,"MIDNIGHT HOTEL",Vector2(106,153),800,18,GOLD)
	text(ui,"午夜旅館",Vector2(100,195),800,62)
	text(ui,"偽人入住審查",Vector2(106,288),800,25,MUTED)
	text(ui,"五個夜晚。三條守則。\n你要替誰，留一盞燈？",Vector2(108,374),800,27)
	button(ui,"開始值班",Rect2(108,514,300,58),func(): start_game())
	button(ui,"設定",Rect2(425,514,130,58),show_settings)
	text(ui,"WASD／方向鍵移動　靠近物件後按 E　Esc 返回",Vector2(108,616),900,17,MUTED)
	text(ui,"分配能量、觀察破綻，在天亮後升級你的工具。",Vector2(108,650),900,16,MUTED)
	text(ui,credits_text(),Vector2(108,729),1080,14,MUTED)
	queue_redraw()

func start_game(forced_seed: int = -1) -> void:
	request.cancel_request()
	busy=false
	run_seed=forced_seed if forced_seed>=0 else int(Time.get_unix_time_from_system()*1000) ^ int(Time.get_ticks_usec())
	night_number=1
	nights=[]
	journal=[]
	owned={}
	coins=0
	purchases=[]
	start_night()

func start_night() -> void:
	request.cancel_request()
	busy=false
	event=Progression.events()[night_number-1].duplicate(true)
	night_seed=Progression.seed_for(run_seed,night_number)
	environment_rng.seed=Progression.seed_for(run_seed,night_number,2)
	effects=Progression.apply_upgrade_effects(owned)
	low_safety_penalty=Progression.energy_penalty(nights,Narrative.read("consequences"))
	energy_capacity=maxi(0,Progression.base_energy(int(event.guest_count))+int(event.energy_modifier)+int(effects.energy_bonus)-low_safety_penalty)
	energy=energy_capacity
	energy_log=[]
	intuition_remaining=int(effects.intuition_uses)
	intuition_results={}
	traces=Narrative.traces_for(run_seed,nights)
	returnee=Narrative.return_candidate(night_seed,nights)
	guests=Cases.generate(night_seed,int(event.guest_count),float(event.mimic_probability),returnee)
	Story.decorate(guests,night_number,night_seed)
	incident_log=[]
	incident_seen=[]
	incident_remaining=0
	incident_effect=""
	incident_text=""
	index=0
	records=[]
	notes={}
	score=0
	safety=100
	night_start_coins=coins
	income=0
	coin_gains=0
	coin_losses=0
	elapsed=0
	anomaly_level=0
	darkness=0
	clock_minutes=0
	pending_anomalies=[]
	pulse=0
	next_ambient=environment_rng.randf_range(19,30)
	player=Vector2(640,280)
	view="lobby"
	offers=[]
	shop_initialized=false
	shop_buys=0
	begin_arrival()

func begin_arrival() -> void:
	phase="arrival"
	phase_time=0
	guest_position=Vector2(640,725)
	questions=0
	conversations=[{"role":"assistant","text":current().opening,"source":"客人開場白"}]
	incident_remaining=0
	incident_effect=""
	incident_text=""
	inspected=[]
	cached_results={}
	inspection_active=false
	review_mode=false
	bell_remaining=0
	selected_reason=""
	overlay=""
	render_base()
	play_sound(bell_sound)

func render_base() -> void:
	clear_ui()
	hover_target=""
	if phase=="ending":
		build_ending()
		return
	if phase=="night_summary":
		build_night_summary()
		return
	if phase=="shop":
		build_shop()
		return
	hud=text(ui,"",Vector2(48,16),710,17,MUTED)
	status_bar=text(ui,"",Vector2(825,16),410,18,GOLD)
	event_bar=text(ui,"",Vector2(48,43),1185,15,MUTED)
	upgrade_bar=text(ui,"",Vector2(48,67),1185,14,GOLD)
	for bar in [hud,status_bar,event_bar,upgrade_bar]:bar.z_index=20
	hint=text(ui,"",Vector2(285,753),620,18,GOLD)
	if view=="desk":
		build_desk_controls()
		button(ui,"離開櫃檯  Esc",Rect2(43,743,213,40),leave_desk, MUTED)
		if int(effects.intuition_uses)>0:
			button(ui,"直覺／紀錄",Rect2(920,743,240,40),func():open_overlay("intuition"))
	if view=="lobby":button(ui,"故事手札 · 第 %d 章" % night_number,Rect2(920,743,316,40),show_journal)
	story_panel=panel(ui,Rect2(42,43,1196,48),Color("1f2c31"),GOLD)
	story_panel.z_index=30
	story_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	story_label=text(story_panel,"",Vector2(12,9),1168,17)
	skip_button=button(story_panel,"開始接待 ›",Rect2(1036,7,148,34),finish_opening)
	skip_button.name="skip_opening"
	update_status()
	update_story_banner()
	queue_redraw()

func update_status() -> void:
	if is_instance_valid(status_bar):status_bar.text="第 %d / %d 晚　能量 %d / %d" % [night_number,Progression.events().size(),energy,energy_capacity]
	if is_instance_valid(event_bar):event_bar.text="今晚事件｜%s：%s" % [event.name,event.description]+("　前晚安全不足：能量 −%d" % low_safety_penalty if low_safety_penalty>0 else "")
	if is_instance_valid(upgrade_bar):upgrade_bar.text="升級｜"+Progression.owned_text(owned)
	if is_instance_valid(observation_label):observation_label.text=observations_text()
	if is_instance_valid(story_progress_label):
		var id_value=current().get("story_id","")
		var collected=journal.any(func(entry):return entry.id==id_value)
		story_progress_label.text=("這段話已收錄手札 · 已找到 %d / 5 段" % journal.size()) if collected else ("這位客人提到了信件，可以在交談中追問。" if id_value!="" else "留意提到信件的客人；故事說法不代表身分。")

func update_story_banner() -> void:
	if not is_instance_valid(story_panel):return
	var opening=phase=="opening"
	var showing=opening or incident_remaining>0
	story_panel.visible=showing
	if is_instance_valid(event_bar):event_bar.visible=not showing
	if is_instance_valid(upgrade_bar):upgrade_bar.visible=not showing
	if not showing:return
	skip_button.visible=opening
	story_label.size.x=1015 if opening else 1168
	story_label.text=(current().name+"｜「"+current().opening+"」") if opening else "插曲｜"+incident_text+"（不是判斷依據）"

func finish_opening() -> void:
	if phase!="opening":return
	phase="active"
	phase_time=0
	update_story_banner()

func trigger_incident(moment: String) -> void:
	var g=current()
	if g.is_empty() or g.incident.is_empty() or g.incident.trigger!=moment or g.id in incident_seen:return
	incident_seen.append(g.id)
	incident_remaining=float(g.incident.duration)
	incident_effect=g.incident.cue
	incident_text=g.incident.description
	incident_log.append({"guest_id":g.id,"id":g.incident.id,"description":incident_text,"trigger":moment,"cue":incident_effect,"elapsed":elapsed})
	if incident_effect=="steps":ambient(steps_sound)
	elif incident_effect in ["tap","creak","rain"]:ambient(creak_sound)
	update_story_banner()

func near_target() -> String:
	if player.distance_to(Vector2(215,355))<77:return "rules"
	if player.distance_to(Vector2(640,310))<58 and phase=="active":return "desk"
	return ""

func interact() -> void:
	if view!="lobby" or overlay!="" or phase not in ["arrival","opening","active","departure","closing"]:return
	match near_target():
		"rules": open_overlay("rules")
		"desk":
			view="desk"
			render_base()
			trigger_incident("desk")

func leave_desk() -> void:
	if overlay!="":close_overlay();return
	view="lobby"
	render_base()

func hotspots() -> Dictionary:
	return {"chat":Rect2(42,560,232,58),"mirror":Rect2(283,560,232,58),
		"shadow":Rect2(524,560,232,58),"bell":Rect2(765,560,232,58),"decision":Rect2(1006,560,232,58)}

func can_move() -> bool:
	var focus=get_viewport().gui_get_focus_owner()
	return view=="lobby" and overlay=="" and phase in ["arrival","opening","active","departure","closing"] and not (focus is LineEdit or focus is TextEdit)

func blocked(pos: Vector2) -> bool:
	return Rect2(433,328,414,137).has_point(pos) or Rect2(139,447,202,112).has_point(pos)

func move_player(direction: Vector2, delta: float) -> void:
	var change=direction.normalized()*180*delta
	var steps=maxi(1,int(ceil(change.length()/6)))
	for i in range(steps):
		var next=player+Vector2(change.x/steps,0)
		next.x=clampf(next.x,114,1160)
		if not blocked(next):player.x=next.x
		next=player+Vector2(0,change.y/steps)
		next.y=clampf(next.y,285,706)
		if not blocked(next):player.y=next.y

func advance_world(delta: float) -> void:
	if phase not in ["arrival","opening","active","departure","closing"]:return
	elapsed+=delta
	phase_time+=delta
	incident_remaining=maxf(0,incident_remaining-delta)
	pulse=maxf(0,pulse-delta*.7)
	for due in pending_anomalies.duplicate():
		if elapsed>=due:
			pending_anomalies.erase(due)
			anomaly_level+=1
			pulse=.8
			ambient(steps_sound)
	darkness=move_toward(darkness,minf(.10*anomaly_level,.34),delta*.025)
	if elapsed>=next_ambient:
		ambient(creak_sound if anomaly_level==0 else steps_sound)
		next_ambient=elapsed+environment_rng.randf_range(24,42)
	if phase=="arrival":
		if phase_time>=1.0:trigger_incident("enter")
		var travel=phase_time
		if not current().incident.is_empty() and current().incident.trigger=="enter" and current().incident.cue=="pause":
			travel-=clampf(phase_time-1.0,0,.8)
		guest_position=Vector2(640,lerpf(725,526,clampf(travel/3.5,0,1)))
		if travel>=3.5:
			phase="opening"
			phase_time=0
			update_story_banner()
	elif phase=="opening" and phase_time>=4:
		finish_opening()
	elif phase=="departure":
		# All guests use the same visible exit path; outcome is not revealed here.
		guest_position=Vector2(640,lerpf(526,735,clampf(phase_time/3.2,0,1)))
		if phase_time>=3.5:
			index+=1
			if index>=guests.size():
				phase="closing"
				phase_time=0
				render_base()
			else:begin_arrival()
	elif phase=="closing" and phase_time>=19:
		finish_night()

func _process(delta: float) -> void:
	if overlay=="bell" and not review_mode and bell_remaining>0:
		bell_remaining=maxf(0,bell_remaining-delta)
		if bell_reaction_visible():cached_results["bell"]["observed_white"]=true
		if is_instance_valid(bell_status):bell_status.text="剩餘 %.1f 秒 · 請持續觀察雙眼" % bell_remaining
		if is_instance_valid(inspection_canvas):inspection_canvas.queue_redraw()
		if bell_remaining==0:
			cached_results["bell"]["complete"]=true
			inspection_active=false
			build_inspection()
	advance_world(delta)
	if not qa and can_move():
		var direction=Vector2(float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))-float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
		move_player(direction,delta)
	if is_instance_valid(hud) and phase!="ending":
		var minutes=int(records.size()*310.0/guests.size()+minf(phase_time,30))
		if phase=="closing":minutes=345+mini(14,int(phase_time*.75))
		clock_minutes=maxi(clock_minutes,minutes)
		hud.text="%02d:%02d                                      已接待 %d / %d" % [clock_minutes/60,clock_minutes%60,records.size(),guests.size()]
		if phase=="closing":hud.text="05:%02d                         已接待 %d / %d · 等待天亮" % [mini(59,45+int(phase_time*.75)),guests.size(),guests.size()]
	update_status()
	update_story_banner()
	if is_instance_valid(hint):
		if overlay!="":hint.text=""
		elif view=="lobby":
			hint.text={"rules":"[ E ]  閱讀夜班守則","desk":"[ E ]  在櫃檯開始接待","":""}[near_target()]
		else:
			hover_target=""
			for key in hotspots():
				if hotspots()[key].has_point(get_local_mouse_position()):hover_target=key
			hint.text={"mirror":"拉開鏡布檢查","chat":"與客人交談","shadow":"操作檢查燈","bell":"按鈴觀察反應","decision":"記下理由並決定入住","":""}[hover_target]
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_ESCAPE:
			if overlay!="":close_overlay()
			elif view=="desk":leave_desk()
			elif phase!="title":show_settings()
		elif event.physical_keycode==KEY_E or event.keycode==KEY_E:interact()
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and view=="desk" and overlay=="" and phase=="active":
		for key in hotspots():
			if hotspots()[key].has_point(get_global_transform_with_canvas().affine_inverse()*event.position):
				open_overlay(key)
				get_viewport().set_input_as_handled()
				break

func popup(title_value: String) -> Control:
	if is_instance_valid(modal):
		ui.remove_child(modal)
		modal.queue_free()
	modal=Control.new()
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(modal)
	var shade=ColorRect.new()
	shade.color=Color(.025,.035,.05,.88)
	shade.size=Vector2(1280,800)
	modal.add_child(shade)
	panel(modal,Rect2(181,100,918,609))
	text(modal,title_value,Vector2(220,123),785,28,GOLD)
	button(modal,"關閉  Esc",Rect2(930,648,129,39),close_overlay,MUTED)
	question_box=null
	note_box=null
	chat=null
	return modal

func close_overlay() -> void:
	inspection_active=false
	review_mode=false
	bell_remaining=0
	if is_instance_valid(modal):
		ui.remove_child(modal)
		modal.queue_free()
	modal=null
	overlay=""
	question_box=null
	chat=null
	note_box=null

func show_portrait(parent: Node, pos: Vector2, a: Dictionary, scale_value: float, absent: bool = false) -> void:
	var tile=Control.new()
	tile.position=pos
	tile.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(tile)
	tile.draw.connect(func(): Art.portrait(tile,Vector2.ZERO,a,scale_value,absent))

func open_overlay(which: String) -> void:
	if which not in ["rules","settings"] and (phase!="active" or view!="desk"):return
	overlay=which
	review_mode=false
	inspection_active=false
	bell_remaining=0
	match which:
		"rules":build_rules()
		"mirror", "shadow", "bell":
			if which=="mirror" and effects.mirror_auto:
				if not cached_results.has(which):cache_inspection(which)
				inspection_active=true
				review_mode=true
			elif cached_results.has(which):
				inspection_active=true
				review_mode=true
			build_inspection()
		"intuition":build_intuition()
		"chat":build_chat()
		"decision":build_decision()

func build_rules() -> void:
	var p=popup("夜班守則 / 每晚相同")
	var data=Cases.pools()
	for i in range(3):
		text(p,"%02d  %s" % [i+1,data.rules[i].title],Vector2(220,190+i*125),780,23,GOLD)
		text(p,data.rules[i].text,Vector2(254,235+i*125),780,19)
	text(p,"找到一個確定破綻就能拒絕。執行檢查耗能；回看紀錄免費。\n開場白、插曲與直覺是弱線索；故事與道具不證明真假。",Vector2(220,583),810,18,MUTED)

func tool_cost(tool: String) -> int:
	return maxi(0,int(effects.get(tool+"_cost",1)))

func spend_energy(tool: String, cost: int) -> bool:
	if phase!="active" or energy<cost:return false
	var before=energy
	energy-=cost
	energy_log.append({"guest_id":current().id,"action":tool,"cost":cost,"before":before,"after":energy,"elapsed":elapsed})
	update_status()
	return true

func cache_inspection(tool: String) -> void:
	if tool=="bell":
		var previous: Dictionary=cached_results.get(tool,{})
		cached_results[tool]={"appearance":current().appearance.duplicate(true),"observed_white":previous.get("observed_white",false),"complete":previous.get("complete",false),"attempts":int(previous.get("attempts",0))+1}
		if tool not in inspected:inspected.append(tool)
		return
	cached_results[tool]={"appearance":current().appearance.duplicate(true),"reflection":current().reflection.duplicate(true),
		"mirror_missing":current().mirror_missing,"shadow_missing":current().shadow_missing,"white_eyes":current().white_eyes}
	if tool not in inspected:inspected.append(tool)

func activate_inspection() -> void:
	if overlay not in Cases.IDS or phase!="active":return
	if overlay=="mirror" and effects.mirror_auto:return
	if not spend_energy(overlay,tool_cost(overlay)):return
	cache_inspection(overlay)
	inspection_active=true
	review_mode=false
	if overlay=="bell":
		bell_remaining=float(effects.bell_duration)
		play_sound(bell_sound)
	build_inspection()

func review_inspection() -> void:
	if not cached_results.has(overlay):return
	inspection_active=true
	review_mode=true
	bell_remaining=0
	build_inspection()

func build_inspection() -> void:
	var titles={"mirror":"鏡面檢查","shadow":"檢查燈","bell":"鈴聲反應"}
	var p=popup(titles[overlay]+((" / 觀察紀錄" if overlay=="bell" else " / 上次檢查紀錄") if review_mode and not (overlay=="mirror" and effects.mirror_auto) else ""))
	var canvas=Control.new()
	inspection_canvas=canvas
	canvas.mouse_filter=Control.MOUSE_FILTER_IGNORE
	p.add_child(canvas)
	canvas.draw.connect(func(): Art.inspection(canvas,self))
	var automatic=overlay=="mirror" and bool(effects.mirror_auto)
	var cost=tool_cost(overlay)
	var action={"mirror":"拉開鏡布","shadow":"開啟檢查燈","bell":"按下鈴鐺"}[overlay]
	inspect_button=button(p,("廣角鏡已啟用" if automatic else ("再次執行" if cached_results.has(overlay) else action)+" · %d 能量" % cost),Rect2(220,574,265,48),activate_inspection)
	inspect_button.disabled=automatic or energy<cost
	var review_button=button(p,"回看紀錄 · 免費",Rect2(500,574,250,48),review_inspection)
	review_button.disabled=not cached_results.has(overlay) or automatic
	var status="請執行檢查後觀察。"
	if automatic:status="廣角鏡：直接顯示，不耗能量。"
	elif review_mode:status="上次結果的靜態紀錄；再次執行才耗能。"
	elif inspection_active:
		status={"mirror":"比較本人與倒影。","shadow":"觀察身後牆面。","bell":"觀察雙眼 %d 秒。" % int(effects.bell_duration)}[overlay]
	elif cached_results.has(overlay):status="反應結束，可免費回看紀錄。"
	if not automatic and energy<cost:status="能量不足，無法執行。已取得的紀錄仍可免費回看。"
	if overlay=="bell":
		if review_mode or (not inspection_active and cached_results.has("bell")):
			status=bell_observation_text()+"；這是觀察紀錄，不重播反應。"
		elif inspection_active:status="剩餘 %.1f 秒 · 反應可能稍後出現，請持續觀察" % bell_remaining
	bell_status=text(p,status,Vector2(220,634),690,16,MUTED)

func build_intuition() -> void:
	var p=popup("直覺 / 每晚一次")
	var result=str(intuition_results.get(current().id,"尚未使用"))
	text(p,result,Vector2(220,242),810,38,GOLD)
	text(p,"人類約 15% 誤報、偽人約 15% 漏報。兩種提示都不能證明身分。",Vector2(220,341),810,20)
	var b=button(p,"使用直覺 · 1 能量",Rect2(220,460,400,55),use_intuition)
	b.disabled=intuition_remaining<=0 or energy<int(effects.intuition_cost)
	text(p,"本晚剩餘 %d 次。" % intuition_remaining+("能量不足。" if energy<int(effects.intuition_cost) else ""),Vector2(220,542),810,18,MUTED)

func use_intuition() -> void:
	if overlay!="intuition" or intuition_remaining<=0:return
	if not spend_energy("intuition",int(effects.intuition_cost)):return
	intuition_remaining-=1
	intuition_results[current().id]="有異常" if current().intuition_alarm else "無明顯異常"
	build_intuition()

func build_chat() -> void:
	var p=popup(current().name+" / 交談")
	text(p,("AI 模式" if live else "離線預設對話")+"　已詢問 %d / 5" % questions,Vector2(220,183),830,15,GOLD)
	chat=RichTextLabel.new()
	chat.position=Vector2(220,220)
	chat.size=Vector2(840,250)
	chat.add_theme_font_override("normal_font",font)
	chat.add_theme_font_size_override("normal_font_size",20)
	chat.scroll_following=true
	p.add_child(chat)
	for item in conversations:chat.add_text(("你" if item.role=="user" else current().name)+"  ·  "+item.source+"\n"+item.text+"\n\n")
	var purpose_button=button(p,"來訪目的",Rect2(220,486,178,39),func(): ask("你來這裡的目的是什麼？"))
	var mood_button=button(p,"追問剛才的話",Rect2(412,486,178,39),func(): ask("你剛才說的話是什麼意思？"))
	var query=button(p,"說明檢查",Rect2(604,486,178,39),func(): ask("可以配合鏡子、燈光與鈴聲檢查嗎？"))
	for b in [purpose_button,mood_button,query]:b.disabled=busy or questions>=5
	question_box=LineEdit.new()
	question_box.position=Vector2(220,544)
	question_box.size=Vector2(682,47)
	question_box.placeholder_text="想問什麼？（最多 160 字）"
	question_box.max_length=160
	question_box.editable=not busy and questions<5
	question_box.add_theme_font_override("font",font)
	question_box.add_theme_font_size_override("font_size",18)
	question_box.text_submitted.connect(ask)
	p.add_child(question_box)
	var send=button(p,"送出",Rect2(919,544,141,47),func(): ask(question_box.text))
	send.disabled=busy or questions>=5
	text(p,"等待客人回覆中…" if busy else ("已達五問上限，仍可自由查閱物件。" if questions>=5 else "每則回覆皆標示來源。離線模式僅支援預設主題。"),Vector2(220,610),825,15,MUTED)

func ask(value: String) -> void:
	var q=value.strip_edges().left(160)
	if q.is_empty() or busy or questions>=5 or phase!="active":return
	questions+=1
	pending_question=q
	collect_story(q)
	conversations.append({"role":"user","text":q,"source":"玩家提問"})
	if live and not OS.has_feature("web"):
		busy=true
		var history: Array=[]
		for item in conversations.slice(0,-1):history.append({"role":item.role,"content":item.text})
		var body=JSON.stringify({"guest":Cases.public_profile(current()),"question":q,"history":history})
		var error=request.request("http://127.0.0.1:8765/chat",["Content-Type: application/json"],HTTPClient.METHOD_POST,body)
		if error!=OK:add_reply(Cases.offline(current(),q),"離線備援 · 連線失敗")
	else:add_reply(Cases.offline(current(),q),"離線預設")
	if overlay=="chat":build_chat()

func add_reply(value: String, source: String) -> void:
	busy=false
	conversations.append({"role":"assistant","text":value,"source":source})

func _reply(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if not busy:return
	var data=null
	if result==HTTPRequest.RESULT_SUCCESS and code==200:
		var parser=JSON.new()
		if parser.parse(body.get_string_from_utf8())==OK:data=parser.data
	if data is Dictionary and data.get("reply") is String and not data.reply.strip_edges().is_empty():
		add_reply(data.reply.left(600),str(data.get("source","AI")))
	else:add_reply(Cases.offline(current(),pending_question),"離線備援 · API 未就緒或逾時")
	if overlay=="chat" and phase=="active":build_chat()

func build_decision() -> void:
	var p=popup("審查決定 / "+current().name)
	text(p,"若要拒絕，請選擇一條你能證明的破綻。",Vector2(220,183),830,18,MUTED)
	for i in range(3):
		var key=Cases.IDS[i]
		var prefix="●  " if selected_reason==key else "○  "
		button(p,prefix+RULE_NAMES[key],Rect2(220+(i%2)*430,227+(i/2)*58,410,46),func(): selected_reason=key; build_decision(),GOLD if selected_reason==key else MUTED)
	text(p,"你的觀察筆記（選填，最多 300 字）",Vector2(220,356),830,16,MUTED)
	note_box=TextEdit.new()
	note_box.position=Vector2(220,391)
	note_box.size=Vector2(840,120)
	note_box.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
	note_box.add_theme_font_override("font",font)
	note_box.add_theme_font_size_override("font_size",18)
	note_box.text=notes.get(current().id,"")
	p.add_child(note_box)
	note_box.text_changed.connect(save_note)
	var allow=button(p,"允許入住",Rect2(220,548,405,53),func(): confirm_decision(true),Color("91b79d"))
	var deny=button(p,"拒絕入住",Rect2(655,548,405,53),func(): confirm_decision(false),Color("c89b88"))
	allow.disabled=busy
	deny.disabled=busy or selected_reason not in Cases.IDS
	text(p,"等待對話結束後才能審查。" if busy else "送出前還有一次確認。正確答案到天亮才公布。",Vector2(220,620),820,15,MUTED)

func save_note() -> void:
	if not is_instance_valid(note_box):return
	if note_box.text.length()>300:
		note_box.text=note_box.text.left(300)
		note_box.set_caret_line(note_box.get_line_count()-1)
		note_box.set_caret_column(note_box.get_line(note_box.get_line_count()-1).length())
	notes[current().id]=note_box.text

func confirm_decision(allow: bool) -> void:
	if busy or (not allow and selected_reason not in Cases.IDS):return
	overlay="confirm"
	var p=popup("確認"+("允許入住" if allow else "拒絕入住"))
	text(p,current().name,Vector2(220,218),820,34)
	text(p,"你將"+("允許這位客人入住。" if allow else "拒絕這位客人入住。")+"\n送出後無法撤回；下一位客人會接著抵達。",Vector2(220,291),810,23)
	if not allow:text(p,"判斷依據："+RULE_NAMES[selected_reason],Vector2(220,391),810,21,GOLD)
	text(p,str(notes.get(current().id,"尚未填寫筆記。")).left(150),Vector2(220,438),810,18,MUTED)
	button(p,"確認送出",Rect2(220,561,405,55),func(): decide(allow))
	button(p,"返回調查",Rect2(655,561,405,55),func(): close_overlay(),MUTED)

func decide(allow: bool) -> void:
	if phase!="active" or busy or (not allow and selected_reason not in Cases.IDS):return
	var r=Cases.judge(current(),allow,selected_reason)
	r["guest"]=current().duplicate(true)
	r["note"]=notes.get(current().id,"")
	r["conversation"]=conversations.duplicate(true)
	r["inspections"]=cached_results.duplicate(true)
	r["intuition"]=intuition_results.get(current().id,"")
	r["base_damage"]=r.damage
	r.damage=int(round(r.damage*float(effects.damage_multiplier)))
	r["reward_parts"]=Progression.reward_parts(r,effects,bool(current().returning),int(Narrative.read("consequences").apology_reward))
	r["coin_reward"]=r.reward_parts.total
	var before=coins
	coins=maxi(0,coins+int(r.coin_reward))
	r["coin_change"]=coins-before
	income+=int(r.coin_change)
	coin_gains+=maxi(0,int(r.coin_change))
	coin_losses+=maxi(0,-int(r.coin_change))
	records.append(r)
	score+=r.delta
	safety=maxi(0,safety-r.damage)
	if r.allow and not r.human:pending_anomalies.append(elapsed+float(current().anomaly_delay))
	phase="departure"
	phase_time=0
	view="lobby"
	overlay=""
	render_base()
	play_sound(stamp_sound)

func show_settings() -> void:
	overlay="settings"
	var p=popup("值班設定")
	text(p,"對話模式",Vector2(220,196),800,20,GOLD)
	if OS.has_feature("web"):
		live=false
		text(p,"網頁版使用離線預設對話，不需要 API 或金鑰。\n可詢問來意、心情與故事線索；不連接 AI 服務。",Vector2(220,237),810,18)
		var off=button(p,"● 離線對話模式",Rect2(220,327,840,48),func(): pass)
		off.disabled=true
	else:
		text(p,"離線模式使用預設回答。AI 模式需啟動本機代理並設定金鑰。\n連線失敗會標示離線備援，不影響調查及結算。",Vector2(220,237),810,18)
		var off=button(p,"● 離線模式" if not live else "離線模式",Rect2(220,327,405,48),func(): live=false; show_settings())
		var on=button(p,"● AI 模式" if live else "AI 模式",Rect2(655,327,405,48),func(): live=true; show_settings())
		off.disabled=busy
		on.disabled=busy
	button(p,"聲音：關" if muted else "聲音：開",Rect2(220,410,405,48),toggle_sound)
	text(p,"WASD／方向鍵移動，靠近後按 E。\n櫃檯中點物件調查；Esc 關閉內容或回到大廳。\n分數、安全值與身分只在天亮時顯示。",Vector2(220,493),810,19,MUTED)

func toggle_sound() -> void:
	muted=not muted
	rain.volume_db=-80 if muted else -11
	if muted:
		audio.stop()
		ambience.stop()
	show_settings()

func play_sound(stream: AudioStream) -> void:
	if muted:return
	audio.stop()
	audio.stream=stream
	audio.play()

func ambient(stream: AudioStream) -> void:
	if muted:return
	ambience.stop()
	ambience.stream=stream
	ambience.volume_db=-7
	ambience.play()

func explanation(r: Dictionary) -> String:
	var g: Dictionary=r.guest
	if g.human:return "倒影、燈下影子及鈴響後的眼睛均符合守則。緊張與抱怨不構成破綻。"
	var lines: Array=[]
	for flaw in r.flaws:
		match flaw:
			"mirror":lines.append("鏡中沒有倒影" if g.mirror_missing else "倒影的髮型與衣著和本人不同")
			"shadow":lines.append("開燈後身後仍沒有影子")
			"bell":lines.append("鈴響後雙眼變成全白")
	return "；".join(lines)+"。"

func finish_night() -> void:
	if phase!="closing":return
	var raw_score=score
	score=maxi(0,raw_score)
	nights.append({"night":night_number,"seed":night_seed,"event":event.duplicate(true),"guests":guests.duplicate(true),
		"records":records.duplicate(true),"score":score,"raw_score":raw_score,"safety":safety,"income":income,"coin_gains":coin_gains,"coin_losses":coin_losses,
		"start_coins":night_start_coins,"end_coins":coins,"energy_capacity":energy_capacity,"energy_remaining":energy,
		"energy_log":energy_log.duplicate(true),"upgrades":owned.duplicate(true),"shop_offers":[],
		"traces":traces.duplicate(true),"returnee":returnee.duplicate(true),"incidents":incident_log.duplicate(true),
		"low_safety_penalty":low_safety_penalty,"story_chapter":Story.chapter(night_number).duplicate(true),
		"story_clues":journal.filter(func(entry):return entry.night==night_number).duplicate(true)})
	nights[-1]["resulting_traces"]=Narrative.traces_for(run_seed,nights)
	phase="ending" if night_number>=Progression.events().size() else "night_summary"
	overlay=""
	render_base()

func all_records() -> Array:
	var result: Array=[]
	for night in nights:result.append_array(night.records)
	return result

func build_night_summary() -> void:
	text(ui,"第 %d 晚結算 · %s" % [night_number,event.name],Vector2(65,40),1100,32,GOLD)
	text(ui,"分數 %d / %d　安全 %d　能量剩餘 %d / %d" % [score,guests.size()*10,safety,energy,energy_capacity],Vector2(65,99),1100,21)
	text(ui,"收入 +%d　扣款 −%d　淨收入 %+d　金幣餘額 %d" % [coin_gains,coin_losses,income,coins],Vector2(65,144),1100,22,GOLD)
	var c=Story.chapter(night_number)
	var found=journal.any(func(entry):return entry.id==c.id)
	text(ui,"本晚故事｜"+(c.recap if found else c.title+"：尚未取得完整片段，手札保留空白。"),Vector2(65,182),1150,17,GOLD)
	build_record_list(records)
	button(ui,"前往升級商店",Rect2(65,682,290,55),open_shop)
	button(ui,"匯出目前紀錄",Rect2(375,682,290,55),export_log)
	button(ui,"故事手札 / 今晚的新片段",Rect2(685,682,350,55),show_journal)
	text(ui,"升級｜"+Progression.owned_text(owned)+"　痕跡 %d 處 · 回頭客 %d 位" % [traces.size(),0 if returnee.is_empty() else 1],Vector2(65,754),1150,14,MUTED)

func build_record_list(items: Array) -> void:
	var scroll=ScrollContainer.new()
	scroll.position=Vector2(65,220)
	scroll.size=Vector2(1150,427)
	ui.add_child(scroll)
	var list=VBoxContainer.new()
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",15)
	scroll.add_child(list)
	for r in items:
		var card=Control.new()
		card.custom_minimum_size=Vector2(1095,137)
		list.add_child(card)
		panel(card,Rect2(0,0,1115,137))
		var outcome="判斷正確" if r.correct and r.supported else ("身分判對，但依據不成立" if r.correct else "判斷錯誤")
		text(card,"%s　/　%s　/　%s　·　%s" % [r.name,"人類" if r.human else "偽人","允許" if r.allow else "拒絕",outcome],Vector2(20,14),1070,21,Color("99baa3") if r.correct and r.supported else Color("c9a08d"))
		text(card,explanation(r),Vector2(20,56),1070,18)
		text(card,("依據："+RULE_NAMES.get(r.reason,"未指定") if not r.allow else "允許入住")+"　金幣 %+d" % int(r.coin_change),Vector2(20,85),1070,14,MUTED)
		text(card,"基本 %+d　加班費 +%d　賠罪酬勞 +%d" % [r.reward_parts.base,r.reward_parts.overtime,r.reward_parts.apology],Vector2(20,109),1070,14,GOLD)

func open_shop() -> void:
	if phase not in ["night_summary","shop"] or night_number>=Progression.events().size():return
	if not shop_initialized:
		offers=Progression.shop_offers(Progression.seed_for(run_seed,night_number,1),owned)
		shop_initialized=true
		nights[-1].shop_offers=offers.duplicate(true)
	phase="shop"
	overlay=""
	render_base()

func purchase_block(item: Dictionary) -> String:
	if shop_buys>=2:return "本次已購買兩項"
	if int(owned.get(item.id,0))>=int(item.max_stacks):return "已達上限"
	if coins<int(item.price):return "金幣不足"
	return ""

func buy_upgrade(id: String) -> void:
	if phase!="shop" or overlay!="":return
	for item in offers:
		if item.id!=id:continue
		if purchase_block(item)!="":return
		coins-=int(item.price)
		owned[id]=int(owned.get(id,0))+1
		shop_buys+=1
		effects=Progression.apply_upgrade_effects(owned)
		purchases.append({"after_night":night_number,"id":id,"name":item.name,"price":item.price,"level":owned[id],"remaining_coins":coins})
		render_base()
		return

func build_shop() -> void:
	text(ui,"天亮補給站",Vector2(65,40),1100,36,GOLD)
	text(ui,"金幣 %d　·　本次已購買 %d / 2　·　第 %d 晚結束" % [coins,shop_buys,night_number],Vector2(65,102),1100,22)
	text(ui,"可直接離開；商品固定，不會因重新開啟而刷新。",Vector2(65,147),1100,17,MUTED)
	for i in range(offers.size()):
		var item: Dictionary=offers[i]
		var x=65+i*385
		var card=panel(ui,Rect2(x,205,360,350))
		text(card,item.name,Vector2(22,24),310,29,GOLD)
		text(card,item.description,Vector2(22,83),310,20)
		text(card,"價格 %d 金幣\n已持有 %d / %d" % [item.price,int(owned.get(item.id,0)),item.max_stacks],Vector2(22,196),310,19)
		var reason=purchase_block(item)
		var b=button(card,"購買" if reason=="" else reason,Rect2(22,282,316,48),func():buy_upgrade(item.id))
		b.name="buy_"+item.id
		b.disabled=reason!=""
	if offers.is_empty():text(ui,"所有升級均已滿級，準備迎接下一晚。",Vector2(65,290),1100,26)
	text(ui,"已購買｜"+Progression.owned_text(owned),Vector2(65,594),1130,18,GOLD)
	button(ui,"開始第 %d 晚" % [night_number+1],Rect2(65,682,330,55),next_night)
	button(ui,"匯出目前紀錄",Rect2(415,682,290,55),export_log)
	text(ui,"本晚剩餘能量 %d / %d；下晚重置。金幣與升級保留。" % [energy,energy_capacity],Vector2(65,754),1100,16,MUTED)

func next_night() -> void:
	if phase!="shop" or night_number>=Progression.events().size():return
	night_number+=1
	start_night()

func build_ending() -> void:
	text(ui,"五晚結束 / "+Cases.ending(all_records()),Vector2(65,35),1150,34,GOLD)
	var gains=0
	var losses=0
	var spent=0
	for night in nights:
		gains+=int(night.coin_gains)
		losses+=int(night.coin_losses)
	for p in purchases:spent+=int(p.price)
	text(ui,"金幣餘額 %d　收入 +%d　扣款 −%d　購物 −%d" % [coins,gains,losses,spent],Vector2(65,95),1150,22)
	text(ui,"第五晚淨收入 %+d　·　最後能量 %d / %d" % [income,energy,energy_capacity],Vector2(65,135),1150,18,MUTED)
	for i in range(nights.size()):
		var n: Dictionary=nights[i]
		var card=panel(ui,Rect2(65,187+i*74,1150,64))
		text(card,"第 %d 晚 · %s　分數 %d/%d　安全 %d　收入 %+d　接待 %d 位" % [n.night,n.event.name,n.score,n.guests.size()*10,n.safety,n.income,n.guests.size()],Vector2(16,7),985,17)
		text(card,"痕跡 %d 處　回頭客 %d 位　插曲 %d 次" % [n.traces.size(),0 if n.returnee.is_empty() else 1,n.incidents.size()],Vector2(16,35),985,14,MUTED)
		button(card,"查看",Rect2(1015,11,115,42),func():show_night_detail(i))
	text(ui,"已購買｜"+Progression.owned_text(owned),Vector2(65,581),1150,18,GOLD)
	button(ui,"重新開始五晚",Rect2(65,682,290,55),func():start_game())
	button(ui,"匯出整局紀錄",Rect2(375,682,290,55),export_log)
	button(ui,"回到標題",Rect2(685,682,260,55),show_title,MUTED)
	button(ui,"讀完這封信",Rect2(965,682,250,55),show_journal)
	text(ui,"307 號房的信 · 已找到 %d / 5 段，點「讀完這封信」查看故事收尾。" % journal.size(),Vector2(65,624),1150,18,MUTED)

func show_night_detail(at: int) -> void:
	overlay="night_detail"
	var p=popup("第 %d 晚 / %s" % [at+1,nights[at].event.name])
	var content=RichTextLabel.new()
	content.position=Vector2(220,190)
	content.size=Vector2(840,420)
	content.add_theme_font_override("normal_font",font)
	content.add_theme_font_size_override("normal_font_size",19)
	p.add_child(content)
	var night: Dictionary=nights[at]
	content.add_text("【大廳痕跡】\n")
	if night.traces.is_empty():content.add_text("本晚沒有累積痕跡。\n")
	for item in night.traces:content.add_text(item.description+"\n")
	content.add_text("\n【回頭客】\n"+("本晚沒有回頭客。" if night.returnee.is_empty() else night.returnee.name+" 再次到訪。")+"\n\n【插曲紀錄】\n")
	for item in night.incidents:content.add_text(item.description+"\n")
	content.add_text("\n【客人與收入】\n")
	for r in night.records:
		content.add_text("%s · %s · %s · 金幣 %+d\n開場：%s\n%s\n你的依據：%s\n基本 %+d／加班費 +%d／賠罪酬勞 +%d\n\n" % [r.name,"人類" if r.human else "偽人","允許" if r.allow else "拒絕",r.coin_change,r.guest.opening,explanation(r),RULE_NAMES.get(r.reason,"允許入住"),r.reward_parts.base,r.reward_parts.overtime,r.reward_parts.apology])
	if at==nights.size()-1 and nights.size()==Progression.events().size():
		content.add_text("值班已結束，不會新增第六晚。最後留下的痕跡紀錄：\n")
		for item in night.resulting_traces:content.add_text(item.description+"\n")

func export_data() -> Dictionary:
	return {"version":"0.6.0","story_journal":journal.duplicate(true),"story_definitions":Story.data().duplicate(true),"balance":Narrative.read("balance").duplicate(true),"seed":run_seed,"night":night_number,"phase":phase,"coins":coins,
		"upgrades":owned.duplicate(true),"purchases":purchases.duplicate(true),"nights":nights.duplicate(true),
		"upgrade_definitions":Progression.upgrades().duplicate(true),"event_definitions":Progression.events().duplicate(true),
		"opener_definitions":Narrative.read("openers").duplicate(true),"incident_definitions":Narrative.read("incidents").duplicate(true),"consequence_definitions":Narrative.read("consequences").duplicate(true),
		"ending":Cases.ending(all_records()) if nights.size()==Progression.events().size() else "尚未完成"}

func export_log() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(JSON.stringify(export_data(),"  ").to_utf8_buffer(),"night_record_v6.json","application/json")
		overlay="export"
		var panel=popup("下載本局紀錄")
		text(panel,"已向瀏覽器提出下載要求：night_record_v6.json\n若沒有出現，請檢查瀏覽器的下載權限。",Vector2(220,232),820,20)
		return
	var path="user://night_record_v6.json"
	var f=FileAccess.open(path,FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(export_data(),"  "))
		f.close()
		overlay="export"
		var p=popup("已匯出本局紀錄")
		text(p,ProjectSettings.globalize_path(path),Vector2(220,232),820,20)
		button(p,"開啟資料夾",Rect2(220,449,405,51),func():OS.shell_open(ProjectSettings.globalize_path("user://")))

func _draw() -> void:
	if phase in ["ending","night_summary","shop"]:
		draw_rect(Rect2(0,0,1280,800),Color("0c141c"))
	elif view=="desk" and index<guests.size():Art.desk(self,self)
	else:Art.lobby(self,self)

func _exit_tree() -> void:
	for player_node in [audio,rain,ambience]:
		if is_instance_valid(player_node):player_node.stop()

func credits_text() -> String:
	var names: Array=[]
	for member in Narrative.read("credits"):
		names.append(" ".join([member.student_id,member.get("class",""),member.get("name","")]).strip_edges())
	return "製作組員｜"+"　／　".join(names)

func bell_reaction_visible() -> bool:
	return overlay=="bell" and not review_mode and inspection_active and bell_remaining>0 and float(effects.bell_duration)-bell_remaining>=float(current().bell_onset) and bool(current().white_eyes)

func bell_observation_text() -> String:
	if not cached_results.has("bell"):return "尚未按鈴"
	var result: Dictionary=cached_results.bell
	if result.observed_white:return "有看到雙眼變白"
	return "沒看到雙眼變白"+("（觀察已結束）" if result.complete else "（提前中止，不能當成正常證明）")

func build_desk_controls() -> void:
	var card=panel(ui,Rect2(900,112,335,414))
	text(card,"正在接待",Vector2(20,17),295,15,MUTED)
	text(card,current().name,Vector2(20,43),295,29,GOLD)
	text(card,current().job+" · "+current().prop.name,Vector2(20,88),295,17)
	text(card,current().personality,Vector2(20,116),295,16,MUTED)
	text(card,"本次觀察",Vector2(20,160),295,18,GOLD)
	observation_label=text(card,"",Vector2(20,197),295,17)
	text(card,"尚未檢查 ≠ 正常\n只用三項破綻作為拒絕理由",Vector2(20,345),295,15,MUTED)
	var labels={"chat":"交談 · 免費","mirror":"鏡面檢查","shadow":"檢查燈","bell":"櫃檯鈴","decision":"審查決定"}
	for key in hotspots():
		var b=button(ui,labels[key],hotspots()[key],func():open_overlay(key))
		b.name="desk_"+key
	var strip=panel(ui,Rect2(42,638,1196,82))
	var c=Story.chapter(night_number)
	text(strip,"307 號房的信 · 第 %d 章｜%s" % [night_number,c.title],Vector2(16,10),960,18,GOLD)
	var objective="這位客人提到了信件，可以在交談中追問。" if current().has("story_id") else "留意提到信件的客人；故事說法不代表身分。"
	story_progress_label=text(strip,objective,Vector2(16,43),960,16,MUTED)
	button(strip,"翻閱故事手札",Rect2(988,20,192,40),show_journal)

func observations_text() -> String:
	var lines: Array=[]
	for key in Cases.IDS:
		var caption={"mirror":"鏡面","shadow":"燈下影子","bell":"鈴聲"}[key]
		var result="尚未檢查"
		if cached_results.has(key):
			var r: Dictionary=cached_results[key]
			if key=="mirror":result="倒影缺失或不一致" if r.mirror_missing or r.appearance!=r.reflection else "倒影一致"
			elif key=="shadow":result="沒有影子" if r.shadow_missing else "看見影子"
			else:result="有看到白眼" if r.observed_white else ("沒看到白眼" if r.complete else "觀察未完成")
		lines.append(caption+"｜"+result)
	return "\n\n".join(lines)

func collect_story(question: String) -> void:
	if not current().has("story_id") or not Story.is_question(question):return
	var id_value=current().story_id
	if journal.any(func(entry):return entry.id==id_value):return
	var c=Story.chapter(night_number)
	journal.append({"id":id_value,"night":night_number,"guest_id":current().id,"guest_name":current().name,"title":c.title,"clue":c.clue,"recap":c.recap})

func show_journal() -> void:
	overlay="journal"
	var p=popup("307 號房的信｜已找到 %d / 5" % journal.size())
	var content=RichTextLabel.new()
	content.position=Vector2(220,187)
	content.size=Vector2(840,438)
	content.add_theme_font_override("normal_font",font)
	content.add_theme_font_size_override("normal_font_size",20)
	p.add_child(content)
	content.add_text("這是客人提供的故事，不是入住審查的確定證據。\n在交談中點「追問剛才的話」，可以收集信件片段。\n\n")
	if phase=="ending":content.add_text(Story.epilogue(journal,Cases.ending(all_records()))+"\n\n")
	for n in range(1,night_number+1):
		var c=Story.chapter(n)
		content.add_text("第 %d 章｜%s\n" % [n,c.title])
		var found=journal.filter(func(entry):return entry.id==c.id)
		if found.is_empty():content.add_text(c.brief+"\n【尚未取得客人的完整說法】\n\n")
		else:content.add_text(found[0].guest_name+" 提供的片段："+found[0].clue+"\n"+c.recap+"\n\n")
