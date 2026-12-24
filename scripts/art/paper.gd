class_name Paper
extends PaperSurface

var t: ThemeConfig
var f: Font
var ink: Color
var white: Color
var _stack: Array[Transform2D] = [Transform2D.IDENTITY]

func palette(theme: ThemeConfig) -> void:
	t = theme
	f = t.font if t.font else ThemeDB.fallback_font
	ink = t.ink
	white = t.paper

func move(x: float, y: float, angle: float = 0, sx: float = 1, sy: float = 1) -> void:
	var local: Transform2D = Transform2D(angle, Vector2(sx,sy), 0, Vector2(x,y))
	_stack.append(_stack.back() * local)
	paint_transform(_stack.back())

func back() -> void:
	_stack.pop_back()
	paint_transform(_stack.back())

func poly(points: PackedVector2Array, color: Color, edge: float = 0) -> void:
	if canvas:
		path_command(6,points,color,edge,ink)
		return
	draw_colored_polygon(points, color)
	if edge > 0:
		var path: PackedVector2Array = points.duplicate()
		path.append(path[0])
		paint_polyline(path, ink, edge, true)

func oval(x: float, y: float, rx: float, ry: float, color: Color, edge: float = 0) -> void:
	if canvas:
		command(7,color,[x,y,rx,ry,edge,ink.to_rgba32()>>8])
		return
	move(x,y,0,1,ry/rx)
	paint_circle(Vector2.ZERO,rx,color,true,-1,true)
	if edge > 0:
		paint_circle(Vector2.ZERO,rx,ink,false,edge,true)
	back()

func stroke(a: Vector2, b: Vector2, w: float, color: Color) -> void:
	if canvas:
		command(2,color,[a.x,a.y,b.x,b.y,w,-1])
		return
	paint_line(a,b,color,w,true)
	paint_circle(a,w*.5,color,true,-1,true)
	paint_circle(b,w*.5,color,true,-1,true)

func arc(x: float,y: float,r: float,start: float,stop: float,c: Color,w: float) -> void:
	paint_arc(Vector2(x,y),r,start,stop,28,c,w,true)

func box(x: float, y: float, w: float, h: float, r: float, color: Color, edge: int = 0) -> void:
	if canvas:
		command(8,color,[x-w/2,y-h/2,w,h,r,edge,ink.to_rgba32()>>8])
		return
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.set_corner_radius_all(roundi(r))
	style.set_border_width_all(edge)
	style.border_color = ink
	style.bg_color = color
	style.corner_detail = 12
	draw_style_box(style, Rect2(x-w/2,y-h/2,w,h))

func label(s: String, x: float, y: float, size: int, c: Color, outline: int = 0,
		border: Color = Color.TRANSPARENT, limit: float = 0.0) -> void:
	if s.is_empty():
		return
	var text: String = Words.get_text(s)
	var rtl: bool = Words.rtl(text)
	var font: Font = Words.face(text,size,f)
	if Words.arabic and (Words.titles.has(s.to_upper()) or s in ["CALL & RESPONSE","DODGE & PULSE","BEAT BRAWL!","ICONIC SOUNDTRACKS","SABER SLASH!"]):
		font = Words.display
	if limit<=0 and rtl:
		limit = maxf(70,f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*1.18)
		if s.length()<=3:
			limit = maxf(93,limit)
	var dir: TextServer.Direction = TextServer.DIRECTION_RTL if rtl else TextServer.DIRECTION_AUTO
	if limit>0:
		var length: float = font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,TextServer.JUSTIFICATION_NONE,dir).x
		if length>limit:
			size = maxi(10,floori(size*limit/length))
	if rtl:
		outline = mini(outline,maxi(1,int(size*.14)))
	if canvas:
		var family: int = register_font(font)
		var stroke_color: Color = ink if border.a==0 else border
		command(9,c,[x,y,size,outline,stroke_color.to_rgba32()>>8,family])
		strings.append(text)
		return
	var p: Vector2 = Vector2(-font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,TextServer.JUSTIFICATION_NONE,dir).x/2+x,
			y+(font.get_ascent(size)-font.get_descent(size))/2).round()
	if outline > 0:
		draw_string_outline(font,p,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,outline,ink if border.a==0 else border,TextServer.JUSTIFICATION_NONE,dir)
	draw_string(font,p,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c,TextServer.JUSTIFICATION_NONE,dir)

func image(tex: Texture2D,x: float,y: float,w: float,h: float) -> void:
	paint_texture_rect(tex,Rect2(x-w/2,y-h/2,w,h),false)

func star(x: float, y: float, r: float, color: Color, turn: float = 0.0) -> void:
	move(x,y,turn,r,r)
	if t.sparkle:
		image(t.sparkle,0,0,2,2)
	else:
		poly([Vector2(0,-1.3),Vector2(.28,-.28),Vector2(1,0),Vector2(.28,.28),
			Vector2(0,1.3),Vector2(-.28,.28),Vector2(-1,0),Vector2(-.28,-.28)],color)
	back()

# Keycaps are measured with the current cabinet font. Alternate button/verb.
func pad_legend(parts: PackedStringArray, y: float, size: int = 21) -> void:
	var widths: Array[float] = []
	var width: float = 16.0
	for i: int in parts.size():
		var local: String = Words.get_text(parts[i])
		var w: float = Words.face(local,size,f).get_string_size(local,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
		var segment: float = maxf(29,w+15) if i%2==0 else w+25
		widths.append(segment)
		width += segment
	box(640,y,width,39,19,ink)
	var x: float = 640-width/2+8
	for i: int in parts.size():
		var center: float = x+widths[i]/2
		if Words.arabic:
			center = 1280-center
		if i%2==0:
			box(center,y,widths[i]-1,28,14 if parts[i].length()==1 else 7,white)
			label(parts[i],center,y-1,size,ink)
		else:
			label(parts[i],center-2,y-1,size,white)
		x += widths[i]

func cut(coords: PackedFloat32Array,c: Color,edge: float = 0) -> void:
	poly(coords.to_byte_array().to_vector2_array(),c,edge)

func ribbon(x: float,y: float,w: float,h: float,c: Color) -> void:
	move(x,y)
	var a: float = w*.5
	var b: float = h*.5
	poly([Vector2(-a+b*.44,-b),Vector2(a+b*.44,-b),Vector2(a-b*.44,b),Vector2(-a-b*.44,b)],c)
	back()

# Cache static vector art once at full resolution. Call only for label-free
# geometry with balanced transforms. The final layer still follows the camera.
static var prints: Dictionary[String,int] = {}

func stamp(key: String,bounds: Rect2,render: Callable) -> void:
	if not canvas:
		render.call()
		return
	if not prints.has(key):
		var stack: Array[Transform2D] = _stack
		var restore: Transform2D = base
		var start: int = commands.size()
		_stack = [Transform2D.IDENTITY]
		base = Transform2D(0,-bounds.position)
		paint_transform(Transform2D.IDENTITY)
		render.call()
		var encoded: String = Marshalls.raw_to_base64(commands.slice(start).to_byte_array())
		commands.resize(start)
		base = restore
		_stack = stack
		prints[key] = prints.size()
		canvas.bake(prints[key],bounds.size.x,bounds.size.y,encoded)
	command(11,Color.WHITE,[prints[key],bounds.position.x,bounds.position.y,bounds.size.x,bounds.size.y])
