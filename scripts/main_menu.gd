extends Node2D
## Landscape main menu. One functional mode; no gameplay node or clock
## exists until the local two-player mode is selected.
const DESIGN := Vector2(1440,720)
const BACKGROUND = preload("res://assets/menu_lounge.svg")
const EMBLEM = preload("res://assets/menu_emblem.svg")
const OFFLINE_ART = preload("res://assets/menu_offline.svg")
const LOCAL_ART = preload("res://assets/menu_local.svg")
const CARD := Rect2(402,286,636,138)
const MODE := Rect2(430,515,580,116)
const MINT := Color("#79dec0")
const INK := Color("#eff6f8")
var opened := false
var progress := 0.0
var pointer := -2
var pressed := ""
var launching := false
var viewport_bounds := Rect2(Vector2.ZERO,DESIGN)
var regular: Font
var bold: FontVariation
var sport: FontVariation

func _ready() -> void:
	regular = ThemeDB.fallback_font
	bold = FontVariation.new()
	bold.base_font = regular
	bold.variation_embolden = 0.85
	sport = FontVariation.new()
	sport.base_font = regular
	sport.variation_embolden = 1.25
	sport.variation_transform = Transform2D(Vector2(1.04,0),Vector2(-0.15,1),Vector2.ZERO)
	get_viewport().size_changed.connect(_layout)
	_layout()

func _layout() -> void:
	var available := get_viewport_rect().size
	var fit := maxf(0.01,minf(available.x/DESIGN.x,available.y/DESIGN.y))
	scale = Vector2.ONE*fit
	position = (available-DESIGN*fit)*0.5
	var local_size := available/fit
	viewport_bounds = Rect2((DESIGN-local_size)*0.5,local_size)
	queue_redraw()

func _process(delta: float) -> void:
	var next := move_toward(progress,1.0 if opened else 0.0,delta/0.30)
	if not is_equal_approx(next,progress):
		progress = next
		queue_redraw()

func _ease() -> float:
	return 1.0-pow(1.0-progress,3.0)

func _sheet_offset() -> float:
	return (viewport_bounds.end.y-458.0)*(1.0-_ease())

func _mode_rect() -> Rect2:
	return Rect2(MODE.position+Vector2(0,_sheet_offset()),MODE.size)

func _hit(p: Vector2) -> String:
	if CARD.has_point(p):
		return "offline"
	if opened and progress>=0.95 and _mode_rect().has_point(p):
		return "local"
	if opened and p.y<458.0:
		return "dismiss"
	return ""

func _press(id: int,p: Vector2) -> void:
	if pointer!=-2 or launching:
		return
	pointer = id
	pressed = _hit(p)
	queue_redraw()

func _release(id: int,p: Vector2,cancelled: bool=false) -> void:
	if pointer!=id:
		return
	var action := pressed if not cancelled and _hit(p)==pressed else ""
	pointer = -2
	pressed = ""
	match action:
		"offline":
			opened = not opened
		"dismiss":
			opened = false
		"local":
			_start_match()
	queue_redraw()

func _start_match() -> void:
	if launching:
		return
	launching = true
	var error := get_tree().change_scene_to_file("res://scenes/practice.tscn")
	if error!=OK:
		launching = false
		push_error("Could not launch Pass & Play: %s" % error)

func _back() -> void:
	if opened:
		opened = false
		pointer = -2
		pressed = ""
		queue_redraw()
	else:
		get_tree().quit()

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and is_inside_tree():
		_back()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_press(event.index,to_local(event.position))
		else:
			_release(event.index,to_local(event.position),event.canceled)
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press(-1,to_local(event.position))
		else:
			_release(-1,to_local(event.position))
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_ESCAPE:
			_back()
		elif event.keycode==KEY_ENTER or event.keycode==KEY_SPACE:
			if opened and progress>=0.95:
				_start_match()
			else:
				opened = true

func _panel(rect: Rect2,fill: Color,edge: Color,radius: int,weight: int=1) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(weight)
	style.set_corner_radius_all(radius)
	style.anti_aliasing = true
	draw_style_box(style,rect)

func _text(value: String,at: Vector2,size: int,face: Font,tint: Color,centered: bool=false) -> void:
	var x := at.x-face.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*0.5 if centered else at.x
	draw_string(face,Vector2(x,at.y),value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,tint)

func _logo() -> void:
	# An original scalable wordmark, built from independent artwork and
	# live font rendering. No menu text is baked into a mockup.
	draw_texture_rect(EMBLEM,Rect2(430,28,580,238),false)
	var size := 70
	var a := sport.get_string_size("Break",HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var b := sport.get_string_size(" & ",HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var c := sport.get_string_size("Dish",HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var x := 720.0-(a+b+c)*0.5
	var y := 181.0
	var parts := ["Break"," & ","Dish"]
	var colours := [INK,MINT,INK]
	var advances := [a,b,c]
	for i in range(3):
		draw_string_outline(sport,Vector2(x,y+4),parts[i],HORIZONTAL_ALIGNMENT_LEFT,-1,size,14,Color("#07141c"))
		draw_string_outline(sport,Vector2(x,y),parts[i],HORIZONTAL_ALIGNMENT_LEFT,-1,size,8,Color("#0a1922"))
		_text(parts[i],Vector2(x,y),size,sport,colours[i])
		x += advances[i]

func _chevron(at: Vector2,down: bool) -> void:
	var points := PackedVector2Array([Vector2(-7,-13),Vector2(6,0),Vector2(-7,13)])
	if down:
		points = PackedVector2Array([Vector2(-13,-6),Vector2(0,7),Vector2(13,-6)])
	for i in range(2):
		draw_line(at+points[i],at+points[i+1],MINT,5.0,true)
	for p in points:
		draw_circle(at+p,2.5,MINT,true,-1,true)

func _card(rect: Rect2,highlight: bool,pushed: bool) -> void:
	_panel(Rect2(rect.position+Vector2(0,8),rect.size),Color(0.01,0.03,0.04,0.64),Color(0,0,0,0),19,0)
	if highlight:
		_panel(rect.grow(5),Color(0.20,0.82,0.65,0.07),Color(0.38,0.93,0.77,0.13),21,2)
	_panel(rect,Color("#173f47") if pushed else Color("#142e38"),MINT if highlight else Color("#4f817e"),18,2)
	_panel(rect.grow(-5),Color("#16343e") if not pushed else Color("#1b454c"),Color("#28515b"),14,1)
	draw_line(rect.position+Vector2(23,5),rect.position+Vector2(rect.size.x-23,5),Color(MINT,0.24),1.0,true)

func _draw() -> void:
	# Cover, rather than stretch, the illustration at any screen ratio.
	var texture_size := BACKGROUND.get_size()
	var factor := maxf(viewport_bounds.size.x/texture_size.x,viewport_bounds.size.y/texture_size.y)
	var background_size := texture_size*factor
	draw_texture_rect(BACKGROUND,Rect2(viewport_bounds.get_center()-background_size*0.5,background_size),false)
	draw_rect(viewport_bounds,Color(0.015,0.035,0.055,0.14))
	_logo()
	if progress>0.0:
		draw_rect(viewport_bounds,Color(0.01,0.02,0.035,0.40*_ease()))
	_card(CARD,true,pressed=="offline")
	draw_texture_rect(OFFLINE_ART,Rect2(427,303,118,104),false)
	draw_line(Vector2(565,312),Vector2(565,398),Color("#44716f"),1.0,true)
	_text("Play Offline",Vector2(595,370),48,sport,INK)
	_chevron(Vector2(989,355),opened)
	if progress<=0.0:
		return
	var offset := _sheet_offset()
	var sheet := Rect2(Vector2(viewport_bounds.position.x,458.0+offset),Vector2(viewport_bounds.size.x,viewport_bounds.end.y-458.0+40.0))
	_panel(sheet,Color("#172631"),Color("#4d777c"),24,2)
	draw_colored_polygon(PackedVector2Array([Vector2(696,459+offset),Vector2(720,441+offset),Vector2(744,459+offset)]),MINT)
	var r := _mode_rect()
	_card(r,false,pressed=="local")
	draw_texture_rect(LOCAL_ART,Rect2(r.position+Vector2(24,19),Vector2(78,78)),false)
	draw_line(r.position+Vector2(121,22),r.position+Vector2(121,94),Color("#44716f"),1.0,true)
	_text("Pass & Play",r.position+Vector2(150,51),38,bold,INK)
	_text("2 players on one device",r.position+Vector2(151,80),21,regular,Color("#a9c0c7"))
	_chevron(r.position+Vector2(r.size.x-48,58),false)
