class_name PaperMenu
extends Paper

class Choice:
	var id: String
	var caption: String
	var center: Vector2
	var size: Vector2
	var color: Color
	var zoom: float = 1.0
	var icon: String
	var font_size: int

var buttons: Array[Choice] = []
var selected: int = -1
var pressed: int = -1
var keyboard: bool = false

func button(id: String, caption: String, x: float,y: float,w: float,h: float,
		color: Color, size: int = 30, icon: String = "") -> void:
	var item: Choice = Choice.new()
	item.id = id
	item.caption = caption
	item.center = Vector2(x,y)
	item.size = Vector2(w,h)
	item.color = color
	item.icon = icon
	item.font_size = size
	buttons.append(item)

func clear_buttons() -> void:
	selected = -1
	pressed = -1
	buttons.clear()
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func locate(point: Vector2) -> int:
	for i: int in buttons.size():
		var item: Choice = buttons[i]
		if Rect2(item.center-item.size/2,item.size).has_point(point):
			return i
	return -1

func hover(p: Vector2) -> void:
	keyboard = false
	selected = locate(p)
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if selected >= 0 else Input.CURSOR_ARROW)

func animate_buttons(delta: float) -> void:
	for i: int in buttons.size():
		var target: float = .94 if pressed == i else (1.06 if i == selected else 1.0)
		buttons[i].zoom = lerpf(buttons[i].zoom,target,1-exp(-25*delta))

func draw_buttons(skin: String="echo") -> void:
	for i: int in buttons.size():
		var item: Choice = buttons[i]
		if item.id.begins_with("stage_") or item.id.begins_with("tab_"):
			continue
		var h: float = item.size.y
		var w: float = item.size.x
		var down: bool = pressed == i
		move(item.center.x,item.center.y+(4 if down else 0),0,item.zoom,item.zoom)
		if skin=="vault":
			_heist_button(item,selected==i)
			back()
			continue
		var square: bool = skin in ["arena","brawl"]
		var radius: float = 1 if square else h
		if selected == i:
			box(0,2,w+13,h+14,radius,t.accent if square else white)
		if t.buttons.get(item.id):
			image(t.buttons[item.id],0,0,w,h)
			back()
			continue
		box(0,2 if down else 6,w,h,radius,ink)
		box(0,0,w,h,radius,item.color,4 if square else 5)
		if skin=="brawl":
			paint_line(Vector2(-w/2-2,h/2),Vector2(w/2+7,h/2-2),t.primary,4,true)
		var fill: Color = white if item.color.get_luminance()<.30 else ink
		var icon_x: float = 0 if item.caption == "" else -w*.5+h*.56
		if item.icon != "":
			move(icon_x,0)
			_icon(item.icon,fill)
			back()
		var offset: float = 13 if item.icon != "" else 0
		label(item.caption,offset,-2,item.font_size,fill,0,Color.TRANSPARENT,w-20-(h*.73 if item.icon!="" else 0))
		back()

func _icon(kind: String, c: Color) -> void:
	match kind:
		"star":
			star(0,0,10,c)
		"play":
			poly([Vector2(-8,-15),Vector2(15,0),Vector2(-8,15)],c)
		"pause":
			for x: int in [-6,6]:
				box(x,0,7,23,2,c)
		"settings":
			for i: int in 8:
				var d: Vector2 = Vector2.from_angle(i*PI/4)
				stroke(d*9,d*13,6,c)
			arc(0,0,8,0,TAU,c,6)
		"audio":
			poly([Vector2(-14,-6),Vector2(-8,-6),Vector2(1,-13),Vector2(1,13),Vector2(-8,6),Vector2(-14,6)],c)
			for r: int in [9,15]:
				arc(-2,0,r,-.85,.85,c,3.5)
		"minus","plus":
			stroke(Vector2(-8,0),Vector2(8,0),4,c)
			if kind=="plus":
				stroke(Vector2(0,-8),Vector2(0,8),4,c)

func _heist_button(item: Choice,focus: bool) -> void:
	var w: float = item.size.x
	var h: float = item.size.y
	if t.buttons.get(item.id):
		image(t.buttons[item.id],0,0,w,h)
		return
	move(0,0,-.09)
	move(5,6)
	HeistPrint.strip(self,w+7,h+7,ink)
	back()
	HeistPrint.strip(self,w+6,h+6,white)
	HeistPrint.strip(self,w,h,ink)
	var fill: Color = t.primary if focus or (selected<0 and item.color==t.primary) else white
	HeistPrint.strip(self,w-9,h-9,fill)
	var fg: Color = ink if fill==white else white
	if item.icon=="pause":
		_icon("pause",fg)
	else:
		label(item.caption.to_upper(),0,-3,item.font_size,fg,0,Color.TRANSPARENT,w-16)
	back()
