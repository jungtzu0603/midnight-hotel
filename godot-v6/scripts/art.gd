extends RefCounted

static func rect(c: CanvasItem, r: Rect2, color: String) -> void:
	c.draw_rect(r,Color(color))

static func label(c: CanvasItem, font: Font, value: String, pos: Vector2, size: int, color: String = "c6b995") -> void:
	c.draw_string(font,pos,value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(color))

static func portrait(c: CanvasItem, pos: Vector2, a: Dictionary, s: float, absent: bool = false) -> void:
	if absent: return
	var skin=Color(a.skin)
	var hair=Color(a.hair)
	var coat=Color(a.coat)
	var parts=[
		[Rect2(-9,-31,18,19),skin.darkened(.14)], [Rect2(-8,-31,16,17),skin],
		[Rect2(-10,-34,20,8),hair], [Rect2(-10,-29,3,10),hair],
		[Rect2(7,-29,3,10),hair], [Rect2(-3,-15,6,5),skin.darkened(.16)],
		[Rect2(-13,-11,26,18),coat.darkened(.18)], [Rect2(-10,-11,20,18),coat],
		[Rect2(-3,-10,6,13),Color("c5bfaf")], [Rect2(-2,-7,4,8),coat.darkened(.55)],
		[Rect2(-7,7,5,7),Color("252930")], [Rect2(2,7,5,7),Color("252930")],
		[Rect2(-6,-24,4,1),hair], [Rect2(2,-24,4,1),hair],
		[Rect2(-5,-22,2,2),Color("252b2c")], [Rect2(3,-22,2,2),Color("252b2c")],
		[Rect2(0,-20,1,3),skin.darkened(.25)], [Rect2(-2,-16,4,1),Color("906d60")]]
	for part in parts:
		var r: Rect2=part[0]
		c.draw_rect(Rect2(pos+r.position*s,r.size*s),part[1])
	match int(a.style):
		1:
			c.draw_rect(Rect2(pos+Vector2(-11,-30)*s,Vector2(4,20)*s),hair)
			c.draw_rect(Rect2(pos+Vector2(7,-30)*s,Vector2(4,20)*s),hair)
		2:
			c.draw_rect(Rect2(pos+Vector2(-11,-35)*s,Vector2(22,6)*s),hair)
			c.draw_rect(Rect2(pos+Vector2(-6,-38)*s,Vector2(13,4)*s),hair)
		3:
			c.draw_rect(Rect2(pos+Vector2(-11,-36)*s,Vector2(22,5)*s),coat.darkened(.4))
			c.draw_rect(Rect2(pos+Vector2(-13,-32)*s,Vector2(26,3)*s),coat.darkened(.5))
	if int(a.accessory)==1:
		c.draw_rect(Rect2(pos+Vector2(-7,-23)*s,Vector2(6,4)*s),Color("45454a"),false,s)
		c.draw_rect(Rect2(pos+Vector2(1,-23)*s,Vector2(6,4)*s),Color("45454a"),false,s)
		c.draw_line(pos+Vector2(-1,-21)*s,pos+Vector2(1,-21)*s,Color("45454a"),s)
	elif int(a.accessory)==2:
		c.draw_rect(Rect2(pos+Vector2(-9,-11)*s,Vector2(18,3)*s),Color("baaa8b"))
		c.draw_rect(Rect2(pos+Vector2(5,-8)*s,Vector2(3,10)*s),Color("a39377"))

	draw_prop(c,pos,a.get("prop",""),s)

static func lobby(c: CanvasItem, m) -> void:
	rect(c,Rect2(0,0,1280,800),"0b1119")
	rect(c,Rect2(90,115,1100,625),"17232b")
	# Wallpaper and timber flooring; fewer outlines keep the room readable.
	for x in range(95,1190,28): rect(c,Rect2(x,120,2,145),"26333a")
	rect(c,Rect2(90,257,1100,23),"614c3c")
	for y in range(282,740,28):
		for x in range(92,1190,85):
			rect(c,Rect2(x,y,82,26),"293239" if (y/28+x/85)%3==0 else "252d33")
	for x in [330,778]:
		rect(c,Rect2(x,143,172,111),"695640")
		rect(c,Rect2(x+8,151,156,95),"111c29")
		for k in range(10):
			var yy=159+int(m.elapsed*65+k*19)%62
			rect(c,Rect2(x+15+k*14,yy,2,16),"3d5364")
		rect(c,Rect2(x+82,149,5,99),"695640")
		rect(c,Rect2(x+5,196,162,4),"695640")
	# The fixed rules live on a physical notice board, no floating text.
	rect(c,Rect2(140,172,144,140),"72543b")
	rect(c,Rect2(150,182,124,119),"b9ad8b")
	label(c,m.font,"夜班守則",Vector2(167,207),18,"493f35")
	for y in range(220,286,14):rect(c,Rect2(164,y,94 if y%3==0 else 80,3),"8d8065")
	# Stairwell remains empty; symptoms never appear as a verdict toast.
	rect(c,Rect2(1030,143,120,135),"090d13")
	for i in range(5):rect(c,Rect2(1037,239-i*13,106,4),"30363b")
	rect(c,Rect2(1050,128,80,6),"826746")
	rect(c,Rect2(550,156,180,71),"111b22")
	label(c,m.font,"MIDNIGHT",Vector2(567,184),23)
	label(c,m.font,"旅  館",Vector2(602,215),20)
	rect(c,Rect2(514,470,252,233),"49383a")
	c.draw_rect(Rect2(522,478,236,216),Color("8b6c50"),false,3)
	draw_traces(c,m)
	# Warm pool of light.
	c.draw_colored_polygon(PackedVector2Array([Vector2(640,185),Vector2(417,460),Vector2(862,460)]),Color(1,.8,.45,.035))
	if m.player.y<328:portrait(c,m.player,{"coat":"567b82","hair":"30313b","skin":"cba98b","style":0,"accessory":0},2.8)
	rect(c,Rect2(457,350,366,100),"48392e")
	rect(c,Rect2(447,342,386,18),"98794f")
	rect(c,Rect2(473,374,334,54),"392f28")
	c.draw_rect(Rect2(478,379,324,44),Color("856644"),false,2)
	label(c,m.font,"RECEPTION",Vector2(555,412),23)
	rect(c,Rect2(490,325,42,17),"cbc2a4")
	rect(c,Rect2(715,317,57,25),"59625d")
	rect(c,Rect2(790,332,15,10),"bd9b5c")
	for x in [119,1124]:
		rect(c,Rect2(x,643,37,43),"795d43")
		rect(c,Rect2(x+17,590,5,57),"607765")
		rect(c,Rect2(x-5,602,51,16),"3a5a51")
		rect(c,Rect2(x+1,582,35,22),"42665b")
	# Empty sofa and entrance.
	rect(c,Rect2(155,465,173,69),"384b4d")
	rect(c,Rect2(162,458,158,28),"4b5d5a")
	for x in [158,310]:rect(c,Rect2(x,474,14,73),"584b3e")
	rect(c,Rect2(540,722,200,21),"78624a")
	var actors=[{"pos":m.player,"a":{"coat":"567b82","hair":"30313b","skin":"cba98b","style":0,"accessory":0},"s":2.8}]
	if m.phase in ["arrival","opening","active","departure"] and m.index<m.guests.size():
		actors.append({"pos":m.guest_position,"a":m.current().appearance,"s":3.15})
	actors.sort_custom(func(a,b):return a.pos.y+a.s*14 < b.pos.y+b.s*14)
	for actor in actors:
		if actor.pos.y<328:continue
		portrait(c,actor.pos,actor.a,actor.s)
	if m.phase=="title":
		portrait(c,Vector2(640,572),{"coat":"8c736b","hair":"31353a","skin":"cba98b","style":2,"accessory":0},3.15)
	draw_incident(c,m)
	if m.anomaly_level>0:
		c.draw_rect(Rect2(90,115,1100,625),Color(0.02,.025,.045,m.darkness))
		if m.pulse>0:
			c.draw_rect(Rect2(90,115,1100,625),Color(.02,.02,.04,.09*m.pulse))

static func desk(c: CanvasItem, m) -> void:
	rect(c,Rect2(0,0,1280,800),"0a1119")
	rect(c,Rect2(45,92,1190,455),"18242b")
	for x in range(55,1235,30): rect(c,Rect2(x,96,2,447),"25333a")
	rect(c,Rect2(486,105,308,405),"101923")
	for y in range(128,430,45): rect(c,Rect2(500,y,280,3),"19252c")
	rect(c,Rect2(969,143,161,350),"0c121b")
	for y in range(348,490,25): rect(c,Rect2(981,y,138,4),"263039")
	# Large, calm portrait. No generated appearance implies guilt by itself.
	portrait(c,Vector2(640,457),m.current().appearance,8.0)
	# Mirror is a physical inspection target.
	rect(c,Rect2(133,158,218,314),"655443")
	rect(c,Rect2(144,169,196,291),"23323a")
	# Inspection results belong inside the tool view, including the free wide mirror.
	rect(c,Rect2(144,169,196,291),"393d48")
	for x in range(150,340,18):rect(c,Rect2(x,173,3,282),"30343e")
	c.draw_rect(Rect2(144,169,196,291),Color(.45,.62,.65,.12))
	c.draw_line(Vector2(160,200),Vector2(312,351),Color(.6,.7,.7,.12),3)
	# Foreground counter holds only the items the player can interact with.
	rect(c,Rect2(0,538,1280,262),"4b3b30")
	rect(c,Rect2(0,538,1280,16),"a18259")
	for y in range(570,800,24):rect(c,Rect2(0,y,1280,2),"584334")
	label(c,m.font,"交談 → 選擇檢查 → 審查決定",Vector2(55,533),17)
	draw_incident(c,m)
	if m.anomaly_level>0:
		c.draw_rect(Rect2(45,92,1190,446),Color(.015,.02,.04,m.darkness))
		if m.pulse>0:c.draw_rect(Rect2(45,92,1190,446),Color(.02,.02,.04,.09*m.pulse))
	if m.overlay=="" and m.hover_target!="":
		var r: Rect2=m.hotspots()[m.hover_target]
		c.draw_rect(r,Color(.82,.71,.49,.72),false,2)

static func inspection(c: CanvasItem, m) -> void:
	var g: Dictionary=m.cached_results.get(m.overlay,m.current()) if m.review_mode else m.current()
	var active: bool=m.inspection_active
	if m.overlay=="mirror":
		rect(c,Rect2(245,194,345,355),"1f2c32")
		rect(c,Rect2(682,194,345,355),"293b40")
		portrait(c,Vector2(417,440),g.appearance,6)
		if active:portrait(c,Vector2(854,440),g.reflection,6,g.mirror_missing)
		else:
			rect(c,Rect2(690,202,329,339),"41434e")
			for x in range(698,1019,22):rect(c,Rect2(x,204,4,333),"353944")
		label(c,m.font,"眼前的客人",Vector2(350,532),19)
		label(c,m.font,"鏡中倒影" if active else "鏡布尚未拉開",Vector2(787,532),19)
	else:
		rect(c,Rect2(245,194,782,355),"384149" if active and m.overlay=="shadow" else "1c2831")
		if active and m.overlay=="shadow":
			c.draw_colored_polygon(PackedVector2Array([Vector2(290,500),Vector2(990,207),Vector2(990,534)]),Color(1,.87,.55,.12))
			if not g.shadow_missing:
				c.draw_circle(Vector2(824,296),39,Color("111923"))
				rect(c,Rect2(781,331,92,143),"111923")
				rect(c,Rect2(789,465,27,65),"111923")
				rect(c,Rect2(840,465,27,65),"111923")
		portrait(c,Vector2(560,440),g.appearance,6)
		if m.bell_reaction_visible():
			rect(c,Rect2(530,308,12,12),"f4f5e8")
			rect(c,Rect2(578,308,12,12),"f4f5e8")
		label(c,m.font,"觀察身後牆面" if m.overlay=="shadow" else ("觀察紀錄" if m.review_mode else "觀察雙眼"),Vector2(755,515),20)

static func draw_prop(c: CanvasItem, p: Vector2, prop: String, scale_value: float) -> void:
	var s=scale_value
	match prop:
		"umbrella":
			c.draw_line(p+Vector2(18,-12)*s,p+Vector2(18,13)*s,Color("b7aaa0"),s)
			c.draw_colored_polygon(PackedVector2Array([p+Vector2(14,-13)*s,p+Vector2(21,-13)*s,p+Vector2(18,9)*s]),Color("537a89"))
			c.draw_rect(Rect2(p+Vector2(17,16)*s,Vector2(2,3)*s),Color("668b99"))
		"doll":
			c.draw_rect(Rect2(p+Vector2(9,-4)*s,Vector2(10,12)*s),Color("ae8e84"))
			c.draw_rect(Rect2(p+Vector2(10,-10)*s,Vector2(8,7)*s),Color("d2b8a0"))
			for x in [12,16]:c.draw_rect(Rect2(p+Vector2(x,-7)*s,Vector2(1,1)*s),Color("34313c"))
		"suitcase":
			c.draw_rect(Rect2(p+Vector2(13,-2)*s,Vector2(6,5)*s),Color("a18e67"),false,s)
			c.draw_rect(Rect2(p+Vector2(11,2)*s,Vector2(12,13)*s),Color("7d664f"))
			c.draw_rect(Rect2(p+Vector2(16,2)*s,Vector2(2,13)*s),Color("b19a72"))
		"flowers":
			for x in [13,16,19]:
				c.draw_line(p+Vector2(16,9)*s,p+Vector2(x,-7)*s,Color("718967"),s)
				c.draw_rect(Rect2(p+Vector2(x-2,-10)*s,Vector2(4,5)*s),Color("c59b91"))
		"camera":
			c.draw_line(p+Vector2(-4,-11)*s,p+Vector2(-7,0)*s,Color("a99885"),s)
			c.draw_line(p+Vector2(4,-11)*s,p+Vector2(7,0)*s,Color("a99885"),s)
			c.draw_rect(Rect2(p+Vector2(-8,-1)*s,Vector2(16,10)*s),Color("424951"))
			c.draw_circle(p+Vector2(0,4)*s,3*s,Color("8d9b9d"))
		"folder":
			c.draw_rect(Rect2(p+Vector2(8,-4)*s,Vector2(13,16)*s),Color("b5a787"))
			for y in [0,3,6]:c.draw_rect(Rect2(p+Vector2(10,y)*s,Vector2(8,1)*s),Color("7e786d"))

static func draw_traces(c: CanvasItem, m) -> void:
	for item in m.traces:
		match item.cue:
			"footprints":
				for i in range(7):
					c.draw_rect(Rect2(810+i*23,674-i*43+(i%2)*10,9,17),Color("405b63"))
			"door":
				c.draw_colored_polygon(PackedVector2Array([Vector2(1037,147),Vector2(1094,158),Vector2(1094,263),Vector2(1037,274)]),Color("655447"))
				c.draw_rect(Rect2(1082,207,5,6),Color("ac9366"))
			"stain":
				c.draw_rect(Rect2(550,625,72,30),Color("34484b"))
				c.draw_rect(Rect2(572,613,73,37),Color("34484b"))
			"lamp":
				c.draw_rect(Rect2(1008,143,11,38),Color("a89673"))
				c.draw_rect(Rect2(1002,146,23,19),Color("d3be86") if int(m.elapsed*2)%3!=0 else Color("6d6656"))

static func draw_incident(c: CanvasItem, m) -> void:
	if m.incident_remaining<=0:return
	match m.incident_effect:
		"flicker":
			# Only background canvas; never cover the tool observation modal.
			if int(m.incident_remaining*6)%2==0:c.draw_rect(Rect2(90,115,1100,420),Color(.02,.03,.04,.10))
		"silhouette":
			var p=Vector2(418,203) if m.view=="lobby" else Vector2(1045,239)
			c.draw_circle(p,8,Color("35464e"))
			c.draw_rect(Rect2(p+Vector2(-8,7),Vector2(16,30)),Color("35464e"))
		"rain":
			for i in range(12):c.draw_line(Vector2(344+i*12,170),Vector2(341+i*12,193),Color("597180"),2)
