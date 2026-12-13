extends SceneTree
const Physics = preload("res://scripts/pool_physics.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, label: String) -> void:
	print("ACCEPTANCE ", "PASS " if condition else "FAIL ", label)
	if not condition:
		failures += 1

func settle(sim: Physics) -> void:
	for i in range(2400):
		if not sim.moving():
			return
		sim.advance(1.0/60.0)

func _run() -> void:
	var sim := Physics.new()
	# The cavity behind the cushion ends must not be wider than the mouth.
	check(Physics.CORNER_OPENING*2.0<=Physics.CORNER_LONG[-1].distance_to(Physics.CORNER_SHORT[-1])+0.01,"corner cavity no wider than jaw-end chord")
	check(Physics.MIDDLE_OPENING*2.0<=2.0*(Physics.CENTRE.x-Physics.MIDDLE_LEFT[-1].x)+0.01,"middle cavity no wider than jaw-end chord")
	# A shot aimed through a jaw must collide before the broad capture gate
	# can remove it from the slate. Exercise both mirror directions.
	for index in [0,2,3,5]:
		sim.empty_table()
		var test_ball = sim.balls[1]
		var pocket: Vector2 = sim.pockets[index]
		var inward: Vector2 = Physics._pocket_inward(pocket)
		var lateral := inward.orthogonal()
		for side in [-1.0,1.0]:
			var jaw_point: Vector2 = pocket+inward*Physics.CORNER_THROAT_JAW_DEPTH+lateral*Physics.CORNER_THROAT_HALF_WIDTH*side
			var origin: Vector2 = jaw_point+inward*35.0
			var hit := sim._jaw_hit(origin,-inward,70.0,test_ball.radius)
			check(hit.z>=0.0 and hit.z<35.0,"swept corner jaw intercept %d side %.0f" % [index,side])
			var clear := sim._jaw_hit(pocket+inward*42.0,-inward,42.0,test_ball.radius)
			check(clear.z<0.0,"central throat stays open %d" % index)
	# Direct approach through each mouth, at three different entry speeds.
	for i in range(6):
		for speed in [80.0,350.0,1100.0]:
			sim.empty_table()
			var ball = sim.balls[1]
			ball.active = true
			var pocket: Vector2 = sim.pockets[i]
			var inward: Vector2 = (Physics.CENTRE-pocket).normalized()
			# Corner pocket bisector, not the 2:1 table diagonal.
			if i!=1 and i!=4:
				inward = Vector2(signf(inward.x),signf(inward.y)).normalized()
			ball.pos = pocket+inward*58.0
			ball.previous_pos = ball.pos
			ball.vel = -inward*speed
			ball.roll = ball.vel
			settle(sim)
			check(not ball.active and sim.pocketed_numbers==[ball.number] and sim.escaped.is_empty(),"pocket %d / entry speed %.0f" % [i,speed])
	# Oblique entry map: report outcome, not assume acceptance without a matched reference.
	for i in [0,2,3,5]:
		for degrees in [15.0,27.0,35.0,45.0,55.0,63.0,75.0]:
			for speed in [80.0,350.0,1100.0]:
				sim.empty_table()
				var ball = sim.balls[1]
				ball.active = true
				var pocket: Vector2 = sim.pockets[i]
				var quadrant: Vector2 = Physics.CENTRE-pocket
				var inward := Vector2(cos(deg_to_rad(degrees))*signf(quadrant.x),sin(deg_to_rad(degrees))*signf(quadrant.y))
				ball.pos = pocket+inward*125.0
				check(Rect2(Physics.LEFT+ball.radius,Physics.TOP+ball.radius,Physics.RIGHT-Physics.LEFT-2.0*ball.radius,Physics.BOTTOM-Physics.TOP-2.0*ball.radius).has_point(ball.pos),"oblique fixture is on the playing surface")
				ball.previous_pos = ball.pos
				ball.vel = -inward*speed
				ball.roll = ball.vel
				settle(sim)
				print("JAW MAP ",i," angle ",degrees," speed ",speed," pot ",not ball.active and sim.escaped.is_empty())
				check(sim.escaped.is_empty(),"jaw containment %d %.0f %.0f" % [i,degrees,speed])
	# High-speed thin cut: the swept contact normal must match the aiming guide.
	sim.empty_table()
	var thin = sim.balls[1]
	thin.active = true
	thin.pos = Vector2(700,350)
	thin.previous_pos = thin.pos
	var incoming := Vector2.RIGHT
	var ghost: Vector2 = thin.pos-Vector2(0.30,-sqrt(0.91))*(Physics.WHITE_RADIUS+thin.radius)
	sim.balls[0].pos = ghost-Vector2(116,0)
	sim.balls[0].previous_pos = sim.balls[0].pos
	var contact_guide := sim.trace(incoming)
	check(contact_guide["ball"]==1 and contact_guide["point"].distance_to(ghost)<0.01,"thin-cut guide contact geometry")
	sim.strike(incoming,1.0)
	for tick in range(100):
		sim.advance(Physics.STEP)
		if sim.first_contact>=1:
			break
	var expected: Vector2 = (thin.previous_pos-ghost).normalized()
	check(sim.first_contact==1 and thin.vel.normalized().dot(expected)>0.985,"high-speed thin cut follows predicted contact normal")
	# User-reported regression: parallel cushion pots into all four corners.
	# Start a legal, almost frozen object ball on the straight rail, no artificial aiming help.
	for i in [0,2,3,5]:
		for along_long_rail in [true,false]:
			for speed in [350.0,1100.0]:
				sim.empty_table()
				var ball = sim.balls[1]
				ball.active = true
				var left: bool = i==0 or i==3
				var top: bool = i<3
				var x: float = Physics.LEFT+ball.radius+0.15 if left else Physics.RIGHT-ball.radius-0.15
				var y: float = Physics.TOP+ball.radius+0.15 if top else Physics.BOTTOM-ball.radius-0.15
				if along_long_rail:
					ball.pos = Vector2(x+(155.0 if left else -155.0),y)
					ball.vel = Vector2(-speed if left else speed,0)
				else:
					ball.pos = Vector2(x,y+(155.0 if top else -155.0))
					ball.vel = Vector2(0,-speed if top else speed)
				ball.previous_pos = ball.pos
				ball.roll = ball.vel
				settle(sim)
				check(not ball.active and sim.pocketed_numbers==[ball.number] and sim.escaped.is_empty(),"frozen rail pot corner %d long=%s speed=%.0f" % [i,along_long_rail,speed])
	# End-to-end shot: cue strikes an object frozen to the top cushion.
	sim.empty_table()
	var target = sim.balls[1]
	target.active = true
	target.pos = Vector2(365.0,Physics.TOP+target.radius+0.15)
	target.previous_pos = target.pos
	sim.balls[0].pos = target.pos+Vector2(90.0,0.0)
	sim.balls[0].previous_pos = sim.balls[0].pos
	var guide := sim.trace(Vector2.LEFT)
	check(guide["ball"]==1,"frozen rail aim guide identifies object")
	sim.strike(Vector2.LEFT,0.5)
	settle(sim)
	check(not target.active and sim.pocketed_numbers.has(target.number) and sim.first_contact==1 and sim.escaped.is_empty(),"cue-to-object frozen top rail pot")
	# A rail strike well away from a mouth cannot count as a pot.
	for y in [220.0,372.0,530.0]:
		sim.empty_table()
		sim.balls[0].pos = Vector2(330,y)
		sim.balls[0].previous_pos = sim.balls[0].pos
		sim.strike(Vector2.LEFT,0.65)
		settle(sim)
		check(sim.balls[0].active and sim.white_rail_hits>0 and sim.escaped.is_empty(),"solid cushion %.0f" % y)
	# A white moving parallel to the rail must not be captured by the middle mouth.
	for top in [true,false]:
		for direction in [-1.0,1.0]:
			sim.empty_table()
			var white = sim.balls[0]
			var y := Physics.TOP+Physics.WHITE_RADIUS+0.15 if top else Physics.BOTTOM-Physics.WHITE_RADIUS-0.15
			white.pos = Vector2(640.0-direction*110.0,y)
			white.previous_pos = white.pos
			white.vel = Vector2(direction*350.0,0.0)
			white.roll = white.vel
			for tick in range(240):
				sim.advance(Physics.STEP)
			check(white.active and sim.escaped.is_empty(),"parallel white survives middle jaw top=%s direction=%.0f" % [top,direction])
	# Shorten the low-speed tail, keeping the ball moving continuously until stop.
	sim.empty_table()
	var slow = sim.balls[0]
	slow.pos = Physics.CENTRE
	slow.previous_pos = slow.pos
	slow.vel = Vector2(45.0,0.0)
	slow.roll = slow.vel
	settle(sim)
	check(sim.shot_time<1.5 and sim.shot_distance>15.0 and sim.shot_distance<35.0,"low-speed roll settles smoothly within recorded-tail bounds")
	# A central approach still pots the smaller cue ball through each middle mouth.
	for top in [true,false]:
		sim.empty_table()
		var white = sim.balls[0]
		white.pos = Vector2(640.0,Physics.TOP+90.0 if top else Physics.BOTTOM-90.0)
		white.previous_pos = white.pos
		white.vel = Vector2(0.0,-350.0 if top else 350.0)
		white.roll = white.vel
		settle(sim)
		check(not white.active and sim.potted.has(Physics.Kind.WHITE) and sim.escaped.is_empty(),"central white scratch top=%s" % top)
	# Test actual scene gesture entry points, rather than only the physics class.
	var scene = load("res://scenes/practice.tscn").instantiate()
	scene.match_mode = false
	scene.editor_mode = true
	root.add_child(scene)
	await process_frame
	scene.drill = true
	scene._reset()
	var x: float = -8.0+scene.side_left_delta
	scene._begin(0,Vector2(x,330))
	scene._end(0,Vector2(x,330),false)
	check(scene.stroke_left==0.0,"power track tap does not fire")
	var track_height: float = scene.POWER_BOTTOM-scene.POWER_TOP
	var shaft: Rect2 = scene._power_cue_source(track_height)
	check(shaft.position==Vector2.ZERO and shaft.size.x==scene.POWER_CUE.get_width() and absf(shaft.size.y-float(scene.POWER_CUE.get_height())*228.0/390.0)<0.001,"power cue at rest excludes the butt and splice")
	for pull in [0.1,0.5,1.0]:
		var visible: float = track_height-scene.POWER_TRAVEL*pull
		var cropped: Rect2 = scene._power_cue_source(visible)
		check(cropped.position==Vector2.ZERO and absf(cropped.size.y-shaft.size.y*visible/track_height)<0.001,"power cue clips shaft without changing its scale at %.0f%% pull" % (pull*100.0))
	for power in [0.1,0.25,0.5,0.75,1.0]:
		scene._reset()
		var start := Vector2(x,194)
		var finish := start+Vector2(0,328.0*power)
		scene._begin(0,start)
		scene._drag(0,finish)
		check(absf(scene.power-power)<0.0001,"power bar maps pull %.0f%%" % (power*100))
		scene._end(0,finish,false)
		check(absf(scene.stroke_power-power)<0.0001 and scene.stroke_left>0.0,"power bar release %.0f%%" % (power*100))
		scene._reset()
		var tip: Vector2 = scene.sim.balls[0].pos-Vector2(70,0)
		scene._begin(0,tip)
		scene._drag(0,tip-Vector2(105.0*power,0))
		check(scene.gesture=="aim" and scene.power==0.0,"cue pull remains aim-only %.0f%%" % (power*100))
		scene._end(0,tip-Vector2(105.0*power,0),false)
		check(scene.stroke_left==0.0 and not scene.sim.moving(),"cue release cannot shoot %.0f%%" % (power*100))
	scene._reset()
	# The power bar must retain priority if the extended cue crosses it.
	# Grab an exposed section above that control, outside the aim rectangle.
	check(scene.sim.place_white(Vector2(340,155)),"exposed cue fixture placement")
	var cue_grab: Vector2 = scene.sim.balls[0].pos-Vector2(250,0)
	scene._begin(0,cue_grab)
	check(scene.gesture=="aim","exposed cue initiates aiming")
	scene._drag(0,cue_grab+Vector2(0,60))
	scene._end(0,cue_grab+Vector2(0,60),false)
	check(absf(scene.angle)>0.1 and scene.stroke_left==0.0,"cue can be dragged to aim outside the playing area")
	check(absf(scene.CUE_LENGTH/(Physics.RIGHT-Physics.LEFT)-0.48)<0.001,"cue length scales to reference bed ratio")
	scene._reset()
	var wheel := Vector2(1296+scene.side_right_delta,300)
	scene._begin(0,wheel)
	scene._drag(0,wheel+Vector2(0,100))
	scene._end(0,wheel+Vector2(0,100),false)
	check(absf(scene.angle-0.05)<0.0001 and scene.stroke_left==0.0,"fine aim independent of power")
	scene._reset()
	scene._begin(0,scene._spin_rect().get_center())
	check(scene.spin_open,"open spin")
	scene._begin(0,Vector2(640,360)-Vector2(0,129))
	scene._end(0,Vector2(640,231),false)
	check(not scene.spin_open and absf(scene.spin.y+0.5)<0.0001,"spin selection")
	scene._reset()
	scene.editor_mode = true
	scene.sim.empty_table()
	scene._begin(0,Vector2(154,34.2))
	scene._drag(0,Vector2(520,260))
	scene._end(0,Vector2(520,260),false)
	check(scene.sim.balls[1].active and scene.sim.balls[1].pos.distance_to(Vector2(520,260))<0.01,"creator palette drag places selected ball")
	scene._begin(0,Vector2(840+40,35))
	check(not scene.sim.balls[1].active,"creator clear removes object balls")
	scene._begin(0,scene.WHITE_SETUP_RECT.get_center())
	check(scene.placing,"creator white setup activates placement")
	scene._begin(0,Vector2(700,260))
	scene._end(0,Vector2(700,260),false)
	check(not scene.placing and scene.sim.balls[0].pos.distance_to(Vector2(700,260))<0.01,"creator white setup places cue ball")
	# Rack starts in baulk; drag directly on white, clamp at baulk, preserve hand until shot.
	scene.drill = false
	scene._reset()
	check(scene._hand_visible() and not scene._break_zone_visible() and not scene._white_pickup_visible(),"idle break displays grasp icon only")
	check(absf(scene._break_zone().end.x-Physics.BAULK)<0.001,"break highlight ends on the legal baulk limit")
	var start_white: Vector2 = scene.sim.balls[0].pos
	# Grab 42 logical pixels from the white, beyond the old 14px padding.
	var near_grab := Vector2(42,0)
	scene._begin(0,start_white+near_grab)
	check(scene.gesture=="white_drag","expanded break pickup target")
	check(scene.sim.balls[0].pos.distance_to(start_white)<0.01,"off-centre grab does not jump the white")
	check(not scene._hand_visible() and scene._break_zone_visible() and scene._white_pickup_visible(),"drag hides hand and displays baulk wash and pickup indicator")
	scene._drag(0,Vector2(260,280)+near_grab)
	scene._end(0,Vector2(260,280)+near_grab,false)
	check(scene.break_placement and scene.sim.balls[0].pos.distance_to(Vector2(260,280))<0.01,"break drag within baulk")
	check(not scene._hand_visible() and not scene._break_zone_visible() and not scene._white_pickup_visible(),"moving white consumes hand hint and release removes pickup visuals")
	scene._begin(0,scene.sim.balls[0].pos)
	scene._drag(0,Vector2(700,280))
	scene._end(0,Vector2(700,280),false)
	check(scene.sim.balls[0].pos.x<=Physics.BAULK and scene.break_placement,"break drag clamps to baulk line")
	# A real scratch travels through the tray before the white is respotted.
	scene.sim.empty_table()
	var scratched = scene.sim.balls[0]
	scratched.pos = Vector2(640.0,Physics.TOP+2.0)
	scratched.previous_pos = scratched.pos
	scene.sim._pot(scratched,scene.sim.pockets[1])
	scene._process(0.016)
	check(scene.sim.return_numbers.is_empty() and scene.sim.pocketed_numbers.is_empty(),"white is not queued until its pocket descent completes")
	check(not scene.return_sprites[0].visible and not scratched.active,"white starts beneath pocket before return")
	var saw_rolling := false
	var saw_arrived := false
	for tick in range(360):
		scene._process(1.0/60.0)
		if scene.sim.balls[0].active:
			break
		if scene.return_sprites[0].visible:
			saw_rolling = saw_rolling or scene.return_progress[0]>0.0 and scene.return_progress[0]<1.0
			saw_arrived = saw_arrived or scene.return_progress[0]>=1.0
	check(saw_rolling and saw_arrived,"white rolls through tray and arrives before respot")
	check(scene.sim.return_numbers.is_empty() and scene.return_progress.is_empty() and not scene.return_sprites[0].visible,"white disappears from tray on respot")
	check(scene._hand_visible() and not scene._break_zone_visible(),"scratch displays hand without break-only highlight")
	check(scene.ball_in_hand and not scene.break_placement and scene.sim.balls[0].active and scene.sim.balls[0].pos.distance_to(Vector2(Physics.BAULK,Physics.CENTRE.y))<0.01,"scratch restores white to baulk")
	scene._begin(0,scene.sim.balls[0].pos)
	scene._drag(0,Vector2(700,260))
	scene._end(0,Vector2(700,260),false)
	check(scene.ball_in_hand and scene.sim.balls[0].pos.distance_to(Vector2(700,260))<0.01,"scratch drag anywhere")
	var second_grab := Vector2(-38,18)
	var before_grab: Vector2 = scene.sim.balls[0].pos
	scene._begin(0,before_grab+second_grab)
	check(scene.gesture=="white_drag","expanded ball-in-hand pickup target after repeated placement")
	scene._drag(0,Vector2(780,300)+second_grab)
	scene._end(0,Vector2(780,300)+second_grab,false)
	check(scene.ball_in_hand and scene.sim.balls[0].pos.distance_to(Vector2(780,300))<0.01,"ball in hand persists across repeated placements")
	scene._begin(0,scene.sim.balls[0].pos+Vector2(65,0))
	check(scene.gesture!="white_drag","normal aiming still available beyond pickup radius")
	scene._end(0,scene.sim.balls[0].pos+Vector2(65,0),true)
	scene._begin(0,Vector2(x,194))
	scene._drag(0,Vector2(x,276))
	scene._end(0,Vector2(x,276),false)
	scene._process(0.08)
	check(not scene.ball_in_hand and not scene.break_placement and scene.sim.moving(),"shooting consumes placement")
	check(scene.cue_layer.z_index>scene.ball_sprites[0].z_index,"cue renders over balls")
	# Verify the fall and the separate under-table return stages in the actual scene.
	scene.drill = true
	scene._reset()
	var falling = scene.sim.balls[1]
	falling.active = true
	falling.pos = Vector2(640.0,Physics.TOP+2.0)
	falling.previous_pos = falling.pos
	scene.sim._pot(falling,scene.sim.pockets[1])
	scene._process(0.10)
	check(falling.drop>0.0 and scene.ball_sprites[1].visible and scene.ball_sprites[1].modulate.a>0.9,"ball remains visible during pocket entry")
	check(not scene.return_sprites[0].visible,"return hidden during drop")
	var floor_visible := false
	var opaque_floor := true
	var opaque_chute := true
	var saw_lip := false
	var floor_frames := 0
	for tick in range(180):
		scene._process(1.0/60.0)
		if falling.drop_stage==1:
			floor_frames += 1
			floor_visible = floor_visible or scene.ball_sprites[1].visible
			opaque_floor = opaque_floor and scene.ball_sprites[1].modulate.a>0.999
		if falling.drop_stage==2 and falling.drop>0.0:
			opaque_chute = opaque_chute and scene.ball_sprites[1].modulate.a>0.999
			var clip: Vector3 = scene.ball_sprites[1].material.get_shader_parameter("chute_clip")
			saw_lip = saw_lip or absf(clip.z)<0.9
		if falling.drop<=0.0:
			break
	check(floor_visible and floor_frames>=8,"ball remains visibly inside pocket across multiple frames")
	check(opaque_floor and opaque_chute and saw_lip,"chute hides opaque ball by slate geometry instead of fading")
	check(not scene.ball_sprites[1].visible and not scene.return_sprites[0].visible and scene.sim.return_numbers==[falling.number],"ball enters chute before return starts")
	for tick in range(120):
		scene._process(1.0/60.0)
		if scene.return_sprites[0].visible:
			break
	check(scene.return_sprites[0].visible and scene.return_progress[0]>=0.0 and scene.return_progress[0]<0.5,"delayed return starts rolling rather than appearing at destination")
	for tick in range(120):
		scene._process(1.0/60.0)
	check(scene.return_progress[0]>=1.0 and scene.return_sprites[0].position.distance_to(Vector2(scene.RETURN_RECT.end.x-scene.RETURN_INSET-Physics.RADIUS,scene.RETURN_Y))<0.01,"return completes at tray destination")
	# Exact right edge and tangent packing for mixed white/object ball sizes.
	scene.sim.return_numbers.assign([1,0,9])
	var first: Vector2 = scene._return_destination(0)
	var second: Vector2 = scene._return_destination(1)
	var third: Vector2 = scene._return_destination(2)
	check(absf(first.x+Physics.RADIUS-(scene.RETURN_RECT.end.x-scene.RETURN_INSET))<0.001,"first tray ball is flush with right inside edge")
	check(absf(first.x-second.x-Physics.RADIUS-Physics.WHITE_RADIUS)<0.001 and absf(second.x-third.x-Physics.WHITE_RADIUS-Physics.RADIUS)<0.001,"tray balls pack tangent without gaps")
	scene.queue_free()
	print("ACCEPTANCE FAILURES ",failures)
	quit(1 if failures else 0)
