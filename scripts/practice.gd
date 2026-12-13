extends Node2D
const Physics = preload("res://scripts/pool_physics.gd")
const POWER_RECT := Rect2(-55,174,95,402)
const RETURN_TEXTURE = preload("res://assets/return.svg")
const RETURN_RECT := Rect2(401,686,478,34)
const RETURN_INSET := 3.0
const RETURN_Y := 703.0
# Cabinet artwork spans x=84..1196, y=56..688 (including stroke).
# Reserve independent match UI gutters; never place a HUD on the cabinet.
const CABINET_BOUNDS := Rect2(82,54,1116,636)
const MATCH_CANVAS := Vector2(1440,800)
const MATCH_RETURN := Rect2(414,704,452,36)
const MATCH_NOTICE := Rect2(594,642,570,42)
const NOTICE_ENTER_SECONDS := 0.30
const NOTICE_EXIT_SECONDS := 0.22
const HUD_SLOT_STEP := 38.0
const HUD_SLOT_RADIUS := 16.4
const HUD_SLOT_GAP := 8.0
const MATCH_AVATAR_LEFT := Rect2(506,-29,70,70)
const MATCH_AVATAR_RIGHT := Rect2(704,-29,70,70)
const FRAME_MODAL := Rect2(374,208,532,304)
const RESULT_LEAVE := Rect2(406,424,224,60)
const NEXT_FRAME := Rect2(650,424,224,60)
const UI = preload("res://scripts/ui_theme.gd")
const LEAVE_MODAL := Rect2(354,219,572,282)
const LEAVE_CANCEL := Rect2(390,406,238,60)
const LEAVE_CONFIRM := Rect2(652,406,238,60)
enum GameMenu { CLOSED, DROPDOWN, CONFIRM }
const AVATAR_ONE = preload("res://assets/player_one.svg")
const AVATAR_TWO = preload("res://assets/player_two.svg")
const MATCH_SCOREBOARD := Rect2(190,-34,900,80)
const MATCH_PLAYER_LEFT := Rect2(190,-30,388,72)
const MATCH_PLAYER_RIGHT := Rect2(702,-30,388,72)
const MATCH_TIMER := Rect2(600,-34,80,80)
const MATCH_RETURN_TEXTURE = preload("res://assets/match_return.svg")
const MATCH_POWER_TEXTURE = preload("res://assets/match_power.svg")
const MATCH_AIM_TEXTURE = preload("res://assets/match_aim.svg")
const MATCH_SPIN_TEXTURE = preload("res://assets/match_spin_ball.svg")
const MATCH_SPIN_BEZEL = preload("res://assets/match_spin_bezel.svg")
const HUD_PRIMARY := Color("#f4f6f7")
const HUD_SECONDARY := Color("#a4b0b9")
const HUD_MUTED := Color("#75838d")
const HUD_ACCENT := Color("#79dec0")
const AVATAR_TURN_RING = preload("res://assets/avatar_turn_ring.svg")
const AVATAR_RING_PADDING := 6.0
const HUD_PANEL := Color("#202b36")
const HUD_PANEL_IDLE := Color("#19232d")
const HUD_FADE_SECONDS := 0.32
const HUD_URGENT := Color("#ff7774")
const POWER_SHIFT := -68.0
const AIM_SHIFT := 68.0
const SIDE_LEFT = preload("res://assets/power_track.svg")
const SIDE_RIGHT = preload("res://assets/aim_track.svg")
const SPHERE_SHADER = preload("res://assets/sphere.gdshader")
const NUMBERS = preload("res://assets/numbers.svg")
const RESET_RECT := Rect2(1130,12,130,36)
const AIM_RECT := Rect2(115,80,1050,575)
const FINE_RECT := Rect2(1248,145,88,460)
const SPIN_RECT := Rect2(1050,6,65,46)
const SPIN_CENTER := Vector2(640,360)
const SPIN_RADIUS := 258.0
const TABLE_TEXTURE = preload("res://assets/table.svg")
const UI_TEXTURE = preload("res://assets/hud.svg")
const EDITOR_TEXTURE = preload("res://assets/creator.svg")
const EDITOR_RECT := Rect2(110,2,1060,51)
const EDITOR_TOGGLE := Rect2(20,14,60,58)
const PALETTE_START := 154.0
const PALETTE_STEP := 58.0
const PALETTE_Y := 34.2
const BACKGROUND_TEXTURE = preload("res://assets/arena.svg")
const HANDLE_TEXTURE = preload("res://assets/power_handle.svg")
const SPIN_TEXTURE = preload("res://assets/spin_ball.svg")
const POWER_CUE = preload("res://assets/power_cue.svg")
const CUE_LENGTH := (Physics.RIGHT-Physics.LEFT)*0.48
const BALL_TEXTURES = [preload("res://assets/ball_white.svg"),preload("res://assets/ball_red.svg"),preload("res://assets/ball_yellow.svg"),preload("res://assets/ball_black.svg")]
const BALL_SHADOW = preload("res://assets/ball_shadow.svg")
const POWER_TRAVEL := 328.0
const POWER_TOP := 194.0
const POWER_BOTTOM := 563.0
# The full cue artwork has a splice beginning at y=229 of its 390-unit viewBox.
# The power bar displays the pale shaft only, cropped before that splice.
const POWER_SHAFT_FRACTION := 228.0/390.0
const STROKE_TIME := 0.075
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
var break_placement := true
var ball_in_hand := false
var hand_hint_consumed := false
var white_drag_offset := Vector2.ZERO
# Generous finger target; only active during legal white-ball placement.
const WHITE_PICKUP_RADIUS := 48.0
const RETURN_SPEED := 0.62
const RETURN_DELAY := 0.70
var spin := Vector2.ZERO
var spin_open := false
var wheel_offset := 0.0
var font: Font
var broadcast_font: FontVariation
var score_font: FontVariation
var name_font: FontVariation
var hud_groups: Array[int] = [-1,-1]
var hud_alpha: Array[float] = []
var hud_black_alpha: Array[float] = [0.0,0.0]
var style_cache := {}
var dirty := true
var stroke_left := 0.0
var stroke_power := 0.0
var stroke_spin := Vector2.ZERO
var stroke_direction := Vector2.RIGHT
var cached_trace := {}
var trace_angle := INF
var trace_origin := Vector2(INF,INF)
var frame_ms := 0.0
var slow_frames := 0
var show_diagnostics := false
var drill := false
var power_grab := 0.0
var return_progress: Array[float] = []
var white_return_hold := 0.0
const WHITE_RETURN_HOLD := 0.22
var screen_size := Vector2(1440,720)
var side_extra := 0.0
var side_left_delta := 0.0
var side_right_delta := 0.0
var controls_slide := 0.0
var spin_tween := 0.0
const POWER_FILL = preload("res://assets/power_fill.svg")
var ball_sprites: Array[Sprite2D] = []
var return_sprites: Array[Sprite2D] = []
var hud_sprites: Array[Sprite2D] = []
var spin_layer: Node2D
var modal_layer: Node2D
var modal_progress := 0.0
var replay_pressed := false
var result_leave_pressed := false
var game_menu := GameMenu.CLOSED
var dropdown_progress := 0.0
var confirm_progress := 0.0
var replay_transition := false
var menu_pressed := ""
var menu_hover := false
var leaving_match := false
var seen_foul := 0
var notice_left := 0.0
var notice_text := ""
var notice_is_foul := false
var notice_message := ""
var notice_display_text := ""
var notice_display_kind := ""
var notice_slide := 0.0
var guide_layer: Node2D
var cue_layer: Node2D
var hand_layer: Node2D
const HAND_TEXTURE = preload("res://assets/ball_in_hand.svg")
const PICKUP_TEXTURE = preload("res://assets/white_pickup.svg")
var editor_mode := false
var match_mode := true
const Match = preload("res://scripts/international_match.gd")
const Computer = preload("res://scripts/computer_player.gd")
const COMPUTER_AVATAR = preload("res://assets/computer_avatar.svg")
var computer_mode := false
var computer_level := 5
var best_of := 0
var ai := Computer.new()
var ai_stage := ""
var ai_elapsed := 0.0
var ai_plan: Dictionary = {}
var ai_initial_angle := 0.0
var referee := Match.new()
var pending_respots: Array[int] = []
var last_clock_second := -1
var palette_yellow := false
var selected_number := -1
var palette_sprites: Array[Sprite2D] = []
var cloth_grain: ImageTexture
var cue_shadow_texture: ImageTexture
var table_sprite: Sprite2D
var background_layer: Node2D
const World3DRenderer = preload("res://scripts/table_world_3d.gd")
var spatial_renderer: Node2D
var use_spatial := false
const TABLE_MATERIAL = preload("res://assets/table_material.gdshader")
const WHITE_SETUP_RECT := Rect2(960,19.5,72,29.5)

func _ready() -> void:
	# One-shot scene setup. Direct practice/test scenes default to local play.
	if get_tree().has_meta("match_setup"):
		var setup: Dictionary = get_tree().get_meta("match_setup")
		get_tree().remove_meta("match_setup")
		computer_mode = bool(setup.get("computer",false))
		computer_level = clampi(int(setup.get("difficulty",5)),1,10)
		var length := int(setup.get("best_of",3))
		best_of = length if computer_mode and length in [3,5,7,9,11] else (3 if computer_mode else 0)
	ai.level = computer_level
	font = ThemeDB.fallback_font
	# Use the same embedded face on Android and CI; narrow and weight it
	# for broadcast-style lettering rather than platform-dependent fonts.
	broadcast_font = FontVariation.new()
	broadcast_font.base_font = font
	broadcast_font.variation_transform = Transform2D(Vector2(1.0,0),Vector2(0,1),Vector2.ZERO)
	broadcast_font.variation_embolden = 0.12
	score_font = FontVariation.new()
	score_font.base_font = font
	score_font.variation_transform = Transform2D(Vector2(0.96,0),Vector2(0,1),Vector2.ZERO)
	score_font.variation_embolden = 0.65
	name_font = FontVariation.new()
	name_font.base_font = font
	name_font.variation_embolden = 0.90
	name_font.spacing_glyph = 0
	hud_alpha.resize(14)
	hud_alpha.fill(0.0)
	_make_cloth_grain()
	_make_cue_shadow()
	background_layer = Node2D.new()
	background_layer.z_index = -2
	add_child(background_layer)
	background_layer.draw.connect(_draw_background)
	table_sprite = Sprite2D.new()
	table_sprite.texture = TABLE_TEXTURE
	table_sprite.centered = false
	table_sprite.scale = Vector2(1280.0,720.0)/TABLE_TEXTURE.get_size()
	table_sprite.z_index = -1
	var table_mat := ShaderMaterial.new()
	table_mat.shader = TABLE_MATERIAL
	table_mat.set_shader_parameter("grain",cloth_grain)
	table_sprite.material = table_mat
	add_child(table_sprite)
	# Keep the legacy render path for headless regression tests and F4 comparison.
	if DisplayServer.get_name()!="headless":
		spatial_renderer = World3DRenderer.new()
		spatial_renderer.z_index = -1
		add_child(spatial_renderer)
		spatial_renderer.setup(sim,cloth_grain,CUE_LENGTH)
		use_spatial = true
		table_sprite.hide()
	for i in range(16):
		ball_sprites.append(_make_sphere())
	for i in range(16):
		return_sprites.append(_make_sphere())
	for i in range(14):
		hud_sprites.append(_make_sphere())
	for i in range(8):
		palette_sprites.append(_make_sphere())
	guide_layer = Node2D.new()
	guide_layer.z_index = 2
	add_child(guide_layer)
	guide_layer.draw.connect(_draw_guide)
	cue_layer = Node2D.new()
	cue_layer.z_index = 2
	add_child(cue_layer)
	cue_layer.draw.connect(_aim)
	hand_layer = Node2D.new()
	hand_layer.z_index = 3
	add_child(hand_layer)
	hand_layer.draw.connect(_draw_hand)
	spin_layer = Node2D.new()
	spin_layer.z_index = 3
	add_child(spin_layer)
	spin_layer.draw.connect(_draw_spin_layer)
	modal_layer = Node2D.new()
	modal_layer.z_index = 10
	add_child(modal_layer)
	modal_layer.draw.connect(_draw_match_overlays)
	get_viewport().size_changed.connect(_layout)
	_layout()
	if match_mode:
		referee.reset_frame(0)
	# Initialise native mesh transforms before the first render, even
	# when the newly launched game is paused before its first process tick.
	_sync_spheres()

func _layout() -> void:
	var viewport_size := get_viewport_rect().size
	var fit := minf(viewport_size.x/MATCH_CANVAS.x,viewport_size.y/MATCH_CANVAS.y) if match_mode else 1.0
	fit = maxf(fit,0.01)
	scale = Vector2.ONE*fit
	screen_size = viewport_size/fit
	position = (viewport_size-Vector2(1280,720)*fit)*0.5
	side_extra = maxf(0.0,(screen_size.x-1440.0)*0.5)
	var local_origin := (Vector2(1280,720)-screen_size)*0.5
	# Match controls have fixed physical clearance from the outer cabinet,
	# including their touch targets. Practice mode retains its test layout.
	if match_mode:
		side_left_delta = minf(34.0,(local_origin.x+CABINET_BOUNDS.position.x)*0.5+8.0)
		side_right_delta = maxf(-34.0,(local_origin.x+screen_size.x+CABINET_BOUNDS.end.x)*0.5-1296.0)
	else:
		side_left_delta = minf(86.0,screen_size.x*0.11-position.x+8.0)
		side_right_delta = maxf(-95.0,screen_size.x*0.89-position.x-1296.0)
	background_layer.queue_redraw()
	if spatial_renderer!=null:
		spatial_renderer.layout(screen_size)
	dirty = true

func _process(delta: float) -> void:
	# Local pass-and-play is paused while the menu is open, including an
	# in-flight shot, the shot clock and the referee's notification timer.
	if match_mode:
		var paused := game_menu!=GameMenu.CLOSED or dropdown_progress>0.0 or confirm_progress>0.0 or leaving_match or replay_transition
		_update_overlay_motion(delta)
		if paused:
			if dirty:
				_redraw_match()
			return
	if match_mode:
		_tick_match(delta)
	var target_slide := 1.0 if sim.moving() or not sim.balls[0].active or _white_pickup_visible() or _computer_turn() else 0.0
	var next_slide := move_toward(controls_slide,target_slide,delta*5.5)
	if next_slide != controls_slide:
		controls_slide = next_slide
		dirty = true
	var next_spin := move_toward(spin_tween,1.0 if spin_open else 0.0,delta*6.5)
	if next_spin!=spin_tween:
		spin_tween = next_spin
		dirty = true
	while return_progress.size()<sim.return_numbers.size():
		return_progress.append(-RETURN_DELAY*RETURN_SPEED)
	for i in range(return_progress.size()):
		if return_progress[i]<1.0:
			# The hidden channel starts only after the ball has fallen into it.
			var falling := false
			for ball in sim.balls:
				if ball.number==sim.return_numbers[i] and ball.drop>0.0:
					falling = true
					break
			if falling:
				continue
			var next := minf(1.0,return_progress[i]+delta*RETURN_SPEED)
			# Stagger multiple balls so they follow each other through the channel.
			if i>0 and return_progress[i-1]<0.42:
				next = minf(next,-0.001)
			return_progress[i] = next
			dirty = true
	frame_ms = lerpf(frame_ms,delta*1000.0,0.08)
	if delta>0.025:
		slow_frames += 1
	var was_moving := sim.moving()
	if stroke_left>0.0:
		stroke_left = maxf(0.0,stroke_left-delta)
		power = stroke_power*stroke_left/STROKE_TIME
		if stroke_left<=0.0:
			if sim.strike(stroke_direction,stroke_power,stroke_spin):
				if match_mode:
					referee.begin_shot(sim)
				break_placement = false
				ball_in_hand = false
			spin = Vector2.ZERO
			power = 0.0
		dirty = true
	if sim.moving():
		sim.advance(delta)
		dirty = true
	if match_mode and referee.phase==Match.Phase.SHOT and not sim.moving():
		pending_respots = referee.resolve(sim)
		_respot_match_objects()
		if referee.phase==Match.Phase.RECOVERY:
			_apply_match_placement()
		if referee.phase!=Match.Phase.AIM:
			_cancel_match_input()
	if was_moving and not sim.moving():
		trace_angle = INF
		dirty = true
	if not sim.moving() and not sim.balls[0].active and (not match_mode or referee.phase==Match.Phase.RECOVERY):
		var slot: int = sim.return_numbers.find(0)
		var ready := slot<0 # An escape recovery has no return animation.
		if slot>=0 and slot<return_progress.size() and return_progress[slot]>=1.0:
			white_return_hold += delta
			ready = white_return_hold>=WHITE_RETURN_HOLD
		if ready and sim.respot_white():
			if slot>=0 and slot<return_progress.size():
				return_progress.remove_at(slot)
			white_return_hold = 0.0
			break_placement = match_mode and referee.placement==2
			ball_in_hand = true
			hand_hint_consumed = false
			placing = false
			trace_angle = INF
			dirty = true
	if match_mode and referee.phase==Match.Phase.RECOVERY and sim.balls[0].active and pending_respots.is_empty():
		_apply_match_placement()
		referee.ready(referee.message)
	if match_mode:
		_update_computer(delta)
		_update_match_indicators(delta)
		_update_match_feedback(delta)
	if dirty or show_diagnostics:
		_redraw_match()

func _redraw_match() -> void:
	_sync_spheres()
	guide_layer.queue_redraw()
	cue_layer.queue_redraw()
	hand_layer.queue_redraw()
	spin_layer.queue_redraw()
	modal_layer.queue_redraw()
	queue_redraw()
	dirty = false

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and is_inside_tree() and get_tree().current_scene==self:
		_match_back()

func _match_back() -> void:
	if leaving_match:
		return
	if spin_open:
		spin_open = false
		pointer = -2
		gesture = ""
		dirty = true
		return
	if game_menu!=GameMenu.CLOSED:
		_set_game_menu(GameMenu.CLOSED)
	elif match_mode:
		# Android Back and Escape never abandon an unfinished frame.
		_set_game_menu(GameMenu.CONFIRM)
	else:
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func _set_game_menu(state: GameMenu) -> void:
	# Cancel only the current finger gesture. Keep committed strokes,
	# spin selection, ball positions, scores and the clock intact.
	if gesture=="power" and stroke_left<=0.0:
		power = 0.0
	pointer = -2
	gesture = ""
	replay_pressed = false
	result_leave_pressed = false
	menu_pressed = ""
	menu_hover = false
	game_menu = state
	dirty = true

func _leave_match() -> void:
	if leaving_match:
		return
	leaving_match = true
	game_menu = GameMenu.CLOSED
	dirty = true

func _match_menu_button() -> Rect2:
	var edge := (1280.0-screen_size.x)*0.5
	var centre_x := (edge+CABINET_BOUNDS.position.x)*0.5
	return Rect2(centre_x-29.0,15.0,58.0,58.0)

func _leave_dropdown() -> Rect2:
	var screen_left := (1280.0-screen_size.x)*0.5
	var button := _match_menu_button()
	var width := 132.0
	var x := clampf(button.get_center().x-width*0.5,screen_left+8.0,CABINET_BOUNDS.position.x-8.0-width)
	return Rect2(x,button.end.y+8.0,width,54.0)

func _menu_action_at(p: Vector2) -> String:
	if game_menu==GameMenu.CONFIRM:
		if confirm_progress<0.95:
			return ""
		if LEAVE_CANCEL.has_point(p):
			return "cancel"
		if LEAVE_CONFIRM.has_point(p):
			return "confirm"
		return ""
	if _match_menu_button().has_point(p):
		return "toggle"
	if game_menu==GameMenu.DROPDOWN:
		return "leave" if dropdown_progress>=0.95 and _leave_dropdown().has_point(p) else ("dismiss" if not _leave_dropdown().has_point(p) else "")
	return ""

func _finish_menu_action(action: String) -> void:
	match action:
		"toggle":
			_set_game_menu(GameMenu.DROPDOWN if game_menu==GameMenu.CLOSED else GameMenu.CLOSED)
		"leave":
			_set_game_menu(GameMenu.CONFIRM)
		"cancel","dismiss":
			_set_game_menu(GameMenu.CLOSED)
		"confirm":
			_leave_match()

func _input(event: InputEvent) -> void:
	dirty = true
	if event is InputEventScreenTouch:
		if event.pressed:
			_begin(event.index,to_local(event.position))
		else:
			_end(event.index,to_local(event.position),event.canceled)
	elif event is InputEventScreenDrag:
		_drag(event.index,to_local(event.position))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_begin(-1,to_local(event.position))
		else:
			_end(-1,to_local(event.position),false)
	elif event is InputEventMouseMotion:
		_drag(-1,to_local(event.position))
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_ESCAPE and match_mode:
			_match_back()
			return
		if game_menu!=GameMenu.CLOSED or leaving_match or _computer_turn():
			return
		if event.keycode == KEY_R and not match_mode:
			_reset()
		elif event.keycode == KEY_F3:
			show_diagnostics = not show_diagnostics
		elif event.keycode == KEY_F4 and spatial_renderer!=null:
			set_spatial_rendering(not use_spatial)
		elif not sim.moving() and not placing and pointer == -2:
			if event.keycode == KEY_LEFT:
				angle -= 0.002
			elif event.keycode == KEY_RIGHT:
				angle += 0.002

func set_spatial_rendering(enabled: bool) -> void:
	use_spatial = enabled and spatial_renderer!=null
	table_sprite.visible = not use_spatial
	if spatial_renderer!=null:
		spatial_renderer.visible = use_spatial
	dirty = true

func _menu_rect() -> Rect2:
	return Rect2(-8.0+side_left_delta-27.0,14,54,54)

func _spin_rect() -> Rect2:
	return Rect2(1296.0+side_right_delta-32.5,12,65,64) if editor_mode or match_mode else SPIN_RECT

func _reset_rect() -> Rect2:
	return Rect2(1296.0+side_right_delta-30.0,85,60,50) if editor_mode else RESET_RECT

func _begin(id: int,p: Vector2) -> void:
	if pointer != -2 or leaving_match or replay_transition:
		return
	if match_mode and game_menu==GameMenu.CLOSED and (dropdown_progress>0.0 or confirm_progress>0.0):
		return
	if match_mode and (game_menu!=GameMenu.CLOSED or (not spin_open and spin_tween<=0.0 and referee.phase!=Match.Phase.FRAME_OVER and _match_menu_button().has_point(p))):
		# All touches are captured by the open menu; none reach the cue.
		pointer = id
		gesture = "match_menu"
		menu_pressed = _menu_action_at(p)
		menu_hover = not menu_pressed.is_empty()
		dirty = true
		return
	if match_mode and referee.phase==Match.Phase.FRAME_OVER:
		if modal_progress>=0.95:
			if NEXT_FRAME.has_point(p):
				pointer = id
				gesture = "replay"
				replay_pressed = true
				dirty = true
			elif RESULT_LEAVE.has_point(p):
				pointer = id
				gesture = "result_leave"
				result_leave_pressed = true
				dirty = true
		return
	if _computer_turn():
		return
	if match_mode and _match_tap(p):
		return
	if match_mode and referee.phase!=Match.Phase.AIM:
		return
	if spin_open:
		pointer = id
		gesture = "spin"
		_set_spin(p)
		return
	if not match_mode and _menu_rect().has_point(p):
		editor_mode = not editor_mode
		selected_number = -1
		dirty = true
		return
	if editor_mode and not sim.moving() and sim.balls[0].active and stroke_left<=0.0:
		if WHITE_SETUP_RECT.has_point(p):
			selected_number = -1
			placing = true
			return
		if Rect2(622,19.5,92,29.5).has_point(p):
			palette_yellow = not palette_yellow
			selected_number = -1
			return
		if Rect2(725,19.5,106,29.5).has_point(p):
			drill = false
			_reset()
			return
		if Rect2(840,19.5,106,29.5).has_point(p):
			drill = true
			_reset()
			return
		if Rect2(120,18,465,33).has_point(p):
			var index := clampi(roundi((p.x-PALETTE_START)/PALETTE_STEP),0,7)
			selected_number = (index+9 if index<7 else 8) if palette_yellow else index+1
			pointer = id
			gesture = "editor_place"
			previous = p
			return
		if selected_number>=0 and AIM_RECT.has_point(p):
			pointer = id
			gesture = "editor_place"
			previous = p
			return
	if not match_mode and not editor_mode and _reset_rect().has_point(p):
		_reset()
		return
	if sim.moving() or not sim.balls[0].active or stroke_left>0.0:
		return
	if _spin_rect().has_point(p) and not placing:
		spin_open = true
		return
	pointer = id
	anchor = p
	previous = p
	travelled = 0.0
	if placing and AIM_RECT.has_point(p):
		gesture = "place"
	elif (break_placement or ball_in_hand) and p.distance_squared_to(sim.balls[0].pos)<=WHITE_PICKUP_RADIUS*WHITE_PICKUP_RADIUS:
		gesture = "white_drag"
		white_drag_offset = sim.balls[0].pos-p
	elif Rect2(POWER_RECT.position+Vector2(side_left_delta,0),POWER_RECT.size).has_point(p) and not placing:
		gesture = "power"
		power_grab = p.y-POWER_TOP
		power = 0.0
	elif Rect2(FINE_RECT.position+Vector2(side_right_delta,0),FINE_RECT.size).has_point(p) and not placing:
		gesture = "fine"
	elif not placing and (_cue_hit(p) or AIM_RECT.has_point(p)):
		gesture = "aim"
	else:
		pointer = -2

func _drag(id: int,p: Vector2) -> void:
	if pointer != id:
		return
	if gesture=="match_menu":
		menu_hover = not menu_pressed.is_empty() and _menu_action_at(p)==menu_pressed
		dirty = true
		return
	if gesture=="result_leave":
		result_leave_pressed = RESULT_LEAVE.has_point(p)
		dirty = true
		return
	if gesture=="replay":
		replay_pressed = NEXT_FRAME.has_point(p)
		dirty = true
		return
	if match_mode and referee.phase!=Match.Phase.AIM:
		return
	if gesture == "spin":
		_set_spin(p)
		return
	if gesture == "editor_place":
		previous = p
		return
	travelled += p.distance_to(previous)
	if gesture == "white_drag":
		var destination := p+white_drag_offset
		var limit_x := Physics.BAULK if break_placement else Physics.RIGHT-Physics.WHITE_RADIUS-0.01
		destination.x = clampf(destination.x,Physics.LEFT+Physics.WHITE_RADIUS+0.01,limit_x)
		destination.y = clampf(destination.y,Physics.TOP+Physics.WHITE_RADIUS+0.01,Physics.BOTTOM-Physics.WHITE_RADIUS-0.01)
		var before: Vector2 = sim.balls[0].pos
		if sim.place_white(destination):
			if before.distance_squared_to(destination)>0.0001:
				hand_hint_consumed = true
			trace_angle = INF
			dirty = true
	elif gesture == "fine":
		angle += (p.y-previous.y)*0.00050
		wheel_offset = fposmod(wheel_offset+p.y-previous.y,8.125)
	elif gesture == "power":
		power = clampf((p.y-POWER_TOP-power_grab)/POWER_TRAVEL,0.0,1.0)
	elif gesture == "aim":
		var origin: Vector2 = sim.balls[0].pos
		var before := previous-origin
		var after := p-origin
		if before.length()>18.0 and after.length()>18.0:
			angle += before.angle_to(after)*0.82
	previous = p

func _end(id: int,p: Vector2,cancelled: bool) -> void:
	if pointer != id:
		return
	if gesture=="match_menu":
		var action := menu_pressed if not cancelled and _menu_action_at(p)==menu_pressed else ""
		pointer = -2
		gesture = ""
		menu_pressed = ""
		menu_hover = false
		_finish_menu_action(action)
		dirty = true
		return
	if gesture=="result_leave":
		var leave := not cancelled and RESULT_LEAVE.has_point(p) and referee.phase==Match.Phase.FRAME_OVER
		pointer = -2
		gesture = ""
		result_leave_pressed = false
		if leave:
			_leave_match()
		dirty = true
		return
	if gesture=="replay":
		var replay := not cancelled and NEXT_FRAME.has_point(p) and referee.phase==Match.Phase.FRAME_OVER
		pointer = -2
		gesture = ""
		replay_pressed = false
		if replay:
			replay_transition = true
		dirty = true
		return
	if match_mode and referee.phase!=Match.Phase.AIM:
		_cancel_match_input()
		return
	if gesture == "editor_place":
		if not cancelled and AIM_RECT.has_point(p):
			var slot: int = sim.return_numbers.find(selected_number)
			if sim.place_object(selected_number,p):
				if slot>=0 and slot<return_progress.size():
					return_progress.remove_at(slot)
				selected_number = -1
				trace_angle = INF
		pointer = -2
		gesture = ""
		return
	if gesture == "spin":
		if not cancelled:
			_set_spin(p)
		spin_open = false
		pointer = -2
		gesture = ""
		return
	if not cancelled:
		_drag(id,p)
		if gesture == "power" and power>0.012 and travelled>5.0 and (not match_mode or _match_can_shoot()):
			stroke_power = power
			stroke_spin = spin
			stroke_direction = Vector2.from_angle(angle)
			stroke_left = STROKE_TIME
		elif gesture == "aim" and travelled<9:
			var offset: Vector2 = p-sim.balls[0].pos
			if offset.length()>15:
				angle = offset.angle()
		elif gesture == "place" and sim.place_white(p):
			placing = false
			break_placement = false
			ball_in_hand = false
			trace_angle = INF
	pointer = -2
	if stroke_left<=0.0:
		power = 0.0
	gesture = ""

func _power_cue_source(visible_height: float) -> Rect2:
	var fraction := clampf(visible_height/(POWER_BOTTOM-POWER_TOP),0.0,1.0)
	return Rect2(0.0,0.0,float(POWER_CUE.get_width()),float(POWER_CUE.get_height())*POWER_SHAFT_FRACTION*fraction)

func _cue_hit(p: Vector2) -> bool:
	var dir := Vector2.from_angle(angle)
	var tip: Vector2 = sim.balls[0].pos-dir*(Physics.WHITE_RADIUS+6.0)
	var butt := tip-dir*CUE_LENGTH
	var nearest := Geometry2D.get_closest_point_to_segment(p,tip,butt)
	return p.distance_squared_to(nearest)<=24.0*24.0

func _set_spin(p: Vector2) -> void:
	var offset := p-SPIN_CENTER
	if offset.length()<=SPIN_RADIUS*1.25:
		spin = (offset/SPIN_RADIUS).limit_length(0.87)

func _reset() -> void:
	ai.reset()
	ai_stage = ""
	ai_elapsed = 0.0
	ai_plan = {}
	game_menu = GameMenu.CLOSED
	dropdown_progress = 0.0
	confirm_progress = 0.0
	replay_transition = false
	menu_pressed = ""
	menu_hover = false
	leaving_match = false
	modal_progress = 0.0
	replay_pressed = false
	result_leave_pressed = false
	notice_text = ""
	notice_message = ""
	notice_display_text = ""
	notice_display_kind = ""
	notice_slide = 0.0
	notice_left = 0.0
	notice_is_foul = false
	seen_foul = referee.foul_serial
	hud_groups = [-1,-1]
	hud_alpha.fill(0.0)
	hud_black_alpha = [0.0,0.0]
	controls_slide = 0.0
	spin_tween = 0.0
	dirty = true
	return_progress.clear()
	white_return_hold = 0.0
	selected_number = -1
	if drill:
		sim.empty_table()
	else:
		sim.rack()
	stroke_left = 0.0
	trace_angle = INF
	spin = Vector2.ZERO
	spin_open = false
	angle = 0.0
	power = 0.0
	placing = false
	break_placement = not drill
	ball_in_hand = false
	hand_hint_consumed = false
	pointer = -2
	gesture = ""

func _label(p: Vector2,s: String,size: int=20,color: Color=TEXT) -> void:
	draw_string(font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func _panel(rect: Rect2,color: Color,rounding: int=12,border: Color=Color.TRANSPARENT) -> void:
	var key := str(color)+str(rounding)+str(border)
	if not style_cache.has(key):
		var style := StyleBoxFlat.new()
		style.bg_color = color
		style.set_corner_radius_all(rounding)
		style.set_border_width_all(1)
		style.border_color = border
		style_cache[key] = style
	draw_style_box(style_cache[key],rect)

func _draw() -> void:
	if font == null:
		return
	if not editor_mode and not match_mode:
		draw_texture_rect_region(UI_TEXTURE,Rect2(-80,0,1440,54),Rect2(0,0,UI_TEXTURE.get_width(),UI_TEXTURE.get_height()*76.0/720.0))
	_draw_return()
	if not use_spatial:
		_draw_break_zone()
		_draw_pickup()
		_draw_cue_shadow()
		for ball in sim.balls:
			if ball.active:
				_ball_shadow(sim.render_position(ball),ball.radius,1.0)
	_hud()
	if editor_mode and selected_number>=0 and gesture=="editor_place" and AIM_RECT.has_point(previous):
		draw_circle(previous,Physics.RADIUS,Color(1.0,1.0,1.0,0.4),false,2.0,true)
	if placing:
		_label(Vector2(447,641),"Tap to place the white",17)
		if gesture == "place":
			draw_circle(previous,Physics.WHITE_RADIUS,Color(1,1,1,0.65) if sim.can_place_white(previous) else Color(1,0.2,0.2,0.6))
	if show_diagnostics and not spin_open:
		_label(Vector2(180,674),"%d FPS  •  %.1f ms  •  slow %d" % [Engine.get_frames_per_second(),frame_ms,slow_frames],15)
		_label(Vector2(180,692),"%.0f%% / %.2f lengths / %.2fs" % [sim.last_power*100.0,sim.shot_distance/960.0,sim.shot_time],12)

# Break placement remains active until a shot is actually struck.
func _placement_available() -> bool:
	return not _computer_turn() and (not match_mode or referee.phase==Match.Phase.AIM) and (break_placement or ball_in_hand) and sim.balls[0].active and not sim.moving() and stroke_left<=0.0 and not placing and not spin_open and spin_tween<0.01 and selected_number<0

func _hand_visible() -> bool:
	return _placement_available() and pointer==-2 and not hand_hint_consumed

func _white_pickup_visible() -> bool:
	return _placement_available() and pointer!=-2 and gesture=="white_drag"

func _break_zone_visible() -> bool:
	return break_placement and _white_pickup_visible()

func _break_zone() -> Rect2:
	# The centre of the white is constrained to these limits by _drag.
	var r := Physics.WHITE_RADIUS+0.01
	return Rect2(Physics.LEFT+r,Physics.TOP+r,Physics.BAULK-Physics.LEFT-r,Physics.BOTTOM-Physics.TOP-2.0*r)

func _draw_break_zone() -> void:
	if not _break_zone_visible():
		return
	# The wash describes the legal baulk surface, not the inset centre
	# clamp. Keep the normal painted baulk line and no added border.
	var surface := Rect2(Physics.LEFT,Physics.TOP,Physics.BAULK-Physics.LEFT,Physics.BOTTOM-Physics.TOP)
	_panel(surface,Color(0.90,0.97,1.0,0.24),8)

func _draw_pickup() -> void:
	if not _white_pickup_visible():
		return
	var p: Vector2 = sim.balls[0].pos
	var radius := Physics.WHITE_RADIUS*5.5
	draw_texture_rect(PICKUP_TEXTURE,Rect2(p-Vector2.ONE*radius,Vector2.ONE*radius*2.0),false)

func _draw_hand() -> void:
	var p: Vector2 = sim.balls[0].pos
	if _white_pickup_visible():
		# A small reference marker remains on the real, unscaled white.
		hand_layer.draw_circle(p,2.3,Color(0.79,0.18,0.20,0.84),true,-1,true)
	elif _hand_visible():
		hand_layer.draw_texture_rect(HAND_TEXTURE,Rect2(p+Vector2(-7,-16),Vector2(41,39.54)),false)

# Project the elevated cue onto the bed, clipped to the playing rectangle.
# Soft layered penumbra; no shadow over the UI or through a pocket.
func _draw_cue_shadow() -> void:
	if sim.moving() or not sim.balls[0].active or placing or gesture=="white_drag" or spin_open:
		return
	var dir := Vector2.from_angle(angle)
	var tip: Vector2 = sim.balls[0].pos-dir*(Physics.WHITE_RADIUS+(6.0 if stroke_left<=0.0 else 0.0)+power*240.0)
	var a := tip+Vector2(3.0,4.0)
	var b := tip-dir*CUE_LENGTH+Vector2(8.0,11.0)
	var d := b-a
	var low := 0.0
	var high := 1.0
	var inset := 11.0
	for axis in range(2):
		var mn := (Physics.LEFT if axis==0 else Physics.TOP)+inset
		var mx := (Physics.RIGHT if axis==0 else Physics.BOTTOM)-inset
		if absf(d[axis])<0.00001:
			if a[axis]<mn or a[axis]>mx:
				return
		else:
			var t0 := (mn-a[axis])/d[axis]
			var t1 := (mx-a[axis])/d[axis]
			low = maxf(low,minf(t0,t1))
			high = minf(high,maxf(t0,t1))
	if high<=low:
		return
	var start := a+d*low
	var finish := a+d*high
	var projected := finish-start
	draw_set_transform(start,projected.angle()-PI*0.5,Vector2.ONE)
	draw_texture_rect_region(cue_shadow_texture,Rect2(-11.0,0.0,22.0,projected.length()),Rect2(0.0,low*256.0,64.0,(high-low)*256.0))
	draw_set_transform(Vector2.ZERO)

func _make_cue_shadow() -> void:
	var image := Image.create(64,256,false,Image.FORMAT_RGBA8)
	for y in range(256):
		var t := float(y)/255.0
		var end_fade := smoothstep(0.0,0.025,t)*(1.0-smoothstep(0.975,1.0,t))
		for x in range(64):
			var u := float(x)/63.0*2.0-1.0
			var sigma := lerpf(0.19,0.36,t)
			var a := exp(-0.5*pow(u/sigma,2.0))*lerpf(0.31,0.23,t)*end_fade*(1.0-smoothstep(0.8,1.0,absf(u)))
			image.set_pixel(x,y,Color(0.025,0.06,0.075,a))
	cue_shadow_texture = ImageTexture.create_from_image(image)

func _draw_return() -> void:
	var rect := _return_rect()
	draw_texture_rect(MATCH_RETURN_TEXTURE if match_mode else RETURN_TEXTURE,rect,false)
	# Contact shadows inside the return well, under the same rolling sprites.
	for i in range(mini(return_progress.size(),sim.return_numbers.size())):
		if return_progress[i]<0.0:
			continue
		var radius := _return_radius(sim.return_numbers[i])
		var destination := _return_destination(i)
		var entrance := _return_entrance(radius)
		var location := entrance.lerp(destination,1.0-pow(1.0-return_progress[i],1.7))
		var size := Vector2(radius*2.0,radius*1.4)
		draw_texture_rect(BALL_SHADOW,Rect2(location+Vector2(0.0,radius*0.24)-size*0.5,size),false,Color(1,1,1,0.72))

func _make_sphere() -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = BALL_TEXTURES[0]
	var material := ShaderMaterial.new()
	material.shader = SPHERE_SHADER
	material.set_shader_parameter("numbers",NUMBERS)
	sprite.material = material
	sprite.z_index = 1
	sprite.hide()
	add_child(sprite)
	return sprite

func _sphere(sprite: Sprite2D,p: Vector2,r: float,kind: int,number: int,rotation: Basis,opacity: float=1.0) -> void:
	sprite.position = p
	sprite.scale = Vector2.ONE*(r*2.0+1.0)/float(sprite.texture.get_width())
	sprite.modulate = Color(1,1,1,opacity)
	var material := sprite.material as ShaderMaterial
	material.set_shader_parameter("ball_kind",kind)
	material.set_shader_parameter("ball_number",float(number))
	material.set_shader_parameter("axis_x",rotation.x)
	material.set_shader_parameter("axis_y",rotation.y)
	material.set_shader_parameter("axis_z",rotation.z)
	material.set_shader_parameter("pocket_clip",Vector3(0.0,0.0,-1.0))
	material.set_shader_parameter("pocket_slate_plane",2.0)
	material.set_shader_parameter("pocket_mouth",Vector2.ZERO)
	material.set_shader_parameter("pocket_mouth_width",0.0)
	material.set_shader_parameter("pocket_allow_mouth",false)
	material.set_shader_parameter("chute_clip",Vector3(0.0,0.0,2.0))
	sprite.show()

func _return_rect() -> Rect2:
	return MATCH_RETURN if match_mode else RETURN_RECT

func _return_entrance(radius: float) -> Vector2:
	var rect := _return_rect()
	return Vector2(rect.position.x+RETURN_INSET+radius,rect.get_center().y)

func _return_radius(number: int) -> float:
	var radius := Physics.WHITE_RADIUS if number==0 else Physics.RADIUS
	return radius*0.95 if match_mode else radius

func _return_destination(index: int) -> Vector2:
	# Capsule ends follow the ball radius, with no rectangular gaps.
	var rect := _return_rect()
	var x := rect.end.x-RETURN_INSET
	for i in range(index):
		x -= 2.0*_return_radius(sim.return_numbers[i])
	return Vector2(x-_return_radius(sim.return_numbers[index]),rect.get_center().y)

func _sync_spheres() -> void:
	var index := 0
	for ball in sim.balls:
		var sprite := ball_sprites[index]
		if ball.active:
			_sphere(sprite,sim.render_position(ball),ball.radius,ball.kind,ball.number,ball.orientation)
		elif ball.drop>0.0:
			# Render depth, not an easing timer. A top-down camera sees
			# only a modest size change as the ball falls into the liner.
			var depth: float = maxf(0.0,ball.drop_depth)
			var apparent_radius: float = ball.radius*720.0/(720.0+depth)
			_sphere(sprite,ball.pos,apparent_radius,ball.kind,ball.number,ball.orientation)
			# Keep opaque resin visible inside the pocket. The slate lip,
			# rather than an opacity tween, hides the ball as it rolls under.
			var light := lerpf(1.0,0.76,smoothstep(0.0,Physics.POCKET_FLOOR_DEPTH,depth))
			sprite.modulate = Color(light,light,light,1.0)
			var material := sprite.material as ShaderMaterial
			var clip_offset: Vector2 = (ball.pos-ball.drop_target)/(apparent_radius+0.5)
			var opening_radius := Physics.pocket_opening(ball.drop_target)
			material.set_shader_parameter("pocket_clip",Vector3(clip_offset.x,clip_offset.y,opening_radius/(apparent_radius+0.5)))
			var inward := Physics._pocket_inward(ball.drop_target)
			var scale_px := apparent_radius+0.5
			var mouth_width: float = Physics.SIDE_GATE+ball.radius if absf(ball.drop_target.x-Physics.CENTRE.x)<1.0 else Physics.CORNER_THROAT_HALF_WIDTH
			# Only the above-slate portion of a ball still crossing the throat
			# may extend beyond the circular aperture. Once the ball fits
			# within the well, it must never reappear over the cloth.
			var crossing_throat: bool = ball.pos.distance_to(ball.drop_target)>Physics.pocket_centre_limit(ball)
			var above_mouth: bool = ball.drop_stage==0 and crossing_throat and (ball.drop_wall_hits==0 or ball.drop_depth<=0.0) and depth<ball.radius
			material.set_shader_parameter("pocket_slate_plane",depth/ball.radius-1.0)
			material.set_shader_parameter("pocket_mouth",inward)
			material.set_shader_parameter("pocket_mouth_width",mouth_width/(apparent_radius+0.5))
			material.set_shader_parameter("pocket_allow_mouth",above_mouth)
			if ball.drop_stage==2:
				var lip: float = (opening_radius*0.82-(ball.pos-ball.drop_target).dot(inward))/(apparent_radius+0.5)
				material.set_shader_parameter("chute_clip",Vector3(inward.x,inward.y,lip))
		else:
			sprite.hide()
		index += 1
	if use_spatial:
		spatial_renderer.sync(self)
		for legacy in ball_sprites:
			legacy.hide()
	for i in range(return_sprites.size()):
		var sprite := return_sprites[i]
		if i>=return_progress.size() or i>=sim.return_numbers.size() or return_progress[i]<0.0:
			sprite.hide()
			continue
		var t := return_progress[i]
		var number: int = sim.return_numbers[i]
		var kind := Physics.Kind.WHITE if number==0 else (Physics.Kind.BLACK if number==8 else (Physics.Kind.RED if number<8 else Physics.Kind.YELLOW))
		var radius := _return_radius(number)
		var destination := _return_destination(i)
		var entrance := _return_entrance(radius)
		var ease := 1.0-pow(1.0-t,1.7)
		var location := entrance.lerp(destination,ease)
		_sphere(sprite,location,radius,kind,number,Basis(Vector3.UP,(location.x-entrance.x)/radius))
	for sprite in palette_sprites:
		sprite.hide()
	for sprite in hud_sprites:
		sprite.hide()
	if match_mode:
		_sync_match_balls()
		return
	if editor_mode:
		for i in range(8):
			var number := (i+9 if i<7 else 8) if palette_yellow else i+1
			var kind := Physics.Kind.BLACK if number==8 else (Physics.Kind.RED if number<8 else Physics.Kind.YELLOW)
			_sphere(palette_sprites[i],Vector2(PALETTE_START+i*PALETTE_STEP,PALETTE_Y),13.0,kind,number,Basis.IDENTITY)
		return
	var red_index := 0
	var yellow_index := 0
	for ball in sim.balls:
		if not ball.active:
			continue
		if ball.kind == Physics.Kind.RED:
			_sphere(hud_sprites[red_index],Vector2(144+red_index*26,37),7,ball.kind,ball.number,Basis.IDENTITY)
			red_index += 1
		elif ball.kind == Physics.Kind.YELLOW:
			_sphere(hud_sprites[7+yellow_index],Vector2(817+yellow_index*26,37),7,ball.kind,ball.number,Basis.IDENTITY)
			yellow_index += 1

func _ball_shadow(p: Vector2,r: float,opacity: float) -> void:
	# Broad penumbra follows the common upper-left light; the tight,
	# centred contact patch anchors the sphere to the cloth.
	var broad := Vector2(r*2.76,r*2.62)
	var contact := Vector2(r*1.94,r*1.76)
	draw_texture_rect(BALL_SHADOW,Rect2(p+Vector2(r*0.30,r*0.40)-broad*0.5,broad),false,Color(1,1,1,opacity*0.70))
	draw_texture_rect(BALL_SHADOW,Rect2(p+Vector2(r*0.13,r*0.29)-contact*0.5,contact),false,Color(1,1,1,opacity*0.88))

func _draw_background() -> void:
	background_layer.draw_texture_rect(BACKGROUND_TEXTURE,Rect2((Vector2(1280,720)-screen_size)*0.5,screen_size),false)

func _make_cloth_grain() -> void:
	# Noise is cached once and applied continuously to the table texture by material.
	var image := Image.create(128,128,false,Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4185
	for y in range(128):
		for x in range(128):
			var v := rng.randf()
			image.set_pixel(x,y,Color(v,v,v))
	image.generate_mipmaps()
	cloth_grain = ImageTexture.create_from_image(image)

func _ball(p: Vector2,r: float,kind: int,rotation: Basis=Basis.IDENTITY,opacity: float=1.0) -> void:
	var size := Vector2.ONE*r*2.0
	var tint := Color(1,1,1,opacity)
	draw_texture_rect(BALL_SHADOW,Rect2(p-size*0.61+Vector2(r*0.17,r*0.24),size*1.22),false,tint)
	draw_texture_rect(BALL_TEXTURES[kind],Rect2(p-size*0.5,size),false,tint)
	if kind == Physics.Kind.WHITE:
		for normal in [Vector3.RIGHT,Vector3.LEFT,Vector3.UP,Vector3.DOWN,Vector3.FORWARD,Vector3.BACK]:
			_mark(p,r,rotation*normal,Color(0.05,0.20,0.53,opacity),0.17)
	elif kind == Physics.Kind.BLACK:
		for normal in [Vector3.BACK,Vector3.FORWARD]:
			var n: Vector3 = rotation*normal
			_mark(p,r,n,Color(0.95,0.94,0.87,opacity),0.43)
			if n.z>0.66 and r>7:
				var centre := p+Vector2(n.x,n.y)*r
				_label(centre+Vector2(-r*0.22,r*0.24),"8",maxi(8,roundi(r*0.76)),Color(0.03,0.04,0.05,opacity))


func _mark(p: Vector2,r: float,n: Vector3,color: Color,ratio: float) -> void:
	if n.z<ratio:
		return
	var centre := p+Vector2(n.x,n.y)*r
	var along := Vector2(n.x,n.y).normalized()
	if along.is_zero_approx():
		along = Vector2.RIGHT
	var across := along.orthogonal()
	var points := PackedVector2Array()
	for i in range(16):
		var a := TAU*i/16.0
		points.append(centre+(along*cos(a)*n.z+across*sin(a))*r*ratio)
	draw_colored_polygon(points,color)

func _draw_spin_layer() -> void:
	if spin_tween<=0.0:
		return
	var t := smoothstep(0.0,1.0,spin_tween)
	spin_layer.draw_rect(Rect2((Vector2(1280,720)-screen_size)*0.5,screen_size),Color(0.01,0.02,0.035,0.76*t))
	var centre := _spin_rect().get_center().lerp(SPIN_CENTER,t)
	var radius := lerpf(27.0 if match_mode else 23.0,SPIN_RADIUS,t)
	var size := Vector2.ONE*radius*2.0
	spin_layer.draw_texture_rect(BALL_SHADOW,Rect2(centre-size*0.58+Vector2(5,12),size*1.16),false)
	spin_layer.draw_texture_rect(MATCH_SPIN_TEXTURE if match_mode else SPIN_TEXTURE,Rect2(centre-size*0.5,size),false)
	if match_mode:
		_draw_spin_marker(spin_layer,centre+spin*radius,lerpf(4.5,27.0,t),lerpf(2.2,7.5,t))
	else:
		spin_layer.draw_arc(centre+spin*radius,lerpf(4.5,31.0,t),0,TAU,80,Color("#ef2335"),lerpf(2.4,9.0,t),true)
	if t>0.8:
		var face: Font = name_font if match_mode else font
		var label_width := face.get_string_size("CUE SPIN",HORIZONTAL_ALIGNMENT_LEFT,-1,22).x
		spin_layer.draw_string(face,Vector2(640-label_width*0.5,84),"CUE SPIN",HORIZONTAL_ALIGNMENT_LEFT,-1,22,Color(1,1,1,t))

func _draw_spin_marker(layer: Node2D, at: Vector2, radius: float, weight: float) -> void:
	# Contact point remains an overlay, not a mark baked into the resin.
	layer.draw_arc(at+Vector2(0,weight*0.16),radius,0,TAU,80,Color(0.22,0.025,0.04,0.45),weight+0.9,true)
	layer.draw_arc(at,radius,0,TAU,80,Color("#b81528"),weight,true)
	layer.draw_arc(at,radius-weight*0.10,PI,TAU,40,Color("#f75a61"),maxf(0.8,weight*0.28),true)

func _aim() -> void:
	if use_spatial:
		return
	if match_mode and referee.phase!=Match.Phase.AIM:
		return
	if sim.moving() or not sim.balls[0].active or placing or gesture=="white_drag" or spin_open:
		return
	var origin: Vector2 = sim.balls[0].pos
	var dir := Vector2.from_angle(angle)
	var tip := origin-dir*(Physics.WHITE_RADIUS+(6.0 if stroke_left<=0.0 else 0.0)+power*240.0)
	# Share the power-bar artwork. Its tip is at the top; rotate the
	# vertical texture so the shaft extends backwards from the cue tip.
	var cue_width := CUE_LENGTH * float(POWER_CUE.get_width()) / float(POWER_CUE.get_height())
	cue_layer.draw_set_transform(tip,angle+PI*0.5,Vector2.ONE)
	cue_layer.draw_texture_rect(POWER_CUE,Rect2(-cue_width*0.5,0.0,cue_width,CUE_LENGTH),false)
	cue_layer.draw_set_transform(Vector2.ZERO)

func _draw_guide() -> void:
	if _computer_turn() and ai_stage!="aim":
		return
	if match_mode and referee.phase!=Match.Phase.AIM:
		return
	if sim.moving() or not sim.balls[0].active or placing or gesture=="white_drag" or stroke_left>0.0 or spin_open or selected_number>=0:
		return
	var origin: Vector2 = sim.balls[0].pos
	var dir := Vector2.from_angle(angle)
	if trace_angle != angle or trace_origin != origin:
		cached_trace = sim.trace(dir)
		trace_angle = angle
		trace_origin = origin
	var target: Vector2 = cached_trace["point"]
	_guide_line(origin,target)
	if match_mode and referee.illegal_aim(sim,cached_trace["ball"],dir):
		# Warning only; the real referee decides after the shot settles.
		var r := Physics.WHITE_RADIUS
		var warning := Color("#ff4b4b")
		guide_layer.draw_circle(target,r,Color(0.14,0.04,0.05,0.42),true,-1,true)
		guide_layer.draw_arc(target,r,0,TAU,48,Color("#11181e"),5.0,true)
		guide_layer.draw_arc(target,r,0,TAU,48,warning,3.1,true)
		var slash := Vector2(0.707,-0.707)*r*0.86
		guide_layer.draw_line(target-slash,target+slash,Color("#11181e"),5.1,true)
		guide_layer.draw_line(target-slash,target+slash,warning,3.2,true)
		return
	guide_layer.draw_arc(target,Physics.WHITE_RADIUS,0,TAU,48,Color(0.04,0.07,0.08,0.68),3.4,true)
	guide_layer.draw_arc(target,Physics.WHITE_RADIUS,0,TAU,48,Color(1,1,1,0.92),1.8,true)
	if cached_trace["ball"]>=0:
		var hit: Vector2 = sim.balls[cached_trace["ball"]].pos
		var outgoing := (hit-target).normalized()
		var tangent := dir-outgoing*dir.dot(outgoing)
		var object_length := lerpf(32.0,100.0,clampf(dir.dot(outgoing),0.0,1.0))
		_guide_line(hit,hit+outgoing*object_length)
		if tangent.length()>0.03:
			_guide_line(target,target+tangent.normalized()*lerpf(32.0,100.0,tangent.length()))

func _guide_line(a: Vector2,b: Vector2) -> void:
	if a.distance_squared_to(b)<1.0:
		return
	guide_layer.draw_line(a,b,Color(0.04,0.07,0.08,0.64),3.6,true)
	guide_layer.draw_circle(b,1.8,Color(0.04,0.07,0.08,0.64),true,-1,true)
	guide_layer.draw_line(a,b,Color(1,1,1,0.92),1.8,true)
	guide_layer.draw_circle(b,0.9,Color(1,1,1,0.92),true,-1,true)

func _center_label(p: Vector2,s: String,size: int,color: Color=TEXT) -> void:
	var w := font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	_label(p-Vector2(w*0.5,0),s,size,color)

func _hud() -> void:
	var left_shift := side_left_delta-controls_slide*(screen_size.x*0.12+75.0)
	var right_shift := side_right_delta+controls_slide*(screen_size.x*0.12+75.0)
	draw_texture_rect(MATCH_POWER_TEXTURE if match_mode else SIDE_LEFT,Rect2(-34+left_shift,174,52,402),false)
	draw_texture_rect(MATCH_AIM_TEXTURE if match_mode else SIDE_RIGHT,Rect2(1260+right_shift,151,72,440),false)
	if match_mode:
		_draw_match_hud()
	elif editor_mode:
		draw_texture_rect(EDITOR_TEXTURE,EDITOR_RECT,false)
		_center_label(Vector2(640,14),"Tap or drag the balls to set up a shot",13,Color("#dddde3"))
		_center_label(Vector2(668,39),"9 – 15" if palette_yellow else "1 – 8",13)
		_center_label(Vector2(778,39),"RACK",13)
		_center_label(Vector2(893,39),"CLEAR",13)
		_panel(WHITE_SETUP_RECT,Color("#225d8b"),8,Color("#85b4cc"))
		_center_label(WHITE_SETUP_RECT.get_center()+Vector2(0,4),"WHITE",12)
		if selected_number>=0:
			var index := (selected_number-9 if selected_number!=8 else 7) if palette_yellow else selected_number-1
			draw_arc(Vector2(PALETTE_START+index*PALETTE_STEP,PALETTE_Y),15,0,TAU,36,Color("#f8db70"),2.5,true)
	else:
		_label(Vector2(130,21),"YOU",14)
		_label(Vector2(804,21),"PRACTICE",14)
		_center_label(Vector2(612,22),"BREAK & DISH",14,Color("#f5e4ba"))
		_center_label(Vector2(612,40),"FREE PLAY",11,Color("#b8c9dc"))
	if match_mode:
		_draw_match_menu_button()
	else:
		var menu := _menu_rect()
		_panel(menu,Color("#2588c7") if editor_mode else Color("#263e55"),10,Color("#b1b8c7"))
		for i in range(3):
			var y := menu.position.y+15.0+i*12.0
			draw_line(Vector2(menu.position.x+13.0,y),Vector2(menu.end.x-13.0,y),Color.WHITE,3,true)
	var spin_centre := _spin_rect().get_center()
	if match_mode:
		draw_texture_rect(MATCH_SPIN_BEZEL,Rect2(spin_centre-Vector2.ONE*35.0,Vector2.ONE*70.0),false)
	elif editor_mode:
		draw_circle(spin_centre+Vector2(0,2),34,Color("#090d16"),true,-1,true)
		draw_circle(spin_centre,32,Color("#8c8996"),true,-1,true)
		draw_circle(spin_centre,30,Color("#252630"),true,-1,true)
	var spin_size := 27.0 if editor_mode or match_mode else 19.0
	draw_texture_rect(MATCH_SPIN_TEXTURE if match_mode else SPIN_TEXTURE,Rect2(spin_centre-Vector2.ONE*spin_size,Vector2.ONE*spin_size*2.0),false)
	if match_mode:
		_draw_spin_marker(self,spin_centre+spin*(spin_size-1.0),4.5,2.2)
	else:
		draw_arc(spin_centre+spin*(spin_size-1.0),4.5,0,TAU,24,Color("#dd2638"),2.4,true)
	# The static shell and controls are textured once; only moving parts are drawn here.
	for i in range(48):
		var y := 176.0+fposmod(i*8.125+wheel_offset,390.0)
		var fade := clampf(minf(y-176.0,566.0-y)/48.0,0.0,1.0)
		var half_width := 15.0 if match_mode else (16.0 if i%5==0 else (11.0 if i%2==0 else 8.0))
		var wheel_x := 1229.0+AIM_SHIFT+right_shift
		draw_line(Vector2(wheel_x-half_width,y),Vector2(wheel_x+half_width,y),Color(0.035,0.055,0.07,fade*0.85),1.2,true)
		draw_line(Vector2(wheel_x-half_width,y+1.0),Vector2(wheel_x+half_width,y+1.0),Color(0.65,0.75,0.80,fade*(0.46 if match_mode else 0.34)),0.8,true)
	if match_mode:
		# Fixed reference line; the ruler scrolls with the original fine aim.
		var wheel_x := 1229.0+AIM_SHIFT+right_shift
		draw_line(Vector2(wheel_x-23,371),Vector2(wheel_x+23,371),Color(HUD_ACCENT,0.13),6.0,true)
		draw_line(Vector2(wheel_x-20,371),Vector2(wheel_x+20,371),HUD_ACCENT,2.0,true)
		draw_colored_polygon(PackedVector2Array([Vector2(wheel_x-27,367),Vector2(wheel_x-23,371),Vector2(wheel_x-27,375)]),HUD_ACCENT)
		draw_colored_polygon(PackedVector2Array([Vector2(wheel_x+27,367),Vector2(wheel_x+23,371),Vector2(wheel_x+27,375)]),HUD_ACCENT)
	var cue_y := POWER_TOP+POWER_TRAVEL*power
	var track_height := POWER_BOTTOM-POWER_TOP
	var track_rect := Rect2(49+POWER_SHIFT+left_shift,POWER_TOP,22,track_height)
	# Restore the original smoothly illuminated full-length power track.
	# The revised outer housing remains, but there is no segmented fill.
	var brightness := lerpf(0.23,1.0,sqrt(power))
	draw_texture_rect(POWER_FILL,track_rect,false,Color(brightness,brightness,brightness))
	var cue_rect := Rect2(51+POWER_SHIFT+left_shift,cue_y,17,track_height)
	var visible_height := minf(track_height,maxf(0.0,POWER_BOTTOM-cue_y))
	if visible_height>0.0:
		draw_texture_rect_region(POWER_CUE,Rect2(cue_rect.position,Vector2(cue_rect.size.x,visible_height)),_power_cue_source(visible_height))

	if show_diagnostics:
		_center_label(Vector2(60+POWER_SHIFT+left_shift,604),"%d%%" % roundi(power*100.0),15,Color("#dfd5bd"))
	if not editor_mode and not match_mode:
		_center_label(Vector2(1195,37),"RESET",14)



func _cancel_match_input() -> void:
	pointer = -2
	gesture = ""
	power = 0.0
	spin = Vector2.ZERO
	spin_open = false
	stroke_left = 0.0
	dirty = true

func _update_overlay_motion(delta: float) -> void:
	var drop_next := UI.advance(dropdown_progress,game_menu==GameMenu.DROPDOWN,delta)
	var confirm_next := UI.advance(confirm_progress,game_menu==GameMenu.CONFIRM and not leaving_match,delta)
	if drop_next!=dropdown_progress or confirm_next!=confirm_progress:
		dropdown_progress = drop_next
		confirm_progress = confirm_next
		dirty = true
	if replay_transition:
		modal_progress = UI.advance(modal_progress,false,delta)
		dirty = true
		if modal_progress<=0.0:
			if _match_finished():
				referee.scores = [0,0]
				referee.reset_frame(0)
			else:
				referee.reset_frame(1-referee.breaker)
			_reset()
	if leaving_match and referee.phase==Match.Phase.FRAME_OVER and modal_progress>0.0:
		modal_progress = UI.advance(modal_progress,false,delta)
		dirty = true
	if leaving_match and confirm_progress<=0.0 and dropdown_progress<=0.0 and (referee.phase!=Match.Phase.FRAME_OVER or modal_progress<=0.0):
		var error := get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
		if error!=OK:
			leaving_match = false
			push_error("Could not return to main menu: %s" % error)

func _computer_turn() -> bool:
	return match_mode and computer_mode and referee.player==1 and referee.phase!=Match.Phase.FRAME_OVER

func _match_finished() -> bool:
	return best_of>0 and maxi(referee.scores[0],referee.scores[1])>=int((best_of+1)/2)

func _exit_tree() -> void:
	ai.reset()

func _update_computer(delta: float) -> void:
	if not _computer_turn() or referee.phase!=Match.Phase.AIM or sim.moving() or stroke_left>0.0 or not sim.balls[0].active or not pending_respots.is_empty():
		if not ai_stage.is_empty():
			ai.reset()
			ai_stage = ""
			ai_plan = {}
		return
	if ai_stage.is_empty():
		ai.level = computer_level
		ai.start(sim,referee)
		ai.start_async()
		ai_stage = "think"
		ai_elapsed = 0.0
		power = 0.0
		spin = Vector2.ZERO
		spin_open = false
		# Human gestures cannot carry across an AI visit.
		pointer = -2
		gesture = ""
		dirty = true
	ai_elapsed += delta
	if ai_stage=="think":
		var complete := ai.poll_search()
		# Never monopolise the clock or the rendering thread. Use the best
		# completed preview, or the geometric fallback if time is limited.
		if ai_elapsed<0.65 or (not complete and ai_elapsed<ai.search_seconds()+0.8 and referee.clock>5.0):
			return
		ai_plan = ai.choose()
		if ai_plan.is_empty():
			ai_stage = ""
			return
		if referee.placement>0:
			var at: Vector2 = ai_plan["origin"]
			if referee.placement!=2 or at.x<=Physics.BAULK:
				sim.place_white(at)
			trace_angle = INF
		ai_stage = "aim"
		ai_elapsed = 0.0
		ai_initial_angle = angle
		dirty = true
		return
	if ai_stage=="aim":
		var dir: Vector2 = ai_plan["direction"]
		var t := clampf(ai_elapsed/0.62,0.0,1.0)
		angle = lerp_angle(ai_initial_angle,dir.angle(),UI.ease(t))
		power = float(ai_plan["power"])*smoothstep(0.3,1.0,t)
		spin = ai_plan["spin"]
		dirty = true
		if t>=1.0:
			stroke_direction = dir
			stroke_power = ai_plan["power"]
			stroke_spin = ai_plan["spin"]
			stroke_left = STROKE_TIME
			ai.reset()
			ai_stage = ""
			ai_plan = {}

func _tick_match(delta: float) -> void:
	if referee.phase!=Match.Phase.AIM:
		return
	var second := ceili(referee.clock)
	dirty = true # Smooth shot-clock progress strip.
	if referee.tick(delta):
		_cancel_match_input()
		referee.timeout()
		if referee.phase==Match.Phase.RECOVERY:
			_apply_match_placement()
		dirty = true
	if second!=ceili(referee.clock) or last_clock_second!=second:
		last_clock_second = ceili(referee.clock)
		dirty = true

func _apply_match_placement() -> void:
	ball_in_hand = referee.placement>0
	break_placement = referee.placement==2
	if break_placement and sim.balls[0].active and sim.balls[0].pos.x>Physics.BAULK:
		var old_slot: int = sim.return_numbers.find(0)
		if sim.respot_white() and old_slot>=0 and old_slot<return_progress.size():
			return_progress.remove_at(old_slot)
	hand_hint_consumed = false
	placing = false
	trace_angle = INF
	dirty = true

func _respot_match_objects() -> void:
	pending_respots.sort_custom(func(a: int,b: int) -> bool:
		var rank_a := 0 if a==8 else (1 if a<8 else 2)
		var rank_b := 0 if b==8 else (1 if b<8 else 2)
		return rank_a<rank_b)
	for number in pending_respots.duplicate():
		var slot: int = sim.return_numbers.find(number)
		var placed := false
		for direction in [1,-1]:
			for offset in range(0,720):
				if sim.place_object(number,Vector2(880.0+offset*direction,Physics.CENTRE.y)):
					placed = true
					break
			if placed:
				break
		if placed:
			if slot>=0 and slot<return_progress.size():
				return_progress.remove_at(slot)
			pending_respots.erase(number)
	trace_angle = INF
	dirty = true

func _match_can_shoot() -> bool:
	return pending_respots.is_empty()

func _match_tap(_p: Vector2) -> bool:
	return referee.phase!=Match.Phase.AIM

# Compact single-piece broadcast score strip; all coordinates are in the
# logical 1280x720 table space and sit outside the cabinet and pockets.
func _broadcast_text(at: Vector2, value: String, size: int, tint: Color=TEXT, alignment: int=HORIZONTAL_ALIGNMENT_LEFT, heavy: bool=false, player_name: bool=false) -> void:
	var face: Font = name_font if player_name else (score_font if heavy else broadcast_font)
	var width := face.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var x := at.x
	if alignment==HORIZONTAL_ALIGNMENT_CENTER:
		x -= width*0.5
	elif alignment==HORIZONTAL_ALIGNMENT_RIGHT:
		x -= width
	draw_string(face,Vector2(x,at.y),value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,tint)

func _group_tint(group: int) -> Color:
	if group==Physics.Kind.RED:
		return Color("#ed4851")
	if group==Physics.Kind.YELLOW:
		return Color("#f5cd40")
	return Color("#b2c4ce")

func _match_ball_position(player_index: int, slot: int) -> Vector2:
	# Anchor slot zero to the avatar edge; all later slots extend outwards.
	# Stable numbered slots keep their positions while individual balls fade.
	var left := player_index==0
	var avatar := MATCH_AVATAR_LEFT if left else MATCH_AVATAR_RIGHT
	var edge := avatar.position.x if left else avatar.end.x
	var direction := -1.0 if left else 1.0
	return Vector2(edge+direction*(HUD_SLOT_GAP+HUD_SLOT_RADIUS+slot*HUD_SLOT_STEP),avatar.end.y-HUD_SLOT_RADIUS)

func _match_name_rect(player_index: int) -> Rect2:
	var near := _match_ball_position(player_index,0)
	var far := _match_ball_position(player_index,6)
	var x := minf(near.x,far.x)-HUD_SLOT_RADIUS
	var width := absf(near.x-far.x)+2.0*HUD_SLOT_RADIUS
	var avatar := MATCH_AVATAR_LEFT if player_index==0 else MATCH_AVATAR_RIGHT
	return Rect2(x,avatar.position.y+2.0,width,26.0)

func _hud_object(number: int):
	for ball in sim.balls:
		if ball.number==number:
			return ball
	return null

func _hud_ball_present(number: int) -> bool:
	var ball = _hud_object(number)
	# Keep the indicator until the ball actually completes the pocket
	# descent; a jaw rebound must never look like a confirmed pot.
	return ball!=null and (ball.active or ball.drop>0.0)

func _update_match_indicators(delta: float) -> void:
	for player_index in range(2):
		var group: int = referee.groups[player_index]
		var changed := group!=hud_groups[player_index]
		hud_groups[player_index] = group
		var any_remaining := false
		var any_fading := false
		for slot in range(7):
			var index := player_index*7+slot
			var number := (1 if group==Physics.Kind.RED else 9)+slot
			var present := group!=Match.OPEN and _hud_ball_present(number)
			any_remaining = any_remaining or present
			var target := 1.0 if present else 0.0
			var next := target if changed else move_toward(hud_alpha[index],target,delta/HUD_FADE_SECONDS)
			if not is_equal_approx(next,hud_alpha[index]):
				hud_alpha[index] = next
				dirty = true
			any_fading = any_fading or next>0.0
		var black_target := 1.0 if group!=Match.OPEN and not any_remaining and not any_fading and _hud_ball_present(8) else 0.0
		var black_next := black_target if changed else move_toward(hud_black_alpha[player_index],black_target,delta/HUD_FADE_SECONDS)
		if not is_equal_approx(black_next,hud_black_alpha[player_index]):
			hud_black_alpha[player_index] = black_next
			dirty = true

func _sync_match_balls() -> void:
	for player_index in range(2):
		var group: int = referee.groups[player_index]
		if group==Match.OPEN:
			continue
		for slot in range(7):
			var index := player_index*7+slot
			var opacity := hud_alpha[index]
			if opacity<=0.0:
				continue
			var number := (1 if group==Physics.Kind.RED else 9)+slot
			# Stable number-specific slots, not a compressed list. A potted
			# ball fades where it was and its neighbours stay still.
			_sphere(hud_sprites[index],_match_ball_position(player_index,slot),13.0,group,number,Basis.IDENTITY,smoothstep(0.0,1.0,opacity))
		if hud_black_alpha[player_index]>0.0:
			var at := _match_ball_position(player_index,3)
			_sphere(hud_sprites[player_index*7],at,13.0,Physics.Kind.BLACK,8,Basis.IDENTITY,smoothstep(0.0,1.0,hud_black_alpha[player_index]))

# Quiet flat surfaces, generous negative space and typography-led hierarchy.
# No metallic edging, recessed sockets, gradients or redundant labels.
func _player_name(index: int) -> String:
	if computer_mode:
		return "You" if index==0 else "Computer"
	return "Player One" if index==0 else "Player Two"

func _match_message(text: String) -> String:
	if computer_mode:
		# Keep the existing referee event text but use grammatical names.
		return text.replace("Player 1","You").replace("Player 2","Computer").replace("You to play","Your turn").replace("You to break","Your break").replace("You on ","You're on ")
	return text.replace("Player 1","Player One").replace("Player 2","Player Two")

func _draw_match_hud() -> void:
	for player_index in range(2):
		var left := player_index==0
		var active := player_index==referee.player and referee.phase!=Match.Phase.FRAME_OVER
		var avatar := MATCH_AVATAR_LEFT if left else MATCH_AVATAR_RIGHT
		var alignment := HORIZONTAL_ALIGNMENT_RIGHT if left else HORIZONTAL_ALIGNMENT_LEFT
		# Both rows share the same avatar-relative edges. Scores live only
		# in the frame-end modal, leaving the name strip uncluttered.
		var name_strip := _match_name_rect(player_index)
		var name_x := name_strip.end.x-9.0 if left else name_strip.position.x+9.0
		_panel(name_strip,Color("#101820"),5,Color("#101820"))
		_broadcast_text(Vector2(name_x,name_strip.position.y+18.0),_player_name(player_index)+("  ·  Lv %d" % computer_level if computer_mode and not left else ""),18,HUD_PRIMARY if active else Color("#9daab5"),alignment,true,true)
		for slot in range(7):
			var at := _match_ball_position(player_index,slot)
			draw_circle(at+Vector2(0,1),16.4,Color("#0a1118"),true,-1,true)
			draw_circle(at,15.4,Color("#0d151d"),true,-1,true)
			draw_arc(at,15.4,PI,TAU,40,Color("#050b11"),1.2,true)
			draw_arc(at,15.4,0,PI,40,Color("#46525c"),1.0,true)
		_panel(Rect2(avatar.position+Vector2(0,2),avatar.size),Color("#090f16"),10,Color("#090f16"))
		_panel(avatar,Color("#13212c"),10,Color("#3f505d"))
		draw_texture_rect(AVATAR_ONE if left else (COMPUTER_AVATAR if computer_mode else AVATAR_TWO),avatar.grow(-4),false,Color.WHITE if active else Color("#91a0ac"))
		if active:
			# A continuous bright mint ring, with a restrained feathered halo.
			# Keep the glow within the existing header gutters.
			draw_texture_rect(AVATAR_TURN_RING,avatar.grow(AVATAR_RING_PADDING),false)
	var running := referee.phase==Match.Phase.AIM
	var urgent := running and referee.clock<=5.0
	var clock_centre := MATCH_TIMER.get_center()
	draw_circle(clock_centre,38.0,Color("#19242e"),true,-1,true)
	draw_arc(clock_centre,33.0,0,TAU,96,Color("#34414c"),3.0,true)
	var fraction := clampf(referee.clock/Match.SHOT_SECONDS,0.0,1.0) if running else 0.0
	if fraction>0.0:
		var gauge := HUD_URGENT if urgent else HUD_ACCENT
		var end_angle := -PI*0.5+TAU*fraction
		draw_arc(clock_centre,33.0,-PI*0.5,end_angle,96,gauge,3.5,true)
		draw_circle(clock_centre+Vector2.from_angle(end_angle)*33.0,1.75,gauge,true,-1,true)
	_broadcast_text(Vector2(640,17),"%02d" % ceili(referee.clock) if running else "—",32,HUD_URGENT if urgent else HUD_PRIMARY,HORIZONTAL_ALIGNMENT_CENTER,true)
	_draw_referee_notice()

func _foul_notice() -> String:
	var who := _player_name(referee.last_foul_player)
	var reason: String = referee.last_foul_reason
	if reason.begins_with("In-off"):
		return who+" potted the cue ball"
	if reason.begins_with("No legal first contact"):
		if referee.last_foul_target==Physics.Kind.BLACK:
			return who+" failed to hit the black"
		if referee.last_foul_target==Physics.Kind.RED:
			return who+" failed to hit a red ball"
		if referee.last_foul_target==Physics.Kind.YELLOW:
			return who+" failed to hit a yellow ball"
		return who+" failed to hit a ball on"
	if reason.begins_with("No cushion"):
		return who+" failed to pot or hit a cushion"
	if reason.begins_with("Time foul"):
		return who+" ran out of time"
	if reason.begins_with("Ball off"):
		return who+" sent a ball off the table"
	if reason.begins_with("Failed to play away"):
		return who+" failed to play away"
	return who+" committed a foul"

func _update_match_feedback(delta: float) -> void:
	var target_modal := 1.0 if referee.phase==Match.Phase.FRAME_OVER else 0.0
	var next_modal := UI.advance(modal_progress,target_modal>0.0,delta)
	if next_modal!=modal_progress:
		modal_progress = next_modal
		dirty = true
	if seen_foul!=referee.foul_serial:
		seen_foul = referee.foul_serial
		notice_text = _foul_notice()
		notice_is_foul = true
		notice_left = 3.4
		notice_message = referee.message
		dirty = true
	elif notice_message!=referee.message:
		notice_message = referee.message
		if not notice_is_foul or notice_left<=0.0:
			notice_text = _match_message(referee.message)
			notice_is_foul = false
			notice_left = 2.8 if not notice_text.is_empty() else 0.0
			dirty = true
	if notice_left>0.0:
		notice_left = maxf(0.0,notice_left-delta)
		if notice_left<=0.0:
			notice_is_foul = false
		dirty = true
	_update_notice_animation(delta)

func _update_notice_animation(delta: float) -> void:
	var desired := ""
	var kind := ""
	if referee.phase!=Match.Phase.FRAME_OVER:
		if notice_is_foul and notice_left>0.0:
			desired = notice_text
			kind = "foul"
		elif ball_in_hand and not break_placement and referee.phase==Match.Phase.AIM:
			desired = "You have ball in hand" if computer_mode and referee.player==0 else _player_name(referee.player)+" has ball in hand"
			kind = "hand"
		elif notice_left>0.0 and referee.phase!=Match.Phase.SHOT:
			desired = notice_text
			kind = "status"
	# Each new banner rises from below the screen. On a foul-to-hand transition
	# slide the old message out first, then bring in the replacement.
	if desired!=notice_display_text or kind!=notice_display_kind:
		if notice_slide>0.0 and not notice_display_text.is_empty():
			notice_slide = move_toward(notice_slide,0.0,delta/NOTICE_EXIT_SECONDS)
			dirty = true
			if notice_slide>0.0:
				return
		notice_display_text = desired
		notice_display_kind = kind
		notice_slide = 0.0
		dirty = true
		return
	if not desired.is_empty() and notice_slide<1.0:
		notice_slide = move_toward(notice_slide,1.0,delta/NOTICE_ENTER_SECONDS)
		dirty = true

func _notice_rect(text: String, size: int) -> Rect2:
	var width := minf(MATCH_NOTICE.size.x,score_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x+58.0)
	var resting := Rect2(MATCH_NOTICE.end.x-width,MATCH_NOTICE.position.y,width,MATCH_NOTICE.size.y)
	var bottom_edge := (720.0+screen_size.y)*0.5
	var t := 1.0-pow(1.0-notice_slide,3.0)
	resting.position.y += (bottom_edge-resting.position.y+2.0)*(1.0-t)
	return resting

func _draw_referee_notice() -> void:
	if referee.phase==Match.Phase.FRAME_OVER or notice_slide<=0.0 or notice_display_text.is_empty():
		return
	var text := notice_display_text
	var foul := notice_display_kind=="foul"
	var hand := notice_display_kind=="hand"
	# Large, readable temporary toast above the lower cabinet. The tray
	# is independent and stays below the table.
	var size := 22
	while size>18 and score_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>MATCH_NOTICE.size.x-58:
		size -= 1
	var rect := _notice_rect(text,size)
	var icon_centre := rect.position+Vector2(22,rect.size.y*0.5)
	_panel(Rect2(rect.position+Vector2(0,2),rect.size),Color("#080c11"),7,Color("#080c11"))
	_panel(rect,Color("#090f15"),7,Color("#34414b"))
	draw_circle(icon_centre,14.0,Color("#3e2027") if foul else Color("#243d49"),true,-1,true)
	if foul:
		draw_arc(icon_centre,10,0,TAU,40,HUD_URGENT,2.4,true)
		draw_line(icon_centre+Vector2(-6,6),icon_centre+Vector2(6,-6),HUD_URGENT,2.4,true)
	elif hand:
		draw_texture_rect(HAND_TEXTURE,Rect2(icon_centre-Vector2.ONE*12,Vector2.ONE*24),false)
	else:
		draw_circle(icon_centre,4.0,HUD_ACCENT,true,-1,true)
	var baseline := rect.get_center().y+(score_font.get_ascent(size)-score_font.get_descent(size))*0.5
	_broadcast_text(Vector2(rect.position.x+44.0,baseline),text,size,HUD_PRIMARY,HORIZONTAL_ALIGNMENT_LEFT,true)

func _modal_box(rect: Rect2, fill: Color, corner: int, alpha: float) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(fill,alpha)
	style.set_corner_radius_all(corner)
	modal_layer.draw_style_box(style,rect)

func _modal_text(at: Vector2, value: String, size: int, tint: Color, alpha: float, heavy: bool=true) -> void:
	var face: Font = name_font if heavy else broadcast_font
	var width := face.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	modal_layer.draw_string(face,at-Vector2(width*0.5,0),value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(tint,alpha))

func _draw_match_menu_button() -> void:
	var rect := _match_menu_button()
	var selected := game_menu==GameMenu.DROPDOWN or (menu_pressed=="toggle" and menu_hover)
	_panel(Rect2(rect.position+Vector2(0,2),rect.size),Color("#090f16"),12)
	_panel(rect,Color("#243c42") if selected else Color("#192832"),12,HUD_ACCENT if selected else Color("#455864"))
	var centre := rect.get_center()
	var tint := HUD_ACCENT if selected else HUD_PRIMARY
	for i in range(3):
		var y := centre.y-10.0+i*10.0
		draw_line(Vector2(centre.x-13,y),Vector2(centre.x+13,y),tint,3.2,true)
		draw_circle(Vector2(centre.x-13,y),1.6,tint,true,-1,true)
		draw_circle(Vector2(centre.x+13,y),1.6,tint,true,-1,true)

func _draw_match_overlays() -> void:
	_draw_frame_modal()
	if not match_mode:
		return
	if dropdown_progress>0.0:
		var t := UI.ease(dropdown_progress)
		var rect := _leave_dropdown()
		modal_layer.draw_set_transform(Vector2(0,-12*(1.0-t)))
		UI.floating(modal_layer,rect,t,UI.BUTTON_RADIUS)
		if menu_pressed=="leave" and menu_hover:
			UI.panel(modal_layer,rect.grow(-2),UI.RAISED,Color.TRANSPARENT,9,t,0)
		var at := rect.position+Vector2(23,27)
		modal_layer.draw_polyline(PackedVector2Array([at+Vector2(1,-10),at+Vector2(-9,-10),at+Vector2(-9,10),at+Vector2(1,10)]),Color(UI.MUTED,t),2.0,true)
		modal_layer.draw_line(at+Vector2(-2,0),at+Vector2(10,0),Color(UI.DANGER,t),2.2,true)
		modal_layer.draw_polyline(PackedVector2Array([at+Vector2(5,-5),at+Vector2(10,0),at+Vector2(5,5)]),Color(UI.DANGER,t),2.2,true)
		_modal_text(rect.get_center()+Vector2(15,7),"Leave",20,UI.INK,t)
		modal_layer.draw_set_transform(Vector2.ZERO)
	if confirm_progress>0.0:
		var t := UI.ease(confirm_progress)
		var screen := Rect2((Vector2(1280,720)-screen_size)*0.5,screen_size)
		modal_layer.draw_rect(screen,Color(UI.SCRIM,0.68*t))
		modal_layer.draw_set_transform(Vector2(0,22*(1.0-t)))
		UI.floating(modal_layer,LEAVE_MODAL,t)
		_modal_text(Vector2(640,280),"Leave game?",36,UI.INK,t)
		_modal_text(Vector2(640,329),"Are you sure you want to leave?",24,UI.INK,t,false)
		_modal_text(Vector2(640,365),"Your current game will be lost.",20,UI.MUTED,t,false)
		UI.button(modal_layer,LEAVE_CANCEL,"primary",menu_pressed=="cancel" and menu_hover,t)
		_modal_text(LEAVE_CANCEL.get_center()+Vector2(0,8),"Cancel",23,Color("#071e19"),t)
		UI.button(modal_layer,LEAVE_CONFIRM,"danger",menu_pressed=="confirm" and menu_hover,t)
		_modal_text(LEAVE_CONFIRM.get_center()+Vector2(0,8),"Leave",23,UI.INK,t)
		modal_layer.draw_set_transform(Vector2.ZERO)

func _draw_frame_modal() -> void:
	if not match_mode or referee.phase!=Match.Phase.FRAME_OVER or modal_progress<=0.0:
		return
	var t := UI.ease(modal_progress)
	modal_layer.draw_rect(Rect2((Vector2(1280,720)-screen_size)*0.5,screen_size),Color(0.01,0.025,0.04,0.64*t))
	modal_layer.draw_set_transform(Vector2(0,22*(1.0-t)))
	UI.floating(modal_layer,FRAME_MODAL,t)
	var match_over := _match_finished()
	_modal_text(Vector2(640,263),"Match Over" if match_over else "Frame Over",38,HUD_PRIMARY,t)
	var winner_text := ("You win" if computer_mode and referee.winner==0 else _player_name(referee.winner)+" wins")
	_modal_text(Vector2(640,300),winner_text+(" the match!" if match_over else " this frame!"),23,HUD_SECONDARY,t)
	if computer_mode and not referee.message.begins_with("Illegal eight-ball"):
		_modal_text(Vector2(640,330),"Best of %d  •  First to %d" % [best_of,int((best_of+1)/2)],17,HUD_SECONDARY,t,false)
	if referee.message.begins_with("Illegal eight-ball"):
		_modal_text(Vector2(640,330),"Illegal black ball",16,HUD_URGENT,t,false)
	_modal_text(Vector2(640,382),"%d  –  %d" % [referee.scores[0],referee.scores[1]],54,HUD_PRIMARY,t)
	UI.button(modal_layer,RESULT_LEAVE,"secondary",result_leave_pressed,t)
	_modal_text(RESULT_LEAVE.get_center()+Vector2(0,7),"Leave",25,UI.INK,t)
	UI.button(modal_layer,NEXT_FRAME,"primary",replay_pressed,t)
	_modal_text(NEXT_FRAME.get_center()+Vector2(0,7),"Next Frame" if computer_mode and not match_over else "Play Again",25,Color("#071e19"),t)
	modal_layer.draw_set_transform(Vector2.ZERO)

func _match_layout_clear() -> bool:
	var bounds := CABINET_BOUNDS
	var spin_bounds := Rect2(_spin_rect().get_center()-Vector2.ONE*35.0,Vector2.ONE*70.0)
	var power_bounds := Rect2(-34+side_left_delta,174,52,402)
	var aim_bounds := Rect2(1260+side_right_delta,151,72,440)
	var screen := Rect2((Vector2(1280,720)-screen_size)*0.5,screen_size)
	for rect in [MATCH_SCOREBOARD,MATCH_PLAYER_LEFT,MATCH_PLAYER_RIGHT,MATCH_TIMER,MATCH_AVATAR_LEFT.grow(AVATAR_RING_PADDING),MATCH_AVATAR_RIGHT.grow(AVATAR_RING_PADDING),MATCH_RETURN,spin_bounds,power_bounds,aim_bounds,_match_menu_button(),_leave_dropdown()]:
		if bounds.intersects(rect) or not screen.encloses(rect):
			return false
	return true
