extends StageView

const Print = preload("res://scripts/art/heist_print.gd")
const STRIKE: Vector2 = Vector2(231,471)
const ANGLE: float = -.133
var kick: float
var chapter: Dictionary
var speed: float
var art_beat: float
var charge: float
var flare: Color
var slam: bool
var red: Color
var dots: PackedVector2Array = []

func setup(stage: StageConfig, roster: Array[StageConfig]) -> void:
	super.setup(stage,roster)
	speed = 1100.0/stage.options.approach
	red = t.primary
	for j: int in 15:
		for i: int in 23:
			dots.append(Vector2(i*14+(j%2)*7,j*14))

func illustrate() -> void:
	if not judge or not pads:
		return
	slam = last_event.get("type")=="chord" and result in ["good","perfect"]
	flare = t.accent if judge.fever and slam else white
	# Freeze the print on impact. The audio clock, runway and input stay live.
	art_beat = beat
	if slam and age==0:
		art_beat = last_event.beat
	kick = 0
	for b: float in config.options.get("kick_beats",[]):
		if b>art_beat:
			break
		kick = 1-smoothstep(0,.32,art_beat-b)
	chapter = config.options.phases[0]
	for section: Dictionary in config.options.phases:
		if beat>=section.beat:
			chapter = section
	charge = 0
	if not judge.held.is_empty():
		charge = clampf(1-(judge.held.event.beat-beat)/judge.held.event.duration,0,1)
	_backdrop()
	paint_rect(Rect2(0,576,1280,144),ink)
	Print.cut(self,[0,561,1280,427,1280,580,0,656],ink)
	_runway()
	_hud()
	_controls()
	if t.foreground:
		image(t.foreground,640,360,1280,720)

func _backdrop() -> void:
	var force: float = (kick*(.46+chapter.energy*.54)+hit*.48)*t.beat_pulse
	var dark: bool = judge.fever and fposmod(art_beat+.5,2)<.65
	paint_rect(Rect2(-156,-108,1592,936),ink)
	if t.background_texture:
		image(t.background_texture,640,360,1280,720)
	else:
		var rise: float = (68 if judge.fever else 24)*force
		Print.cut(self,[0,0,1280,0,1280,282,802,393,0,530],ink if dark else red)
		Print.cut(self,[0,162-rise,623,0,803,0,0,351+rise],red if dark else white)
		Print.cut(self,[0,323,394,238,0,387],ink)
		Print.cut(self,[633,0,940,0,384,396,289,411],white)
		Print.cut(self,[0,391,1087,48-rise,1074,139,0,544],red)
		Print.cut(self,[774,0,812,0,591,218],ink)
		Print.cut(self,[700,326,1280,39,1280,158],ink)
		Print.cut(self,[1008,343,1280,201,1280,317],white)
		move(-98,24,-.29)
		stamp("vault_left",Rect2(-9,-9,327,215),_dots.bind(false,ink))
		back()
		move(1091,178,-.29)
		stamp("vault_right"+str(dark),Rect2(-9,-9,327,215),_dots.bind(true,red if dark else ink))
		back()
		for i: int in (28 if judge.fever else 13):
			var v: Vector2 = Vector2.from_angle(i*.38-.6)
			var pos: Vector2 = Vector2(514,207)+v*(334+fposmod(i*85-art_beat*105,507))
			var w: float = (1+i%4)*(2 if judge.fever else 1)
			poly([pos,pos+v*(127+rise+i%4*47),pos+v.orthogonal()*w],ink if i%3 else white)
	if t.midground:
		image(t.midground,640,360,1280,720)
	else:
		_safe(force)
	var jolt: float = (force*3+hit*(11 if slam else 3))*t.camera_shake
	move(15-jolt,19+jolt*.5,-.036-.006*force,1.05,1.05)
	if not override_actor(0,pose,Vector2(287,231),Vector2(607,490)):
		RookPrint.thief(self,sway,hit+charge*.47,miss,fposmod(art_beat,6)>.0 and fposmod(art_beat,6)<.105)
	back()
	move(646+hit*38,235+sway*7-hit*28+charge*31,-.24+.044*sway+hit*.25-charge*.17)
	if not override_actor(1,pose,Vector2(0,44),Vector2(195,356)):
		RookPrint.hand(self,sway,hit,red)
	back()
	if judge.fever or beat>final_beat:
		for i: int in 18:
			var x: float = fposmod(188*i-art_beat*117,1340)
			var y: float = 22+fposmod(i*127+art_beat*44,321)
			if x<235 or (x>721 and x<884) or x>1165:
				Print.spark(self,x,y,7+i%4*3+force*3,art_beat*.21+i,white if i%4 else ink)
	if slam and age<.23:
		var a: float = 1-age/.23
		var y: float = 550-age*1550
		Print.cut(self,[0,y-38*a,1280,y-391,1280,y-342+58*a,0,y+39*a],red)
		Print.cut(self,[0,y,1280,y-384,1280,y-350,0,y+19*a],flare)
		Print.cut(self,[0,y+60,1051,y-229,328,y-17],white)

func _safe(force: float) -> void:
	move(627,200,art_beat*.123+charge*1.2,1+force*.042,1+force*.042)
	if prop("dial",0,0,503,503):
		back()
		return
	var gear: PackedVector2Array = []
	for i: int in 72:
		gear.append(Vector2.from_angle(i*TAU/72)*(228 if i%3==0 else 205))
	poly(gear,ink)
	for i: int in 60:
		var v: Vector2 = Vector2.from_angle(i*TAU/60)
		paint_line(v*(164 if i%5==0 else 182),v*197,red if i%5 else white,5 if i%5 else 9,true)
	paint_arc(Vector2.ZERO,155,0,TAU,112,red,8,true)
	for i: int in 6:
		move(0,0,TAU*i/6-art_beat*.235)
		Print.cut(self,[0,-144,122,-69,52,-66,0,-42,-40,-51],red)
		back()
	if charge>0:
		paint_arc(Vector2.ZERO,160,-PI*.5,-PI*.5+TAU*charge,96,white,19,true)
	back()

func _runway() -> void:
	move(STRIKE.x,STRIKE.y,ANGLE)
	paint_rect(Rect2(-300,-83,1520,180),ink)
	paint_rect(Rect2(-300,-79,1520,159),white)
	paint_rect(Rect2(-300,-72,1520,143),ink)
	paint_rect(Rect2(-300,71,1520,6),red)
	for i: int in 14:
		var x: float = fposmod(i*108-39*beat,1480)-284
		Print.cut(self,[x,82,x+69,82,x+53,94,x-16,94],red if i%3==0 else white)
	for n: int in range(floori(beat+.5),floori(beat+.5)+5):
		var x: float = (n-.5-beat)*speed
		paint_line(Vector2(x,49),Vector2(x,67),white,4)
		paint_line(Vector2(x,-49),Vector2(x,-67),white,4)
		paint_line(Vector2(x+speed*.5,56),Vector2(x+speed*.5,67),red,4)
	for j: int in 6:
		var x: int = -305+38*j
		Print.cut(self,[x,-28,x+21,-28,x+41,0,x+21,28,x,28,x+22,0],red)
	# A rigid receptor. Art punch and hitstop never move this origin.
	var k: float = 1+.086*hit
	move(0,0,0,k,k)
	Print.cut(self,[-76,-53,-33,-91,63,-91,78,-51,73,57,38,89,-64,89,-76,54],red)
	Print.strip(self,121,141,white)
	Print.strip(self,104,124,ink)
	Print.spark(self,0,0,42,.13,white)
	Print.spark(self,0,0,33,.13,ink)
	Print.cut(self,[-20,-101,26,-101,0,-77],white)
	Print.cut(self,[-24,101,19,101,0,78],white)
	back()
	for index: int in range(maxi(judge.cursor-1,0),judge.notes.size()):
		var note: Dictionary = judge.notes[index]
		var e: Dictionary = note.event
		var x: float = (e.beat-beat)*speed
		if x>1190:
			break
		if e.type=="hold_start" and not note.release.done:
			var tail: float = (e.until-beat)*speed
			_ribbon(maxf(x,0),tail,not judge.held.is_empty() and judge.held==note.release)
		if not note.done and x>=-90:
			_note(e,x)
	if age<t.feedback_sec and result!="miss":
		var u: float = age/t.feedback_sec
		for i: int in (23 if slam else 12):
			var d: Vector2 = Vector2.from_angle(i*2.4)
			var pos: Vector2 = d*(51+sqrt(u)*(66+19*(i%4))*(1.6 if slam else 1))
			var r: float = (1-u)*(19 if slam else 13)
			if r<.6:
				continue
			var tang: Vector2 = d.orthogonal()
			poly([pos+d*r*1.9,pos+tang*r*.49,pos-d*r,pos-tang*r*.49],flare if i%3 else red)
	back()
	if age<t.feedback_sec and result!="":
		var call: String = {"perfect":"STEAL!","good":"SLICK!","early":"EARLY","late":"LATE","half":"HALF!","miss":"MISS!"}.get(result,"")
		if slam and result=="perfect":
			call = "ALL-OUT!"
		if t.feedback.get(result):
			image(t.feedback[result],209,345,273,88)
		else:
			var pop: float = 1+.18*hit
			move(176,344-50*age,-.13,pop,pop)
			Print.tape(self,0,0,239 if slam else 195,67,-.044,red if result!="miss" else ink,flare,call,48)
			back()

func _ribbon(x: float,tail: float,active: bool) -> void:
	if tail-x<.6:
		return
	paint_rect(Rect2(x,-28,tail-x,56),white)
	paint_rect(Rect2(x,-22,tail-x,44),red)
	for j: int in floori((tail-x)/40):
		var at: float = tail-j*40
		Print.cut(self,[at-36,-21,at-11,-21,at-25,21,at-39,21],ink if not active else white)

func _note(e: Dictionary,x: float) -> void:
	move(x,0)
	var kind: String = e.get("gesture",e.type)
	if prop(kind,0,0,92,92):
		back()
		return
	match kind:
		"hold_start","hold_end":
			Print.strip(self,85,88,white)
			Print.strip(self,73,76,red if kind=="hold_start" else ink)
			if kind=="hold_start":
				Print.bolt(self,0,0,.86,white)
			else:
				Print.cut(self,[-25,9,0,-22,25,9,25,24,0,-3,-25,24],white)
		"double":
			Print.chevrons(self,1,0,1.44,red)
			Print.chevrons(self,0,0,1.09,white)
			if e.part==0:
				paint_line(Vector2(63,0),Vector2(e.get("spacing",.5)*speed-62,0),red,7)
		"chord":
			Print.strip(self,112,163,white,.24)
			Print.strip(self,99,154,red,.24)
			Print.cut(self,[-81,36,-27,-48,-29,-23,84,-54,38,39,35,12],ink)
			label("LT+RT" if gamepad else "Z+X",0,-5,34 if gamepad else 43,white,6)
		_:
			Print.spark(self,0,0,45,.14,white)
			Print.spark(self,0,0,35,.14,red)
	back()

func _hud() -> void:
	Print.tape(self,187,62,317,67,-.093,ink,white,config.title,45)
	Print.tape(self,156,126,209,38,-.093,white,ink,chapter.name,24)
	# Counter on its own torn paper panel.
	move(995,171,-.104)
	Print.cut(self,[-185,-61,149,-79,126,-60,190,-60,156,32,-163,58,-122,30,-204,32],ink)
	Print.cut(self,[-160,-66,174,-76,154,-51,135,-54,-109,-47],white)
	label("%03d"%combo,-53,-10,95,white,5)
	label("COMBO",76,2,34,white)
	Print.tape(self,14,67,245,41,-.038,red,white,"ALL-OUT   x2" if judge.fever else "CLEAN  %02d / %02d"%[judge.clean_chain,judge.fever_threshold],27)
	back()
	for i: int in 31:
		var x: float = 482+30*i
		var y: float = 583-x*.051
		Print.cut(self,[x,y,x+14,y-1,x+2,y+24,x-12,y+25],red)
	move(234,635,-.075)
	label("TAKE",-139,-11,31,white)
	label("%06d"%judge.haul,37,-22,61,t.accent if judge.fever and slam and hit>0 else white)
	for i: int in 20:
		move(-174+i*18.5,29)
		Print.strip(self,15,13,red if i<float(judge.clean_chain)*20/judge.fever_threshold else white)
		back()
	back()
	var hint: String = "Z / X    TAP      SPACE    HOLD      Z + X    SLAM"
	if not judge.held.is_empty():
		hint = "RELEASE AT THE ARROW"
	elif upcoming()=="chord":
		hint = "SLAM     Z + X    /    TAP + DOUBLE"
	elif upcoming()=="double":
		hint = "FLIP     /     TAP DOUBLE TWICE"
	elif upcoming()=="hold_start":
		hint = "HOLD     /     LIFT AT THE ARROW"
	elif beat>final_beat+.28:
		hint = "GETAWAY COMPLETE"
	elif judge.fever:
		hint = "ALL-OUT FEVER    /    DOUBLE TAKE"
	if gamepad:
		if not judge.held.is_empty():
			hint = "LIFT RT AT THE ARROW"
		elif upcoming()=="chord":
			hint = "SLAM     LT + RT    /    LB + RB"
		elif upcoming()=="double":
			hint = "DOUBLE     X   X    /    RB   RB"
		elif upcoming()=="hold_start":
			hint = "HOLD RT     /     LIFT AT THE ARROW"
		elif beat<=final_beat+.28:
			hint = "A    TAP        RT    HOLD        X    DOUBLE"
	Print.tape(self,944,500,514,37,-.127,white,ink,hint,22)
	paint_rect(Rect2(0,713,1280*clampf(beat/final_beat,0,1),7),red)

func upcoming() -> String:
	for note: Dictionary in judge.notes:
		if not note.done:
			return note.event.get("gesture",note.event.type)
	return ""

func _controls() -> void:
	if gamepad:
		Print.tape(self,889,616,618,65,-.074,ink,white,"LT + RT     SLAM          Y     SOUND",36)
		return
	for i: int in 3:
		var pos: Vector2 = HeistControls.CENTERS[i]
		var down: float = pads.pressure(i,Conductor.song_time_sec)
		var active: bool = i==1 and hold
		var index: String = HeistControls.PADS[i]
		move(pos.x,pos.y+5*down,HeistControls.ANGLE,1+.024*down,1-.123*down)
		if t.buttons.get(index):
			image(t.buttons[index],0,0,224,122)
			back()
			continue
		move(8,10)
		Print.strip(self,226,122,red)
		back()
		Print.strip(self,232,127,ink)
		Print.strip(self,220,115,white)
		Print.strip(self,209,103,ink)
		var fill: Color = red if down>.2 or i==1 else white
		var fg: Color = white if fill==red else ink
		Print.strip(self,199,94,fill)
		if active and charge>.004:
			var w: float = 197*charge
			Print.cut(self,[-91,-46,-91+w,-46,-106+w,46,-106,46],ink)
		match i:
			0: Print.spark(self,-60,0,25,.05,fg)
			1: Print.bolt(self,-60,0,.73,fg)
			2: Print.chevrons(self,-61,0,.68,fg)
		label(index.to_upper(),24,-3,37 if i!=2 else 32,fg)
		back()

func _dots(reverse: bool,c: Color) -> void:
	for j: int in dots.size():
		paint_circle(dots[j],1+(j%23)*.23 if reverse else maxf(.6,5-(j%23)*.19),c)
