class_name PaperSurface
extends Node2D
## On WebView2, send one display list per frame to the browser's 2D canvas.
## Native builds keep Godot's CanvasItem renderer. Both use the same artwork.
static var canvas: JavaScriptObject
static var commands: PackedFloat32Array = []
static var strings: PackedStringArray = []
static var textures: Dictionary = {}
static var fonts: Dictionary = {}
var base: Transform2D = Transform2D.IDENTITY

func init_canvas() -> void:
	if OS.has_feature("web") and OS.has_feature("xbox_web"):
		JavaScriptBridge.eval(FileAccess.get_file_as_string("res://scripts/art/canvas.js"),true)
		canvas = JavaScriptBridge.get_interface("ParadeCanvas")
		if canvas:
			RenderingServer.render_loop_enabled = false

func illustrate() -> void:
	pass

func _draw() -> void:
	if not canvas:
		illustrate()

func submit_layer() -> void:
	base = get_global_transform_with_canvas()
	paint_transform(Transform2D.IDENTITY)
	illustrate()

func flush_canvas() -> void:
	canvas.paint(Marshalls.raw_to_base64(commands.to_byte_array()),JSON.stringify(strings))
	commands.clear()
	strings.clear()

func register_font(font: Font) -> int:
	var id: int = font.get_instance_id()
	if not fonts.has(id):
		var index: int = fonts.size()
		fonts[id] = index
		if font is FontFile:
			canvas.font(index,Marshalls.raw_to_base64(font.data))
	return fonts[id]

func command(kind: int,c: Color,args: PackedFloat32Array) -> void:
	commands.append(kind)
	commands.append(c.to_rgba32()>>8)
	commands.append(c.a)
	commands.append_array(args)

func paint_transform(local: Transform2D) -> void:
	if not canvas:
		draw_set_transform_matrix(local)
		return
	var m: Transform2D = base*local
	commands.append_array([0,m.x.x,m.x.y,m.y.x,m.y.y,m.origin.x,m.origin.y])

func paint_rect(r: Rect2,c: Color,fill: bool=true,width: float=-1,aa: bool=false) -> void:
	if canvas:
		command(1,c,[r.position.x,r.position.y,r.size.x,r.size.y,0 if fill else width])
	else:
		draw_rect(r,c,fill,width,aa)

func paint_line(a: Vector2,b: Vector2,c: Color,w: float=-1,aa: bool=false) -> void:
	if canvas:
		command(2,c,[a.x,a.y,b.x,b.y,w,0])
	else:
		draw_line(a,b,c,w,aa)

func paint_dashed_line(a: Vector2,b: Vector2,c: Color,w: float,dash: float) -> void:
	if canvas:
		command(2,c,[a.x,a.y,b.x,b.y,w,dash])
	else:
		draw_dashed_line(a,b,c,w,dash)

func paint_circle(p: Vector2,r: float,c: Color,fill: bool=true,w: float=-1,aa: bool=false) -> void:
	if canvas:
		command(3,c,[p.x,p.y,r,0,TAU,0 if fill else w])
	else:
		draw_circle(p,r,c,fill,w,aa)

func paint_arc(p: Vector2,r: float,a: float,b: float,n: int,c: Color,w: float=-1,aa: bool=false) -> void:
	if canvas:
		command(3,c,[p.x,p.y,r,a,b,w])
	else:
		draw_arc(p,r,a,b,n,c,w,aa)

func path_command(kind: int,points: PackedVector2Array,c: Color,w: float,border: Color=Color.BLACK) -> void:
	command(kind,c,[points.size(),w,border.to_rgba32()>>8])
	commands.append_array(points.to_byte_array().to_float32_array())

func paint_polyline(points: PackedVector2Array,c: Color,w: float=-1,aa: bool=false) -> void:
	if canvas:
		path_command(4,points,c,w)
	else:
		draw_polyline(points,c,w,aa)

func paint_multiline(points: PackedVector2Array,c: Color,w: float=-1,aa: bool=false) -> void:
	if canvas:
		path_command(5,points,c,w)
	else:
		draw_multiline(points,c,w,aa)

func paint_texture_rect(tex: Texture2D,r: Rect2,tile: bool,tint: Color=Color.WHITE) -> void:
	if not canvas:
		draw_texture_rect(tex,r,tile,tint)
		return
	var id: int = tex.get_instance_id()
	if not textures.has(id):
		var image_data: Image = tex.get_image()
		if image_data.is_compressed():
			image_data.decompress()
		textures[id] = textures.size()
		canvas.texture(textures[id],Marshalls.raw_to_base64(image_data.save_png_to_buffer()))
	command(10,tint,[textures[id],r.position.x,r.position.y,r.size.x,r.size.y])
