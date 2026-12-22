class_name StageSelect
extends ParadeCast

var roster: Array[StageConfig] = []
var prefs: Preferences
var choosing: bool
var choices: Array[PaperMenu.Choice]
var tab: int = 0
var ids: Array[int] = []
var intro: float = 1.0
var focus: int
var beat: float

func _draw() -> void:
	beat = Conductor.song_beat
	pulse = pow(1-Conductor.beat_phase,3)*t.beat_pulse
	sway = sin(beat*PI)*t.beat_pulse
	draw_rect(Rect2(0,0,1280,720),t.background)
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
		for i: int in 2:
			var word: String = "BEAT" if i==0 else "PARADE!"
			move(0,i*122-70)
			var fs: int = 164 if i==0 else 153
			label(word,0,10,fs,ink,39,white)
			label(word,0,-6,fs,ink,38,white)
			label(word,0,10,fs,ink,24)
			label(word,0,0,fs,t.wood_shadow,20)
			label(word,0,-7,fs,t.primary if i==0 else t.accent,10)
			back()
	back()
	draw_rect(Rect2(0,495,1280,233),t.secondary)
	draw_rect(Rect2(0,495,1280,7),ink)
	for i: int in 26:
		draw_rect(Rect2(i*50,554,50,23),t.leaf if i%2 else white)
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
	var base: ThemeConfig = t
	if tab!=0 and not ids.is_empty():
		palette(roster[ids[0]].theme)
		draw_rect(Rect2(0,0,1280,720),t.background)
		if tab==1:
			for i: int in 29:
				draw_line(Vector2(i*46,0),Vector2(i*46,720),t.leaf,1)
				draw_line(Vector2(0,i*46),Vector2(1280,i*46),t.leaf,1)
			poly([Vector2(0,431),Vector2(0,619),Vector2(1280,274),Vector2(1280,86)],t.primary)
		else:
			for i: int in 110:
				var p: Vector2 = Vector2.from_angle(i*.93+beat*.022)
				draw_line(Vector2(640,370)+p*320,Vector2(640,370)+p*945,Color(ink,.11),1+i%3,true)
	for j: int in 3:
		var button: PaperMenu.Choice = choices[ids.size()+j]
		var active: bool = j==tab
		var bg: Color = t.primary if active else (t.leaf if tab==1 else white)
		var fg: Color = white if active or tab==1 else ink
		move(button.center.x,button.center.y-3*pulse*int(active),0,button.zoom,button.zoom)
		if tab==1:
			poly([Vector2(-146,-30),Vector2(159,-30),Vector2(146,30),Vector2(-159,30)],bg)
		elif tab==2:
			for k: int in 9:
				stroke(Vector2(-138+sin(k*39)*10,k*6-24),Vector2(135+sin(k*91)*14,k*6-23),9,bg)
		else:
			box(0,5,308,62,32,ink)
			box(0,0,308,62,32,bg,5)
		label(["CALL & RESPONSE","DODGE & PULSE","TAP & FLOW"][j],0,-2,[27,28,23][tab],fg)
		back()
	for i: int in ids.size():
		var choice: PaperMenu.Choice = choices[i]
		var item: StageConfig = roster[ids[i]]
		var k: float = choice.zoom
		var enter: float = pow(1-intro,3)*(40+i*9)
		move(choice.center.x,choice.center.y+enter,0,k,k)
		if tab==0:
			_sleeve(i,item)
		else:
			_poster(i,item)
		back()
	label("1    2    3     /     Switch modes with Q or E",640,690,20,white if tab==1 else ink)
	palette(base)

func _record(item: StageConfig) -> String:
	var best: Dictionary = prefs.records.get(item.id,{})
	return "%s    %.1f%%"%[best.grade,best.accuracy] if not best.is_empty() else "NEW"

func _sleeve(i: int,item: StageConfig) -> void:
	var theme: ThemeConfig = item.theme
	var vault: bool = item.mode=="vault"
	if focus==i:
		box(0,4,295,261,33,t.primary)
	box(0,7,280,244,30,ink)
	box(0,0,280,244,30,theme.background,5)
	oval(0,-41,68,68,ink)
	for r: int in [45,52,59]:
		arc(0,-41,r,0,TAU,Color(white,.29),2)
	if item.characters[0].portrait:
		image(item.characters[0].portrait,0,-41,121,121)
	elif vault:
		for j: int in 30:
			var d: Vector2 = Vector2.from_angle(beat*.25+j*TAU/30)
			draw_line(Vector2(0,-42)+d*43,Vector2(0,-42)+d*62,theme.accent,3)
		star(0,-44,27,theme.accent)
	elif item.mode=="drums":
		oval(0,-40,51,56,t.primary,5)
		oval(0,-40,39,44,white,5)
		for d: int in [-1,1]:
			line_art(Vector2(44*d,-91),Vector2(-29*d,-3),11,t.wood)
	else:
		portrait(item,0,-33,.54+.02*pulse,.08*sway)
	if vault:
		box(0,11,194,30,4,theme.accent,3)
		label("CUSTOM TRACK",0,10,20,ink)
	box(-96,-87,58,39,19,white,4)
	label("%02d"%(ids[i]+1),-96,-89,24,ink)
	label(item.title,0,43,28,ink,9,white)
	box(0,88,251,41,19,white,4)
	label(item.mood if not vault else "Hard",-64,86,17,ink)
	label(_record(item),64,86,15,t.leaf)
	label("BPM",99,-66,14,white,4)
	label(str(int(item.bpm)),99,-89,22,white,6)

func _poster(i: int,item: StageConfig) -> void:
	var c: Color = t.accent if i==0 else t.primary
	var cover: Texture2D = item.characters[0].portrait
	if tab==1:
		draw_rect(Rect2(-268,-234,536,468),c if focus==i else white)
		draw_rect(Rect2(-260,-226,520,452),ink)
		move(0,-47,beat*.057*(-1 if i else 1))
		if cover:
			image(cover,0,0,288,288)
		elif i==0:
			for j: int in 8:
				move(0,0,j*.077)
				var r: float = 145-j*13+pulse*5
				draw_polyline([Vector2(0,-r),Vector2(.96*r,.74*r),Vector2(-.96*r,.74*r),Vector2(0,-r)],c,9,true)
				back()
		else:
			for j: int in 8:
				move(0,0,-.39)
				draw_rect(Rect2(-134+j*19,-130,10,250),t.sky_detail)
				back()
			draw_rect(Rect2(-67,-132,134,264),c)
			poly([Vector2(-67,-132),Vector2(67,132),Vector2(-67,132)],t.wood_shadow)
			poly([Vector2(-87,0),Vector2(0,-73),Vector2(87,0),Vector2(0,73)],ink)
			oval(0,0,27,27,t.accent)
		back()
		label("0%d"%(ids[i]+1),-196,-164,74,white)
		label(item.title.to_upper(),0,108,55,c)
		draw_rect(Rect2(-236,155,472,52),c)
		label("%d BPM    /    %s    /    %s"%[item.bpm,item.mood.to_upper(),_record(item)],0,180,22,ink)
	else:
		move(0,0,(-.017 if i==0 else .019)+.007*sway)
		draw_rect(Rect2(-251,-222,520,467),Color(ink,.3))
		draw_rect(Rect2(-262,-233,520,465),white)
		draw_rect(Rect2(-250,-221,496,441),t.primary if focus==i else ink,false,4)
		oval(44,-88,87,87,t.primary)
		for j: int in 76:
			var d: Vector2 = Vector2.from_angle(j*.082+beat*.18)
			var p: Vector2 = Vector2(-13,-59)+d*(116+sin(j*49)*4)
			draw_line(p,p+d.orthogonal()*14,ink,5+17*absf(sin(j*.044)),true)
			if j%5==0:
				oval(p.x+18,p.y+15,4,5,ink)
		if cover:
			image(cover,-13,-59,208,208)
		for j: int in (0 if cover else 3):
			move(-49+j*61,-66+39*sin(j*4)+7*sway,-.52)
			if i==0:
				oval(0,0,16,35,t.secondary)
				poly([Vector2(0,22),Vector2(-23,59),Vector2(20,49)],t.secondary)
				oval(4,-17,4,4,white)
			else:
				poly([Vector2(-61,-20),Vector2(0,6),Vector2(51,-37),Vector2(10,31)],ink)
				poly([Vector2(-11,7),Vector2(0,6),Vector2(51,-37)],white)
			back()
		draw_rect(Rect2(-225,-198,67,64),t.primary)
		label(str(ids[i]+1),-193,-173,34,white)
		label(item.title,0,98,38,ink)
		label("%d BPM    ·    %s    ·    %s"%[item.bpm,item.mood,_record(item)],0,175,21,t.primary)
		back()
