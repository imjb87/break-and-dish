extends Node2D
## Landscape main menu. One functional mode; no gameplay node or clock
## exists until the local two-player mode is selected.
const DESIGN := Vector2(1440,720)
const UI = preload("res://scripts/ui_theme.gd")
const Showcase = preload("res://scripts/menu_showcase.gd")
const BACKGROUND = preload("res://assets/menu_lounge.svg")
const EMBLEM = preload("res://assets/menu_emblem.svg")
const OFFLINE_ART = preload("res://assets/menu_offline.svg")
const LOCAL_ART = preload("res://assets/menu_local.svg")
# Eight-unit layout grid; one strong action, one quiet secondary surface.
const CARD := Rect2(420,278,600,124)
const MODE := Rect2(440,520,560,104)
const SHEET_TOP := 448.0
const SHEET_WIDTH := 800.0
const CARD_RADIUS := 16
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
var showcase: Node2D

func _ready() -> void:
	regular = ThemeDB.fallback_font
	bold = FontVariation.new()
	bold.base_font = regular
	bold.variation_embolden = 0.85
	sport = FontVariation.new()
	sport.base_font = regular
	sport.variation_embolden = 1.05
	sport.variation_transform = Transform2D(Vector2(1.0,0),Vector2(-0.10,1),Vector2.ZERO)
	showcase = Showcase.new()
	add_child(showcase)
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
	var next := UI.advance(progress,opened,delta)
	if not is_equal_approx(next,progress):
		progress = next
		queue_redraw()

func _ease() -> float:
	return UI.ease(progress)

func _sheet_offset() -> float:
	return (viewport_bounds.end.y-SHEET_TOP+2.0)*(1.0-_ease())

func _mode_rect() -> Rect2:
	return Rect2(MODE.position+Vector2(0,_sheet_offset()),MODE.size)

func _sheet_rect() -> Rect2:
	var offset := _sheet_offset()
	return Rect2(720.0-SHEET_WIDTH*0.5,SHEET_TOP+offset,SHEET_WIDTH,viewport_bounds.end.y-SHEET_TOP+32.0)

func _hit(p: Vector2) -> String:
	if CARD.has_point(p):
		return "offline"
	if opened and progress>=0.95 and _mode_rect().has_point(p):
		return "local"
	if opened and not _sheet_rect().has_point(p):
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
	if opened or progress>0.0:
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
	UI.panel(self,rect,fill,edge,radius,1.0,weight)

func _text(value: String,at: Vector2,size: int,face: Font,tint: Color,centered: bool=false) -> void:
	var x := at.x-face.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*0.5 if centered else at.x
	draw_string(face,Vector2(x,at.y),value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,tint)

func _logo() -> void:
	# The brand lockup is deliberately smaller than the main action area.
	# A separate illustrated ball mark, clean wordmark and no heavy outline.
	draw_texture_rect(EMBLEM,Rect2(684,48,72,72),false)
	var size := 64
	var a := sport.get_string_size("Break",HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var b := sport.get_string_size(" & ",HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var c := sport.get_string_size("Dish",HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var x := 720.0-(a+b+c)*0.5
	var parts := ["Break"," & ","Dish"]
	var colours := [UI.INK,UI.PRIMARY,UI.INK]
	var advances := [a,b,c]
	for k in range(3):
		_text(parts[k],Vector2(x+1,181),size,sport,Color("#08131b"))
		_text(parts[k],Vector2(x,178),size,sport,colours[k])
		x += advances[k]

func _chevron(at: Vector2,angle: float,tint: Color=UI.PRIMARY) -> void:
	var points := PackedVector2Array([Vector2(-5,-10),Vector2(5,0),Vector2(-5,10)])
	for k in range(2):
		draw_line(at+points[k].rotated(angle),at+points[k+1].rotated(angle),tint,3.5,true)

func _card(rect: Rect2,highlight: bool,pushed: bool) -> void:
	# Neutral card surface, one border, no nested frames or glowing edges.
	# The saturated action affordance supplies the contrast.
	var face := Color("#243842") if pushed else Color("#172730")
	UI.panel(self,Rect2(rect.position+Vector2(0,5),rect.size),Color(0.01,0.03,0.04,0.45),Color.TRANSPARENT,CARD_RADIUS,1.0,0)
	UI.panel(self,rect,face,Color("#48606a") if highlight else UI.EDGE,CARD_RADIUS,1.0,1)

func _action_glyph(at: Vector2,angle: float,primary: bool) -> void:
	var r := Rect2(at-Vector2(24,24),Vector2(48,48))
	UI.panel(self,r,UI.PRIMARY if primary else UI.RAISED,Color.TRANSPARENT,UI.BUTTON_RADIUS,1.0,0)
	_chevron(at,angle,Color("#102821") if primary else UI.PRIMARY)

func _draw() -> void:
	# Cover the room and separately rendered low-angle product shot.
	var factor := maxf(viewport_bounds.size.x/DESIGN.x,viewport_bounds.size.y/DESIGN.y)
	var background_size := DESIGN*factor
	var background_rect := Rect2(viewport_bounds.get_center()-background_size*0.5,background_size)
	draw_texture_rect(BACKGROUND,background_rect,false)
	if showcase!=null and showcase.texture!=null:
		draw_texture_rect(showcase.texture,background_rect,false)
	# Subdued edges and a dark wash give the brand and controls priority.
	draw_rect(viewport_bounds,Color(0.012,0.027,0.042,0.12))
	_logo()
	if progress>0.0:
		draw_rect(viewport_bounds,Color(UI.SCRIM,0.52*_ease()))
	_card(CARD,true,pressed=="offline")
	draw_texture_rect(OFFLINE_ART,Rect2(CARD.position+Vector2(24,22),Vector2(96,80)),false)
	_text("Play Offline",Vector2(CARD.position.x+148,CARD.get_center().y+15),42,bold,INK)
	_action_glyph(Vector2(CARD.end.x-48,CARD.get_center().y),PI*0.5*_ease(),true)
	if progress<=0.0:
		return
	var sheet := _sheet_rect()
	UI.floating(self,sheet,1.0,UI.RADIUS)
	# A quiet handle makes the sheet a distinct, dismissible layer.
	UI.panel(self,Rect2(690,sheet.position.y+14,60,5),Color("#5a6b73"),Color.TRANSPARENT,3,1.0,0)
	var r := _mode_rect()
	_card(r,false,pressed=="local")
	UI.panel(self,Rect2(r.position+Vector2(20,20),Vector2(64,64)),UI.RAISED,Color.TRANSPARENT,UI.BUTTON_RADIUS,1.0,0)
	draw_texture_rect(LOCAL_ART,Rect2(r.position+Vector2(32,32),Vector2(40,40)),false)
	_text("Pass & Play",r.position+Vector2(108,45),32,bold,INK)
	_text("2 players on one device",r.position+Vector2(108,73),20,regular,UI.MUTED)
	_action_glyph(Vector2(r.end.x-42,r.get_center().y),0.0,false)
