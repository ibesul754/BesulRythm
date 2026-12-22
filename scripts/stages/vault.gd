extends StageView

const HUB: Vector2 = Vector2(640,363)

func _draw() -> void:
	if not judge:
		return
	var section: Dictionary = config.options.phases[0]
	for chapter: Dictionary in config.options.phases:
		if chapter.beat<=beat:
			section = chapter
	var heat: float = section.energy
	var open: float = smoothstep(final_beat,final_beat+2,beat)
	var punch: float = pulse*heat
	draw_rect(Rect2(-50,-50,1380,820),t.background)
	if t.background_texture:
		image(t.background_texture,640,360,1280,720)
	else:
		for i: int in 30:
			var wave: PackedVector2Array = []
			for j: int in 129:
				wave.append(Vector2(j*10,i*27+49*sin(j*.11+i*.28+beat*.13)))
			draw_polyline(wave,Color(t.secondary,.105),1.6,true)
		for i: int in 3:
			draw_rect(Rect2(16+i*6,16+i*6,1248-i*12,688-i*12),t.sky_detail,false,2)
		for side: int in [-1,1]:
			move(640,359,0,side,1)
			for sign_y: int in [-1,1]:
				move(525,sign_y*267 if sign_y>0 else -235)
				for band: int in 3:
					var guilloche: PackedVector2Array = []
					for point: int in 193:
						var a: float = point*TAU/192
						var offset: float = 6*sin(a*13+band*2+beat*.33)
						guilloche.append(Vector2.from_angle(a)*Vector2(51+offset,31+offset))
					draw_polyline(guilloche,t.sky_detail,1.5,true)
				star(0,0,14,t.accent)
				back()
			for j: int in 23:
				var v: Vector2 = Vector2(395+j*9,0)
				draw_line(v+Vector2(0,-191+j*5),v+Vector2(0,208-j*4),Color(t.secondary,.2),2)
			_bird(464,47,side)
			back()
	move(640,363,0,1+.012*punch,1+.012*punch)
	for i: int in 12:
		draw_arc(Vector2.ZERO,226+i*6,0,TAU,152,t.accent if i%5==0 else t.sky_detail,2,true)
	oval(0,0,221,221,ink)
	for i: int in 72:
		var angle: float = i*TAU/72+beat*.037
		var v: Vector2 = Vector2.from_angle(angle)
		draw_line(v*174,v*(205 if i%6 else 218),t.accent if i%6==0 else t.sky_detail,3,true)
	for i: int in 6:
		move(0,0,i*PI/3+beat*.045)
		poly([Vector2(0,-33-100*open),Vector2(-96,-92-43*open),Vector2(-7,-162-21*open),Vector2(79,-92-22*open)],t.leaf,3)
		for j: int in 8:
			draw_line(Vector2(-44+j*7,-91-52*open),Vector2(9+j*4,-141-26*open),t.sky_detail,2)
		back()
	oval(0,0,103+open*38,103+open*38,t.accent if open>0 else ink,6)
	draw_arc(Vector2.ZERO,91,0,TAU,92,white,2,true)
	label("%03d"%combo,0,-15,58,ink if open>0 else t.accent)
	label("OPEN" if open>0 else "COMBO",0,43,19,ink if open>0 else white)
	back()
	if t.midground:
		image(t.midground,640,360,1280,720)
	for side: int in [-1,1]:
		var target_pos: Vector2 = HUB+Vector2(side*267,0)
		var c: Color = t.primary if side<0 else t.secondary
		draw_arc(HUB,267,-PI*.5,PI*.5 if side==1 else -PI*1.5,66,Color(c,.64),7,true)
		oval(target_pos.x,target_pos.y,42,42,ink)
		arc(target_pos.x,target_pos.y,38,0,TAU,c,6)
		label("Z" if side<0 else "X",target_pos.x,target_pos.y-3,30,white)
		for j: int in range(judge.notes.size()-1,-1,-1):
			var note: Dictionary = judge.notes[j]
			var d: float = note.event.beat-beat
			if note.done or d>config.options.approach or (note.event.type=="left" and side>0) or (note.event.type=="right" and side<0):
				continue
			var p: Vector2 = HUB+Vector2(side*267,0).rotated(-side*d*PI*.5/config.options.approach)
			var both: bool = note.event.type=="chord"
			var r: float = 19.5+5.5*(1-smoothstep(.08,.56,d))
			if prop("star_coin" if both else ("left_coin" if side<0 else "right_coin"),p.x,p.y,2*r,2*r):
				continue
			oval(p.x,p.y,r,r,t.accent if both else c,4)
			arc(p.x,p.y,r-6,0,TAU,ink,2)
			if both:
				star(p.x,p.y,r*.47,ink)
			else:
				label("Z" if side<0 else "X",p.x,p.y-1,20,ink)
		if age<.32 and (last_event.get("type")=="chord" or last_event.get("type")==("left" if side<0 else "right")):
			var flash: Color = t.miss if result=="miss" else (t.accent if last_event.type=="chord" else c)
			arc(target_pos.x,target_pos.y,44+age*240,0,TAU,Color(flash,1-age/.32),7)
			if last_event.type=="chord" and result=="perfect":
				for spark: int in 11:
					var v: Vector2 = target_pos+Vector2.from_angle(TAU*spark/11+age)*(56+age*342)
					star(v.x,v.y,15*(1-age/.32),flash,age*6)
	for i: int in 12+int(heat*28):
		var y: float = fposmod(i*291+beat*67,680)
		var x: float = (i*131)%1280
		if open>0 or absf(x-640)>370:
			star(x,y,3+punch*7,t.accent,beat*.4)
	label(config.title.to_upper(),640,54,28,t.secondary)
	label("No. "+config.id.get_slice("_",1),139,66,26,t.accent)
	label(section.name.to_upper(),640,666,27,t.accent)
	label("Z   /   LEFT",188,584,25,t.primary)
	label("RIGHT   /   X",1091,584,25,t.secondary)
	if beat<8:
		label("Gold stars  ·  Z + X",640,565,24,white,8)
	elif age<.37:
		label(result.to_upper(),640,518-45*age,28,white,8)
	if t.foreground:
		image(t.foreground,640,360,1280,720)

func _bird(x: float,y: float,side: int) -> void:
	var active: bool = last_event.get("type") in ["chord","left" if side<0 else "right"]
	var tilt: float = (hit*.18-miss*.36) if active else 0.0
	move(x,y+8*sway,.07*sway+tilt)
	if override_actor(0 if side<0 else 1,pose,Vector2.ZERO,Vector2(239,316)):
		back()
		return
	var c: Color = t.primary if side<0 else t.secondary
	poly([Vector2(-50,27),Vector2(123,151),Vector2(36,114),Vector2(92,162),Vector2(-59,86)],ink,3)
	oval(8,19,79,107,t.secondary,6)
	poly([Vector2(-63,-63),Vector2(-149,-87),Vector2(-68,-99)],t.accent,5)
	oval(-8,-71,75,73,ink)
	oval(-37,-83,24,19,c)
	oval(-42,-84,7,10,ink)
	oval(-39,-87,3,4,white)
	move(-10,-140,.13)
	box(0,0,172,16,3,c,5)
	box(0,-34,104,67,10,ink,4)
	box(0,-13,108,15,2,c)
	for line: int in 6:
		var point: Vector2 = Vector2(11+line*5,-59)
		draw_line(point,point+Vector2(6,34),t.sky_detail,1.5,true)
	back()
	poly([Vector2(-41,-14),Vector2(58,-31),Vector2(106,117),Vector2(9,83)],t.leaf,5)
	for i: int in 11:
		draw_line(Vector2(-10+i*5,4),Vector2(26+i*6,87+i*2),t.secondary,2)
	poly([Vector2(-77,-36),Vector2(57,-31),Vector2(-51,6)],c,4)
	back()
