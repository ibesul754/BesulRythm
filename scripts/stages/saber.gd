extends StageView

const LANE: Array[float] = [259,505,775,1021]
const ANGLE: Dictionary = {"up":0.0,"down":PI,"left":-PI/2,"right":PI/2}
const POOL: int = 12
const RAYS: int = 12
var center: Vector2
var style: String
var approach: float
var reach: float
var power: float
var clock: float
var freeze: float = -INF
var last_flash: float = -INF
var last_swing: Array[float] = [-INF,-INF]
var blade_angle: Array[float] = [0,0]
var sparks: PackedVector2Array = []
var pops: Array[Dictionary] = []
var slot: int = 0
var lean: float = 0
var lean_at: float = -INF

func setup(stage: StageConfig,roster: Array[StageConfig]) -> void:
	super.setup(stage,roster)
	style = config.options.style
	approach = config.options.approach
	for i: int in RAYS:
		sparks.append(Vector2.from_angle(i*TAU/RAYS+.17))
	for i: int in POOL:
		pops.append({"start":-INF,"at":Vector2.ZERO,"axis":0.0,"hand":0})

func swing(hand: int,dir: String) -> void:
	last_swing[hand] = Conductor.song_time_sec
	blade_angle[hand] = ANGLE.get(dir,-.5 if hand==0 else .5)

func burst(entry: Dictionary) -> void:
	var e: Dictionary = entry.get("event",{})
	if e.is_empty() or entry.grade in ["half","miss"]:
		return
	var now: float = Conductor.song_time_sec
	if e.type=="wall":
		lean = 1 if e.direction=="right" else -1
		lean_at = now
		return
	var dual: bool = e.type=="twin"
	if dual:
		last_flash = now
		freeze = now+t.hitstop_sec
	for i: int in (2 if dual else 1):
		var hand: int = i if dual else int(e.hand)
		var lane: int = i+1 if dual else int(e.lane)
		var part: Dictionary = pops[slot]
		part.hand = hand
		part.start = now
		part.at = Vector2(LANE[lane],508)
		part.axis = ANGLE[(e.left if i==0 else e.right) if dual else e.direction]
		slot = (slot+1)%POOL

func illustrate() -> void:
	if not judge:
		return
	clock = Conductor.song_time_sec
	var chapter: Dictionary = config.options.phases[0]
	for ph: Dictionary in config.options.phases:
		if ph.beat>beat:
			break
		chapter = ph
	power = chapter.energy
	var flash: float = 1-smoothstep(0,.25,clock-last_flash)
	reach = pulse*(.35+power)+flash*.8
	center = Vector2(640+sin(beat*.38)*18+lean*75*(1-smoothstep(0,.45,clock-lean_at)),293-reach*11)
	paint_rect(Rect2(-300,-300,1880,1320),t.background)
	if t.background_texture:
		image(t.background_texture,640,360,1540,880)
	else:
		stamp(style+"_backdrop",Rect2(-155,-105,1590,933),_backdrop)
		_motif()
	if t.midground:
		image(t.midground,640,360,1440,820)
	_track()
	if flash>0:
		move(640,440,-.39)
		paint_rect(Rect2(-1000,-61*flash,2000,122*flash),Color(t.accent,flash*.43))
		back()
	_targets()
	_stream()
	_debris()
	_blades()
	if t.foreground:
		image(t.foreground,640,360,1430,820)
	_hud(chapter.name)
	if judge.cursor==judge.notes.size() and not judge.notes.is_empty() and clock>judge.notes.back().time+.5:
		_coda(beat-judge.notes.back().event.beat)

func _coda(elapsed: float) -> void:
	# Keep the last musical release, including the source's natural tail.
	var k: float = .07+smoothstep(.6,1.7,elapsed)*.93+.06*pulse
	move(640,357,-.067,k,k)
	for i: int in 22:
		var angle: float = TAU*i/22+.16*elapsed
		var point: Vector2 = Vector2.from_angle(angle)
		var rad: float = 214+fposmod(elapsed*94+i*83,386)
		paint_line(point*rad,point*(rad+75+32*pulse),t.primary if i%2 else t.secondary,12)
	ribbon(0,0,682,198,ink)
	ribbon(0,-93,696,14,t.primary)
	ribbon(0,87,696,14,t.secondary)
	var word: String = "FINISH!" if elapsed<3.0 else judge.rank()
	label(word,0,-27,71,white,0,Color.TRANSPARENT,563)
	var grade: String = "%.1f%%"%judge.accuracy() if elapsed>5.0 else Words.get_text("BEST CHAIN")+"   "+str(judge.best)
	label(grade,0,43,32,t.secondary,0,Color.TRANSPARENT,383)
	back()

func _backdrop() -> void:
	match style:
		"verdict":
			cut([-161,-111,865,-111,421,410,-161,642],white)
			for i: int in 18:
				var x: float = 360+i*56
				cut([x,-116,x+24,-116,x-93,69,x-122,69],ink)
			for side: int in [-1,1]:
				move(640,303,0,side,1)
				for i: int in 5:
					var x: int = 194+122*i
					cut([x,-51-i*51,x+91,-88-i*51,x+66,123,x+29,119],ink if side<0 else white)
					paint_line(Vector2(x+5,-40-i*51),Vector2(x+39,105),t.primary,7)
				back()
			cut([-156,286,1438,166,1438,192,-156,359],t.primary)
		"rotor":
			for side: int in [-1,1]:
				move(640,310,0,side,1)
				cut([0,40,372,-36,412,-29,463,-75,506,-55,771,-108,791,150,-11,150],t.leaf)
				for i: int in 2:
					move(504+i*137,-92-i*100,-.18,.85+i*.26,.85+i*.26)
					cut([-9,0,10,0,16,154,-7,272,-32,261,-6,120],ink)
					for n: int in 7:
						move(0,0,-1.98+n*.59)
						cut([0,0,-75,-16,-146,11,-112,-25,-72,-39,-39,-34],ink)
						back()
					back()
				back()
			for i: int in 17:
				paint_rect(Rect2(-165,167+i*12,1610,3),Color(white,.23))
		"street":
			for side: int in [-1,1]:
				move(640,270,0,side,1)
				for i: int in 12:
					var x: float = 46+i*62
					var y: float = -55-19*i-89*cos(i*4.15)
					paint_rect(Rect2(x,y,66,404-y),ink)
					for n: int in 7:
						if (n+i)%3:
							paint_rect(Rect2(x+8,y+13+26*n,31 if n%2 else 12,7),t.leaf if i%3 else t.secondary)
				for i: int in 3:
					var x: float = 219+i*210
					paint_rect(Rect2(x,-138-i*68,12,540),ink)
					cut([x,-137-i*68,x-104,-141-i*68,x-81,-169-i*68,x,-145-i*68],t.secondary)
					cut([x-96,-139-i*68,x-73,-143-i*68,x+14,84,x-193,106],Color(t.secondary,.14))
				back()
		"velvet":
			for side: int in [-1,1]:
				move(640,296,0,side,1)
				for i: int in 8:
					cut([70+i*76,-406,194+i*95,-411,835,157+i*22,712,174+i*43],t.leaf if i%2 else t.sky_detail)
					arc(532,-294,201+i*11,.22,2.83,t.secondary,2)
				back()

func _motif() -> void:
	move(center.x,center.y)
	match style:
		"verdict":
			move(0,0,beat*-.077)
			for i: int in 8:
				move(0,0,i*TAU/8)
				ribbon(0,-201-reach*14,133,14,ink if i%2 else t.primary)
				back()
			back()
			oval(0,0,136,136,white,13)
			arc(0,0,103+9*reach,0,TAU,t.primary,15)
			cut([-122,46,131,-89,88,-37,-127,85],ink)
		"rotor":
			oval(0,0,247+reach*12,247+reach*12,t.accent)
			oval(0,0,215,215,white)
			SaberArt.rotor(self,2.15+reach*.1,beat*.31)
			arc(0,0,175,0,TAU,Color(t.primary,.72),8)
		"street":
			oval(0,-58,151+reach*7,151+reach*7,t.secondary)
			for i: int in 5:
				ribbon(0,-51+i*17,322,2+i,t.primary)
			for i: int in 22:
				var p: Vector2 = Vector2((i*127)%1600-800,fposmod(i*89+beat*139,591)-329)
				paint_line(p,p+Vector2(-10,31),Color(white,.31),2)
		"velvet":
			SaberArt.dial(self,218+10*reach,-beat*.12)
			for i: int in 12:
				var x: float = 271+80*(i%6)
				var y: float = fposmod(i*97+beat*15,438)-312
				move(x if i<6 else -x,y,sin(beat*.5+i)*.45)
				paint_rect(Rect2(-23,-34,46,68),white)
				SaberArt.diamond(self,0,0,22,t.primary if i%2 else ink)
				back()
			SaberArt.diamond(self,0,-39,76,t.secondary)
	back()

func _track() -> void:
	var road: Color = Color(ink,.94)
	cut([-203,848,center.x-97,center.y,center.x+97,center.y,1480,848],road)
	for side: int in [-1,1]:
		var hand_color: Color = t.primary if side<0 else t.secondary
		var tip: Vector2 = center+Vector2(90*side,0)
		var foot: Vector2 = Vector2(640+985*side,831)
		paint_line(tip,foot,hand_color,13)
		paint_line(tip+Vector2(33*side,0),foot+Vector2(127*side,0),hand_color,4)
		for j: int in 7:
			var u: float = pow((j+fposmod(beat,1))/7,2)
			var a: Vector2 = tip.lerp(foot,u)
			paint_line(a,a+Vector2(side*(39+u*144),-13-u*87),hand_color,3+u*14)
	for i: int in 5:
		paint_line(center,Vector2(640+(i-2)*433,852),Color(white,.22),2)
	for j: int in 6:
		var q: float = pow((j+fposmod(beat,1))/6,2)
		var p: Vector2 = center.lerp(Vector2(640,898),q)
		paint_line(p-Vector2(92+q*989,0),p+Vector2(92+q*989,0),Color(white,.25),1+3*q)
	for i: int in 18:
		var u: float = pow(fposmod(i*.618+beat*.155,1),2)
		var ray: Vector2 = Vector2.from_angle(i*2.4)*Vector2(967,598)
		var pos: Vector2 = center+ray*u
		paint_line(pos,pos+ray*u*.14,Color(t.accent,.47),1.2+3*u)

func _targets() -> void:
	for i: int in 4:
		var c: Color = t.primary if i<2 else t.secondary
		move(LANE[i],508,0,1+reach*.026,1+reach*.026)
		for d: int in [-1,1]:
			for y: int in [-1,1]:
				paint_polyline([Vector2(d*50,y*82),Vector2(d*82,y*82),Vector2(d*82,y*50)],ink,14)
				paint_polyline([Vector2(d*50,y*82),Vector2(d*82,y*82),Vector2(d*82,y*50)],c,7)
		back()

func _stream() -> void:
	var end: int = judge.cursor
	while end<judge.notes.size() and judge.notes[end].event.beat-beat<approach:
		end += 1
	for i: int in range(end-1,judge.cursor-1,-1):
		var n: Dictionary = judge.notes[i]
		if n.done:
			continue
		var e: Dictionary = n.event
		var eta: float = e.beat-beat
		var u: float = clampf(1-eta/approach,0,1.12)
		var z: float = pow(u,2.28)
		var scale_block: float = .24+.76*z
		if e.type=="wall":
			var side: int = -1 if e.direction=="right" else 1
			move(center.x+side*(129+275*z),center.y+101*z,side*-.04,scale_block,scale_block)
			ribbon(0,0,348,382,t.accent)
			ribbon(0,0,329,361,ink)
			for j: int in 6:
				ribbon(0,-155+j*61,308,19,t.primary)
			box(0,0,266,114,8,ink,4)
			_arrow(e.direction,white,1.37)
			label("DODGE",0,85,31,white,6)
			back()
		elif e.type=="twin":
			var gap: float = 50+85*z
			var y: float = center.y+(508-center.y)*z
			paint_line(Vector2(center.x-gap,y),Vector2(center.x+gap,y),t.accent,14*scale_block)
			for k: int in 2:
				_block(_pos(k+1,z),scale_block,k,e.left if k==0 else e.right,true)
		else:
			var at: Vector2 = _pos(int(e.lane),z)
			var hand: int = int(e.hand)
			if e.type=="arc_end":
				var line: PackedVector2Array = []
				var tail_z: float = pow(clampf(1-(eta-e.duration)/approach,0,1),2.28)
				for k: int in 13:
					var f0: float = k/12.0
					line.append(at.lerp(_pos(int(e.lane),tail_z),f0)+Vector2((-1 if hand==0 else 1)*79*sin(PI*f0),0))
				paint_polyline(line,t.secondary if hand else t.primary,22*scale_block)
				paint_polyline(line,white,5*scale_block)
			_block(at,scale_block,hand,e.direction,false)

func _pos(lane: int,z: float) -> Vector2:
	return center.lerp(Vector2(LANE[lane],508),z)+Vector2((lane-1.5)*37*(1-z),-57*(1-z))

func _block(p: Vector2,k: float,hand: int,dir: String,twin: bool) -> void:
	var side: int = 1 if hand else -1
	var c: Color = t.secondary if hand else t.primary
	var fg: Color = ink if c.get_luminance()>.48 or style=="rotor" else white
	move(p.x,p.y,side*.048,k,k)
	var override: Texture2D = config.characters[hand].pose("idle")
	if override:
		image(override,0,0,149,149)
	else:
		move(0,0,0,side,1)
		cut([-86,-69,34,-77,67,-42,67,61,-64,61,-86,24],t.leaf,7)
		cut([-67,-66,47,-66,67,-46,67,66,-47,66,-67,46],c,9)
		paint_line(Vector2(-54,-52),Vector2(38,-52),Color(white,.67),5)
		paint_line(Vector2(-43,53),Vector2(53,53),Color(ink,.37),6)
		if twin:
			paint_rect(Rect2(-73,-73,146,146),t.accent,false,6)
		back()
	_arrow(dir,fg,1)
	back()

func _arrow(dir: String,fg: Color,k: float) -> void:
	move(0,0,ANGLE[dir],k,k)
	cut([-39,-6,0,-42,39,-6,27,9,11,-6,11,36,-11,36,-11,-6,-27,9],fg)
	back()

func _debris() -> void:
	for part: Dictionary in pops:
		var age_sec: float = maxf(0,clock-part.start)
		if age_sec>.39:
			continue
		var u: float = clampf((age_sec-maxf(0,freeze-part.start))/.32,0,1)
		var c: Color = t.primary if part.hand==0 else t.secondary
		var pos: Vector2 = part.at
		move(pos.x,pos.y,part.axis)
		for side: int in [-1,1]:
			move(side*(9+u*124),-142*u+203*u*u,side*u*.73,side*(1-.96*u),1-.96*u)
			cut([0,-62,53,-62,63,-52,63,44,47,62,0,62],c,5)
			paint_line(Vector2(0,-59),Vector2(0,59),white,11)
			back()
		for i: int in RAYS:
			var s: Vector2 = sparks[i]
			paint_line(s*(16+u*138),s*(79+u*178),Color(white if i%2 else t.accent,1-u),maxf(1,9-8*u))
		back()

func _blades() -> void:
	for hand: int in 2:
		var side: int = -1 if hand==0 else 1
		var c: Color = t.primary if hand==0 else t.secondary
		var age_sec: float = maxf(0,clock-last_swing[hand])
		move(640+side*573,766,side*(-.51+.067*sway))
		cut([-12,-4,-9,-134,0,-177,10,-131,14,-3],c,6)
		paint_line(Vector2(0,-6),Vector2(0,-137),white,5)
		back()
		if age_sec<.18:
			var u: float = age_sec/.18
			move(640+side*247,508,blade_angle[hand]+.32*(u-.5))
			arc(-322,0,335,-.83,.82,Color(c,1-u),37*(1-u))
			arc(-322,0,335,-.83,.82,Color(white,1-u),12*(1-u))
			back()

func _hud(name_text: String) -> void:
	ribbon(288,54,468,65,ink)
	label(config.title,286,50,33,white,0,Color.TRANSPARENT,417)
	ribbon(1004,54,250,65,ink)
	label("%03d  COMBO"%combo,1002,52,30,white)
	ribbon(696,53,284,45,ink)
	label(name_text,696,53,24,white,0,Color.TRANSPARENT,245)
	var age_sec: float = clock-last_flash
	if age_sec<.43 or age<.25:
		var word: String = ["BREAK!","BLAST!","FLASH!","JACKPOT!"][["verdict","rotor","street","velvet"].find(style)] if age_sec<.43 else ("MISS!" if result in ["half","miss"] else ("SLICK!" if result!="perfect" else "PERFECT!"))
		move(640,176-32*age,-.105)
		label(word,0,0,62,white,12)
		back()
	var l: String = "D-PAD" if gamepad else "W A S D"
	var r: String = "Y  A  X  B" if gamepad else "ARROWS"
	if Words.touch and not gamepad:
		l = "SWIPE LEFT SIDE"
		r = "SWIPE RIGHT SIDE"
	for side: int in [-1,1]:
		ribbon(640+side*353,662,290,53,ink)
		label(l if side<0 else r,640+side*353,660,24,t.primary if side<0 else t.secondary,0,Color.TRANSPARENT,241)
	label("LT + RT   CLASH" if gamepad else ("SWIPE BOTH" if Words.touch else "Z + X   CLASH"),640,661,24,white,7)
