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
	# Test actual scene gesture entry points, rather than only the physics class.
	var scene = load("res://scenes/practice.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.drill = true
	scene._reset()
	var x: float = -8.0+scene.side_left_delta
	scene._begin(0,Vector2(x,330))
	scene._end(0,Vector2(x,330),false)
	check(scene.stroke_left==0.0,"power track tap does not fire")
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
		check(absf(scene.power-power)<0.0001 and absf(scene.angle)<0.0001,"direct cue pull %.0f%%" % (power*100))
		scene._end(0,tip-Vector2(105.0*power,0),false)
		check(absf(scene.stroke_power-power)<0.0001 and scene.stroke_left>0.0,"direct cue release %.0f%%" % (power*100))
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
	scene._begin(0,Vector2(154,65))
	scene._drag(0,Vector2(520,260))
	scene._end(0,Vector2(520,260),false)
	check(scene.sim.balls[1].active and scene.sim.balls[1].pos.distance_to(Vector2(520,260))<0.01,"creator palette drag places selected ball")
	scene._begin(0,Vector2(840+40,65))
	check(not scene.sim.balls[1].active,"creator clear removes object balls")
	scene._begin(0,scene.WHITE_SETUP_RECT.get_center())
	check(scene.placing,"creator white setup activates placement")
	scene._begin(0,Vector2(700,260))
	scene._end(0,Vector2(700,260),false)
	check(not scene.placing and scene.sim.balls[0].pos.distance_to(Vector2(700,260))<0.01,"creator white setup places cue ball")
	scene.queue_free()
	print("ACCEPTANCE FAILURES ",failures)
	quit(1 if failures else 0)
