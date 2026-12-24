class_name HeistPrint
extends RefCounted

# Reusable die cuts. Every contour is in local coordinates and uses the active palette.
static func cut(p: Paper,coords: PackedFloat32Array,color: Color) -> void:
	var points: PackedVector2Array = []
	for i: int in range(0,coords.size(),2):
		points.append(Vector2(coords[i],coords[i+1]))
	p.poly(points,color)

static func strip(p: Paper,w: float,h: float,c: Color,lean: float=.16) -> void:
	var a: float = w*.5
	var b: float = h*.5
	var r: float = lean*b
	cut(p,[-a+r,-b,a+r,-b,a-r,b,-a-r,b],c)

static func tape(p: Paper,x: float,y: float,w: float,h: float,angle: float,bg: Color,fg: Color,words: String,size: int) -> void:
	p.move(x,y,angle)
	p.move(6,7)
	strip(p,w+8,h+7,p.ink)
	p.back()
	strip(p,w+6,h+6,p.white if bg==p.ink else p.ink)
	strip(p,w,h,bg)
	p.label(words,0,-3,size,fg,0,Color.TRANSPARENT,w-20)
	p.back()

static func spark(p: Paper,x: float,y: float,r: float,rot: float,c: Color) -> void:
	p.move(x,y,rot,r,r)
	cut(p,[.13,-1.14,.34,-.34,1.13,-.34,.46,.14,.68,.97,-.03,.5,-.93,.96,-.47,.14,-1.03,-.43,-.25,-.35],c)
	p.back()

static func chevrons(p: Paper,x: float,y: float,k: float,c: Color) -> void:
	p.move(x,y,0,k,k)
	for i: int in 2:
		p.move(-15+i*31,0)
		cut(p,[19,-32,-4,-32,-25,1,-4,32,19,32,-2,1],c)
		p.back()
	p.back()

static func bolt(p: Paper,x: float,y: float,k: float,c: Color) -> void:
	p.move(x,y,0,k,k)
	cut(p,[8,-36,35,-36,0,-4,22,-4,-28,39,-9,7,-33,7],c)
	p.back()

static func mask(p: Paper,x: float,y: float,k: float,c: Color,eyes: Color) -> void:
	p.move(x,y,-.08,k,k)
	cut(p,[-99,-48,-21,-23,0,-6,21,-23,99,-48,72,-7,89,-14,53,26,20,20,0,44,-20,20,-53,26,-89,-14,-72,-7],c)
	for sign_x: int in [-1,1]:
		p.move(0,0,0,sign_x,1)
		cut(p,[13,9,64,-18,48,8,32,12],eyes)
		p.back()
	p.back()

static func sleeve(p: Paper,item: StageConfig,active: bool,sway: float,pulse: float,record: String) -> void:
	var saved: ThemeConfig = p.t
	p.palette(item.theme)
	p.move(0,1,-.036+.011*sway)
	p.move(6,8)
	strip(p,275,239,p.ink,.035)
	p.back()
	if active:
		strip(p,296,260,p.t.primary,.035)
	strip(p,280,244,p.ink,.035)
	strip(p,268,233,p.white,.035)
	strip(p,260,225,p.t.primary,.035)
	for j: int in 12:
		for i: int in 6:
			p.paint_circle(Vector2(-112+j*10,-75+i*13),1.4+i*.42,p.ink)
	cut(p,[-130,40,131,-81,129,-28,-130,76],p.ink)
	spark(p,0,-42,68,-.25,p.white)
	if item.characters[0].portrait:
		p.image(item.characters[0].portrait,0,-44,173,113)
	else:
		mask(p,0,-40,.85+.03*pulse,p.ink,p.white)
	tape(p,-94,-88,47,34,-.1,p.white,p.ink,"12",24)
	p.label("%d BPM"%roundi(item.bpm),91,-91,18,p.white,5)
	tape(p,36,5,139,27,-.14,p.white,p.ink,"CUSTOM TRACK",18)
	tape(p,-3,49,240,52,-.094,p.ink,p.white,item.title,37)
	p.label("HARD    /    "+record.to_upper(),0,93,17,p.white,5)
	p.back()
	p.palette(saved)
