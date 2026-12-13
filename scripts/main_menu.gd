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
const MODE := Rect2(344,520,360,104)
const COMPUTER_MODE := Rect2(736,520,360,104)
const SETUP := Rect2(320,128,800,464)
const SETUP_CANCEL := Rect2(352,506,224,54)
const SETUP_PLAY := Rect2(832,506,256,54)
const MATCH_LENGTHS := [3,5,7,9,11]
const COMPUTER_ART = preload("res://assets/computer_avatar.svg")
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
var configuring := false
var setup_progress := 0.0
var difficulty := 5
var best_of := 3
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

	var next_setup := UI.advance(setup_progress,configuring,delta)
	if not is_equal_approx(next_setup,setup_progress):
		setup_progress = next_setup
		queue_redraw()

func _ease() -> float:
	return UI.ease(progress)

func _sheet_offset() -> float:
	return (viewport_bounds.end.y-SHEET_TOP+2.0)*(1.0-_ease())

func _mode_rect() -> Rect2:
	return Rect2(MODE.position+Vector2(0,_sheet_offset()),MODE.size)

func _computer_rect() -> Rect2:
	return Rect2(COMPUTER_MODE.position+Vector2(0,_sheet_offset()),COMPUTER_MODE.size)

func _level_rect(n: int) -> Rect2:
	return Rect2(352+(n-1)*75,272,66,58)

func _length_rect(i: int) -> Rect2:
	return Rect2(352+i*150,410,136,60)

func _sheet_rect() -> Rect2:
	var offset := _sheet_offset()
	return Rect2(720.0-SHEET_WIDTH*0.5,SHEET_TOP+offset,SHEET_WIDTH,viewport_bounds.end.y-SHEET_TOP+32.0)

func _hit(p: Vector2) -> String:
	if configuring or setup_progress>0.0:
		if not configuring or setup_progress<0.95:
			return ""
		if SETUP_CANCEL.has_point(p):
			return "setup_cancel"
		if SETUP_PLAY.has_point(p):
			return "setup_play"
		for n in range(1,11):
			if _level_rect(n).has_point(p):
				return "level:%d" % n
		for i in range(MATCH_LENGTHS.size()):
			if _length_rect(i).has_point(p):
				return "length:%d" % MATCH_LENGTHS[i]
		return ""
	if CARD.has_point(p):
		return "offline"
	if opened and progress>=0.95 and _mode_rect().has_point(p):
		return "local"
	if opened and progress>=0.95 and _computer_rect().has_point(p):
		return "computer"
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
		"computer":
			configuring = true
		"setup_cancel":
			configuring = false
		"setup_play":
			_start_match(true)
		_:
			if action.begins_with("level:"):
				difficulty = clampi(int(action.get_slice(":",1)),1,10)
			elif action.begins_with("length:"):
				best_of = int(action.get_slice(":",1))
	queue_redraw()

func _start_match(computer: bool=false) -> void:
	if launching:
		return
	launching = true
	get_tree().set_meta("match_setup",{"computer":computer,"difficulty":difficulty,"best_of":best_of if computer else 0})
	var error := get_tree().change_scene_to_file("res://scenes/practice.tscn")
	if error!=OK:
		launching = false
		get_tree().remove_meta("match_setup")
		push_error("Could not launch match: %s" % error)

func _back() -> void:
	if configuring or setup_progress>0.0:
		configuring = false
		pointer = -2
		pressed = ""
		queue_redraw()
		return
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
			if configuring:
				if setup_progress>=0.95:
					_start_match(true)
			elif setup_progress>0.0:
				return
			elif opened and progress>=0.95:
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
	_draw_mode(_mode_rect(),"Pass & Play","2 players",LOCAL_ART,pressed=="local")
	_draw_mode(_computer_rect(),"vs Computer","10 difficulty levels",COMPUTER_ART,pressed=="computer")
	if setup_progress>0.0:
		_draw_setup()

func _draw_mode(r: Rect2,label: String,description: String,art: Texture2D,pushed: bool) -> void:
	_card(r,false,pushed)
	UI.panel(self,Rect2(r.position+Vector2(16,20),Vector2(64,64)),UI.RAISED,Color.TRANSPARENT,UI.BUTTON_RADIUS,1.0,0)
	draw_texture_rect(art,Rect2(r.position+Vector2(26,30),Vector2(44,44)),false)
	_text(label,r.position+Vector2(94,44),28,bold,INK)
	_text(description,r.position+Vector2(94,72),18,regular,UI.MUTED)
	_chevron(Vector2(r.end.x-25,r.get_center().y),0.0)

func _setup_choice(rect: Rect2,label: String,selected: bool,alpha: float) -> void:
	UI.panel(self,rect,UI.PRIMARY if selected else UI.RAISED,UI.PRIMARY if selected else UI.EDGE,UI.BUTTON_RADIUS,alpha)
	_text(label,rect.get_center()+Vector2(0,9),25,bold,Color(Color("#102821") if selected else UI.INK,alpha),true)

func _draw_setup() -> void:
	var t := UI.ease(setup_progress)
	draw_rect(viewport_bounds,Color(UI.SCRIM,0.72*t))
	draw_set_transform(Vector2(0,22*(1.0-t)))
	UI.floating(self,SETUP,t)
	_text("Player vs Computer",Vector2(352,190),36,bold,Color(UI.INK,t))
	_text("Difficulty",Vector2(352,245),25,bold,Color(UI.INK,t))
	var label := "Beginner" if difficulty<=2 else ("Casual" if difficulty<=4 else ("Intermediate" if difficulty<=6 else ("Advanced" if difficulty<=8 else "Expert")))
	_text(label,Vector2(980,245),20,regular,Color(UI.MUTED,t),true)
	for n in range(1,11):
		_setup_choice(_level_rect(n),str(n),n==difficulty,t)
	_text("Match length",Vector2(352,384),25,bold,Color(UI.INK,t))
	for k in range(MATCH_LENGTHS.size()):
		_setup_choice(_length_rect(k),str(MATCH_LENGTHS[k]),MATCH_LENGTHS[k]==best_of,t)
	_text("Best of %d  •  First to %d frames" % [best_of,(best_of+1)/2],Vector2(720,496),19,regular,Color(UI.MUTED,t),true)
	UI.button(self,SETUP_CANCEL,"secondary",pressed=="setup_cancel",t)
	UI.button(self,SETUP_PLAY,"primary",pressed=="setup_play",t)
	_text("Back",SETUP_CANCEL.get_center()+Vector2(0,9),24,bold,Color(UI.INK,t),true)
	_text("Play",SETUP_PLAY.get_center()+Vector2(0,9),24,bold,Color(Color("#102821"),t),true)
	draw_set_transform(Vector2.ZERO)
