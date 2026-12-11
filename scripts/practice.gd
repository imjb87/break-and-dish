extends Node2D
const Physics = preload("res://scripts/pool_physics.gd")
const POWER_RECT := Rect2(20,150,84,460)
const RESET_RECT := Rect2(1130,20,130,48)
const AIM_RECT := Rect2(115,80,1050,575)
const TEXT := Color("#edf3f6")
const MUTED := Color("#9bafb9")
var sim := Physics.new()
var angle := 0.0
var power := 0.0
var pointer := -2
var gesture := ""
var anchor := Vector2.ZERO
var previous := Vector2.ZERO
var travelled := 0.0
var placing := false
var font: Font

func _ready() -> void:
	font = ThemeDB.fallback_font

func _physics_process(delta: float) -> void:
	sim.advance(delta)
	if not sim.moving() and not sim.balls[0].active:
		placing = true
	queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_begin(event.index,event.position)
		else:
			_end(event.index,event.position,event.canceled)
	elif event is InputEventScreenDrag:
		_drag(event.index,event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_begin(-1,event.position)
		else:
			_end(-1,event.position,false)
	elif event is InputEventMouseMotion:
		_drag(-1,event.position)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R:
			_reset()
		elif not sim.moving() and not placing and pointer == -2:
			if event.keycode == KEY_LEFT:
				angle -= 0.002
			elif event.keycode == KEY_RIGHT:
				angle += 0.002

func _begin(id: int,p: Vector2) -> void:
	if pointer != -2:
		return
	if RESET_RECT.has_point(p):
		_reset()
		return
	if sim.moving():
		return
	pointer = id
	anchor = p
	previous = p
	travelled = 0.0
	if placing and AIM_RECT.has_point(p):
		gesture = "place"
	elif POWER_RECT.has_point(p) and not placing:
		gesture = "power"
		power = 0.0
	elif AIM_RECT.has_point(p) and not placing:
		gesture = "aim"
	else:
		pointer = -2

func _drag(id: int,p: Vector2) -> void:
	if pointer != id:
		return
	travelled += p.distance_to(previous)
	if gesture == "power":
		power = clampf((p.y-anchor.y)/265.0,0.0,1.0)
	elif gesture == "aim":
		var origin: Vector2 = sim.balls[0].pos
		var before := previous-origin
		var after := p-origin
		if before.length()>18.0 and after.length()>18.0:
			angle += before.angle_to(after)
	previous = p

func _end(id: int,p: Vector2,cancelled: bool) -> void:
	if pointer != id:
		return
	if not cancelled:
		_drag(id,p)
		if gesture == "power" and power>0.025:
			sim.strike(Vector2.from_angle(angle),power)
		elif gesture == "aim" and travelled<9:
			var offset: Vector2 = p-sim.balls[0].pos
			if offset.length()>15:
				angle = offset.angle()
		elif gesture == "place" and sim.place_white(p):
			placing = false
	pointer = -2
	power = 0.0
	gesture = ""

func _reset() -> void:
	sim.rack()
	angle = 0.0
	power = 0.0
	placing = false
	pointer = -2
	gesture = ""

func _label(p: Vector2,s: String,size: int=20,color: Color=TEXT) -> void:
	draw_string(font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func _panel(rect: Rect2,color: Color,rounding: int=12,border: Color=Color.TRANSPARENT) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(rounding)
	style.set_border_width_all(1)
	style.border_color = border
	draw_style_box(style,rect)

func _draw() -> void:
	if font == null:
		return
	draw_rect(Rect2(0,0,1280,720),Color("#10171f"))
	_table()
	if not sim.moving() and not placing:
		_aim()
	for ball in sim.balls:
		if ball.active:
			_ball(ball.pos,ball.radius,ball.kind)
	_hud()
	if placing:
		_label(Vector2(430,690),"Scratch — tap to place the white",22)
		if gesture == "place":
			draw_circle(previous,Physics.WHITE_RADIUS,Color(1,1,1,0.65) if sim.can_place_white(previous) else Color(1,0.2,0.2,0.6))
	elif sim.moving():
		_label(Vector2(545,690),"Shot in progress",20,MUTED)
	else:
		_label(Vector2(380,690),"Drag to aim  •  Pull power down to shoot",20,MUTED)

func _table() -> void:
	_panel(Rect2(119,92,1042,565),Color("#080d12"),32)
	_panel(Rect2(119,82,1042,564),Color("#39434c"),30,Color("#79838b"))
	_panel(Rect2(129,92,1022,544),Color("#171f27"),24,Color("#52606a"))
	draw_rect(Rect2(151,122,978,500),Color("#227c88"))
	for i in range(12):
		draw_rect(Rect2(160+i*3,132+i*3,960-i*6,480-i*6),Color(0.025,0.12,0.15,0.012),false,3)
	draw_line(Vector2(Physics.BAULK,133),Vector2(Physics.BAULK,611),Color(0.9,1,1,0.6),1.4,true)
	draw_circle(Vector2(880,372),2.2,Color(0.9,1,1,0.75))
	for rail in sim.rails:
		var mid: Vector2 = (rail[0]+rail[1])*0.5
		var direction: Vector2 = (rail[1]-rail[0]).normalized()
		var outward := direction.orthogonal()
		if outward.dot(mid-Physics.CENTRE)<0:
			outward = -outward
		draw_colored_polygon(PackedVector2Array([rail[0],rail[1],rail[1]+outward*16,rail[0]+outward*16]),Color("#195361"))
		draw_line(rail[0],rail[1],Color("#4697a1"),2,true)
	for pocket in sim.pockets:
		draw_circle(pocket,26,Color("#68717a"))
		draw_circle(pocket,23,Color("#141b22"))
		draw_circle(pocket+Vector2(0,2),19,Color("#05090d"))
	for x in [280,400,520,760,880,1000]:
		for y in [103,631]:
			draw_circle(Vector2(x,y),2.5,Color("#b9c3c8"))

func _ball(p: Vector2,r: float,kind: int) -> void:
	var base := Color("#e4e2d9")
	match kind:
		Physics.Kind.RED: base = Color("#dc3438")
		Physics.Kind.YELLOW: base = Color("#f1c42f")
		Physics.Kind.BLACK: base = Color("#24272c")
	draw_circle(p+Vector2(2.5,3),r+1,Color(0,0,0,0.24))
	draw_circle(p,r,base.darkened(0.45),true,-1,true)
	for i in range(12):
		var t := float(i)/12.0
		draw_circle(p-Vector2(2,2.5)*t,r*(1-t*0.89),base.lerp(Color.WHITE,t*0.26),true,-1,true)
	draw_circle(p-Vector2(r*0.32,r*0.38),r*0.18,Color(1,1,1,0.75))
	if kind == Physics.Kind.BLACK:
		draw_circle(p,r*0.46,Color("#eeeae2"))
		_label(p+Vector2(-3.5,4),"8",11,Color("#11151b"))

func _aim() -> void:
	var origin: Vector2 = sim.balls[0].pos
	var dir := Vector2.from_angle(angle)
	var trace: Dictionary = sim.trace(dir)
	var target: Vector2 = trace["point"]
	_dashed(origin+dir*Physics.WHITE_RADIUS,target)
	draw_arc(target,Physics.WHITE_RADIUS,0,TAU,48,Color(1,1,1,0.6),1.5,true)
	if trace["ball"]>=0:
		var hit: Vector2 = sim.balls[trace["ball"]].pos
		var outgoing := (hit-target).normalized()
		_dashed(hit+outgoing*Physics.RADIUS,hit+outgoing*85)
	var tip := origin-dir*(Physics.WHITE_RADIUS+6+power*75)
	var butt := tip-dir*260
	var cross := dir.orthogonal()
	draw_colored_polygon(PackedVector2Array([tip+cross*2,tip-cross*2,butt-cross*6,butt+cross*6]),Color("#c9a779"))
	draw_line(butt,tip.lerp(butt,0.55),Color("#292a30"),10,true)
	draw_line(tip,tip-dir*5,Color("#8ac6d3"),4,true)

func _dashed(a: Vector2,b: Vector2) -> void:
	var length := a.distance_to(b)
	var direction := (b-a).normalized()
	for i in range(0,ceili(length),12):
		draw_line(a+direction*i,a+direction*minf(i+6,length),Color(1,1,1,0.64),1.5,true)

func _hud() -> void:
	_label(Vector2(30,45),"BREAK & DISH",26)
	_label(Vector2(520,43),"PRACTICE",25,MUTED)
	_panel(RESET_RECT,Color("#263746"),10,Color("#4b6270"))
	_label(Vector2(1151,51),"Reset",22)
	_panel(Rect2(43,166,36,410),Color("#263746"),14)
	draw_rect(Rect2(49,172+398*(1-power),24,398*power),Color("#e5ba67"))
	_panel(Rect2(31,165+398*power,60,18),Color("#dce6ed"),7)
	_label(Vector2(24,608),"POWER",17,MUTED)
	var reds := 0
	var yellows := 0
	for ball in sim.balls:
		if ball.active and ball.kind == Physics.Kind.RED:
			reds += 1
		if ball.active and ball.kind == Physics.Kind.YELLOW:
			yellows += 1
	for i in range(7):
		if i<reds:
			_ball(Vector2(280+i*24,39),9,Physics.Kind.RED)
		else:
			draw_circle(Vector2(280+i*24,39),9,Color("#313c45"))
		if i<yellows:
			_ball(Vector2(870+i*24,39),9,Physics.Kind.YELLOW)
		else:
			draw_circle(Vector2(870+i*24,39),9,Color("#313c45"))
