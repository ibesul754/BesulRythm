class_name StageSelect
extends ParadeCast

var gamepad: bool = false

var roster: Array[StageConfig] = []
var prefs: Preferences
var choosing: bool
var choices: Array[PaperMenu.Choice]
var tab: int = 0
var ids: Array[int] = []
var intro: float = 1.0
var focus: int
var beat: float

func illustrate() -> void:
	beat = Conductor.song_beat
	pulse = pow(1-Conductor.beat_phase,3)*t.beat_pulse
	sway = sin(beat*PI)*t.beat_pulse
	paint_rect(Rect2(-500,-350,2280,1420),t.background)
	if t.background_texture:
		image(t.background_texture,640,360,1280,720)
	else:
		for i: int in 30:
			var a: float = i*TAU/30+.009*sway
			var center: Vector2 = Vector2(640,405)
			poly([center,center+Vector2.from_angle(a)*890,center+Vector2.from_angle(a+.101)*890],t.sky_detail)
	if choosing:
		_hub()
	else:
		_parade()

func _parade() -> void:
	for d: int in [-1,1]:
		move(640,0,0,d,1)
		for i: int in 8:
			var x: float = 276+51*i
			var y: float = -27+sin(i*.32)*101
			move(x,y,.23*sway+.5*cos(i*.32))
			poly([Vector2(-23,0),Vector2(23,0),Vector2(0,59)],[t.primary,t.secondary,t.accent][i%3],4)
			stroke(Vector2(-27,0),Vector2(27,0),5,ink)
			back()
		for i: int in 3:
			move(403+i*84,187+77*(i%2)+sway*7,.22+.16*sway)
			if i==1:
				star(0,0,33+6*pulse,t.primary)
			else:
				oval(0,0,22,15,ink)
				stroke(Vector2(17,0),Vector2(17,-61),10,ink)
				stroke(Vector2(17,-61),Vector2(46,-41),11,ink)
			back()
		back()
	for i: int in 45:
		var p: Vector2 = Vector2((i*283)%1280,fposmod(77*i+beat*15,531))
		move(p.x,p.y,i+beat*.4)
		box(0,0,9,20,3,[t.primary,t.leaf,t.accent][i%3])
		back()
	move(640,164,-.045+.009*sway,1+.035*pulse,1-.026*pulse)
	if t.logo:
		image(t.logo,0,0,706,307)
	else:
		move(0,31,-.017,1,.98)
		box(0,9,814,180,88,ink,8)
		box(0,-5,814,180,88,t.accent,9)
		for d: int in [-1,1]:
			star(d*361,-8,22+pulse*6,white,.16)
		for pass_no: int in 4:
			label("BesulRythm",0,[-2,-7,7,-5][pass_no],137,[ink,ink,ink,t.primary][pass_no],[30,27,17,10][pass_no],white if pass_no<2 else ink,666)
		back()
	back()
	paint_rect(Rect2(-330,495,1940,440),t.secondary)
	paint_rect(Rect2(-330,495,1940,7),ink)
	for i: int in range(-6,34):
		paint_rect(Rect2(i*50,554,50,23),t.leaf if i%2 else white)
	for i: int in 6:
		var step: float = sin(beat*PI+i*PI)
		var x: float = 130+i*204
		var y: float = 430-absf(step)*16
		oval(x,531,73,10,Color(ink,.23))
		move(x,y,step*.08)
		for d: int in [-1,1]:
			line_art(Vector2(d*26,60),Vector2(d*40+step*d*17,91+step*d*11),15,ink)
			oval(d*40+step*d*17,91+step*d*11,24,12,white,5)
			line_art(Vector2(d*37,36),Vector2(d*76,48+step*d*24),19,white)
		box(0,44,107,72,28,roster[i].theme.primary,7)
		box(0,62,98,11,3,t.accent,3)
		portrait(roster[i],0,-15,.76+.034*pulse,-step*.06)
		back()

func _hub() -> void:
	var original: ThemeConfig = t
	var base: ThemeConfig = t
	for item: StageConfig in roster:
		if item.category==tab:
			base = item.theme
			break
	if tab>0:
		palette(base)
		var bg: Color = ink if tab!=2 else t.leaf
		paint_rect(Rect2(-210,-136,1700,1000),bg)
		if tab==1:
			for j: int in 38:
				paint_line(Vector2(j*41-90,-70),Vector2(j*41-90,820),t.leaf,2)
				paint_line(Vector2(-90,j*41),Vector2(1400,j*41),t.leaf,2)
			cut([-105,445,1400,122,1400,317,-105,653],t.primary)
		elif tab==2:
			for j: int in 24:
				var x: float = j*111-790+fposmod(beat*34,111)
				cut([x,800,x+572,-90,x+619,-90,x+11,800],t.sky_detail)
		elif tab==4:
			for n: int in range(-10,11):
				paint_line(Vector2(640,292),Vector2(640+217*n,920),t.leaf,6)
				paint_line(Vector2(640,292),Vector2(640+277*n,-260),t.leaf,5)
			for n: int in 10:
				var y: float = pow((n+fposmod(beat,1))/10.0,3)*610
				paint_line(Vector2(-100,292+y),Vector2(1420,292+y),Color(white,.15),3)
		else:
			for j: int in 2:
				var center: Vector2 = Vector2(j*1280,398)
				for n: int in 14:
					arc(center.x,center.y,87+39*n,0,TAU,Color(white,.12),2)
				oval(center.x,center.y,114+pulse*8,114+pulse*8,t.primary)
			paint_rect(Rect2(-90,153,1480,6),white)
	for j: int in 5:
		var btn: PaperMenu.Choice = choices[ids.size()+j]
		var active: bool = j==tab
		var fill: Color = t.primary if active else white
		var fg: Color = white if active else ink
		move(btn.center.x,btn.center.y-2*pulse*int(active),0,btn.zoom,btn.zoom)
		if tab==0:
			box(0,5,207,53,26,ink)
			box(0,0,207,53,26,fill,5)
		else:
			ribbon(0,0,196,51,fill)
			if active:
				ribbon(0,32,163,5,t.accent)
		label(["CALL & RESPONSE","DODGE & PULSE","BEAT BRAWL!","ICONIC SOUNDTRACKS","SABER SLASH!"][j],0,-2,17 if tab==0 else 21,fg,0,Color.TRANSPARENT,182)
		back()
	if ids.is_empty():
		box(640,388,694,169,21,white,7)
		label("No matches in this mode",640,357,40,ink)
		label("Choose ALL to see every stage",640,418,28,ink)
	for i: int in ids.size():
		var choice: PaperMenu.Choice = choices[i]
		var item: StageConfig = roster[ids[i]]
		var k: float = choice.zoom*(.91 if tab==0 else .96)
		var enter: float = pow(1-intro,3)*(40+i*9)
		move(choice.center.x,choice.center.y+enter,0,k,k)
		if tab==0:
			_sleeve(i,item)
		else:
			_poster(i,item)
		if item.id in prefs.favorites:
			star(77 if tab==0 else 0,-28 if tab==0 else -165,16,Color("ffc528"),.15)
		back()
	if focus>=0 and focus<ids.size():
		var entry: StageConfig = roster[ids[focus]]
		var rec: Dictionary = prefs.records.get(prefs.key(entry),{})
		if rec.has("combo"):
			label(Words.get_text("BEST CHAIN")+"   "+str(rec.combo),1137,610,17,white,4,Color.TRANSPARENT,181)
			label(Words.get_text("CLEARED" if rec.get("clear",false) else "IN PROGRESS")+"   "+str(rec.get("score",0)),1137,636,17,white,4,Color.TRANSPARENT,181)
	if gamepad:
		pad_legend(["LB / RB","Modes","X","Filter","Y","Surprise","A","Play","B","Title"],685)
	else:
		label("Q / E   MODES      •      F   FILTER      •      R   SURPRISE",640,685,20,ink if tab==0 else white)
	palette(original)

func _record(item: StageConfig) -> String:
	var best: Dictionary = prefs.records.get(prefs.key(item),{})
	if best.is_empty():
		return "NEW"
	return ("TURBO  " if best.get("turbo",0)>1.0 else "")+Words.get_text(best.grade)+"  %.1f%%"%best.accuracy

func _sleeve(i: int,item: StageConfig) -> void:
	var theme: ThemeConfig = item.theme
	if focus==i:
		box(0,4,233,222,29,t.primary)
	box(0,7,218,208,23,ink)
	box(0,0,218,208,23,theme.background,5)
	oval(0,-35,57,57,ink)
	for r: int in [39,44,49]:
		arc(0,-35,r,0,TAU,Color(white,.29),2)
	if item.characters[0].portrait:
		image(item.characters[0].portrait,0,-35,106,106)
	elif item.id=="stage_07":
		oval(0,-34,44,48,t.primary,5)
		oval(0,-34,34,38,white,5)
		for d: int in [-1,1]:
			line_art(Vector2(38*d,-78),Vector2(-26*d,3),9,t.wood)
	else:
		portrait(item,0,-26,(.387 if item.options.get("style")=="sushi" else .445)+.016*pulse,.08*sway)
	box(-78,-74,44,34,14,white,4)
	label("%02d"%(ids[i]+1),-78,-76,20,ink)
	var size: int = 23 if item.title.length()<=16 else 20
	label(item.title,0,36,size,ink,7,white,202)
	box(0,76,200,37,16,white,3)
	label(_record(item),0,74,18,t.leaf,0,Color.TRANSPARENT,177)
	label("BPM",79,-55,13,white,4)
	label(str(int(item.bpm)),79,-76,18,white,5)

func _poster(i: int,item: StageConfig) -> void:
	var original: ThemeConfig = t
	palette(item.theme)
	var id: int = ids[i]+1
	var w: float = 442 if tab==2 else (260 if tab==4 else 212)
	var focus_color: Color = t.accent if focus==i else white
	paint_rect(Rect2(-w*.5+7,-188,w,394),ink)
	paint_rect(Rect2(-w*.5-4,-201,w+8,398),focus_color)
	paint_rect(Rect2(-w*.5+3,-194,w-6,384),t.background)
	paint_rect(Rect2(-w*.5+3,50,w-6,140),ink)
	if focus==i:
		cut([-23,-219,23,-219,0,-190],t.accent,4)
	var cover: Texture2D = item.characters[0].portrait
	move(0,-57+3*sway)
	if cover:
		image(cover,0,0,181,184)
	elif tab==1:
		_geometry(id)
	elif tab==2:
		for j: int in 10:
			paint_line(Vector2(-216,103),Vector2(-204+44*j,-132),t.sky_detail,9)
		move(0,9,.05*sway,.94,.94)
		helmet(item.options.style,pulse)
		back()
	elif tab==4:
		SaberArt.cover(self,item.options.style,beat,pulse)
	elif id==12:
		HeistPrint.spark(self,0,0,93,-.25,white)
		HeistPrint.mask(self,0,0,.87+.03*pulse,ink,white)
	elif id==18:
		oval(0,0,94,94,white)
		dancer(sway,.62)
	elif id==19:
		move(0,23,-.07,.69,.69)
		helmet("chase",pulse)
		back()
	elif id==20:
		oval(0,-18,71,71,white)
		cut([-86,57,84,57,49,82,-56,82],t.primary)
		cut([-74,50,14,-77,14,50],t.leaf)
		for j: int in 9:
			oval(-76+18*j,-67+49*sin(j+beat),4,8,t.primary)
	else:
		box(0,59,196,68,32,t.secondary,5)
		box(0,-17,120,95,21,t.accent,8)
		box(0,-19,96,53,14,white,6)
		for side: int in [-1,1]:
			box(side*23,-19,13,29,7,ink)
	back()
	label("%02d"%id,-w*.5+35,-163,31,white,7)
	label("128—130 BPM" if id==23 else str(roundi(item.bpm))+" BPM",w*.5-63,-161,19,white,6,Color.TRANSPARENT,104)
	var name_text: String = "PRICE" if id==12 else item.title.to_upper()
	label(name_text,0,81,43 if tab==2 else (22 if name_text.length()>13 else 27),white,0,Color.TRANSPARENT,w-19)
	label(item.difficulty(),0,119,20,t.accent)
	ribbon(0,156,w-40,35,focus_color)
	label(_record(item).to_upper(),0,154,19,ink,0,Color.TRANSPARENT,w-56)
	palette(original)

func _geometry(id: int) -> void:
	move(0,0,beat*.11)
	var c: Color = t.primary
	match id:
		8:
			for j: int in 7:
				move(0,0,j*.077)
				var r: float = 88-j*10+pulse*4
				paint_polyline([Vector2(0,-r),Vector2(.93*r,.72*r),Vector2(-.93*r,.72*r),Vector2(0,-r)],c,5,true)
				back()
		9:
			paint_rect(Rect2(-53,-77,106,154),c)
			cut([-53,-77,53,77,-53,77],t.accent)
			cut([0,-43,41,0,0,43,-41,0],ink)
		15:
			for j: int in 3:
				move(j*38-44,0)
				cut([-40,-58,-8,-58,36,0,-8,58,-40,58,5,0],c if j!=1 else t.accent)
				back()
		16:
			for j: int in 6:
				move(0,0,j*.23)
				paint_rect(Rect2(-62,-62,124,124),c if j%2 else white,false,4)
				back()
		17:
			for i: int in 16:
				move(0,0,i*TAU/16)
				cut([-11,61,10,62,0,96],c)
				back()
			oval(0,0,62,62,t.accent)
			oval(-9,0,54,54,ink)
	back()
