extends SceneTree
const Physics = preload("res://scripts/pool_physics.gd")

func _initialize() -> void:
	var sim := Physics.new()
	sim.physical_contacts = false
	var failures := 0
	if sim.balls.size()!=16:
		failures += 1
	var previous_distance := 0.0
	for power in [0.1,0.25,0.5,0.75,1.0]:
		sim.empty_table()
		if not sim.strike(Vector2.RIGHT,power):
			failures += 1
		for tick in range(2400):
			sim.advance(1.0/60.0)
			if not sim.moving():
				break
		print("POWER ",power," speed ",Physics.shot_speed(power)," path lengths ",sim.shot_distance/960.0," time ",sim.shot_time)
		if sim.moving() or not sim.escaped.is_empty() or sim.shot_distance<=previous_distance:
			failures += 1
		previous_distance = sim.shot_distance
	# Near-contact stun, screw and follow should resolve in different directions.
	for spin_y in [-0.8,0.8]:
		sim.empty_table()
		sim.balls[1].active = true
		sim.balls[1].pos = Vector2(390,372)
		sim.balls[1].previous_pos = sim.balls[1].pos
		sim.strike(Vector2.RIGHT,0.5,Vector2(0,spin_y))
		var contact_x := 0.0
		for tick in range(80):
			sim.advance(1.0/240.0)
			if sim.first_contact>=1:
				contact_x = sim.balls[0].pos.x
				break
		for tick in range(60):
			sim.advance(1.0/240.0)
		var displacement: float = sim.balls[0].pos.x-contact_x
		print("SPIN ",spin_y," after contact displacement ",displacement)
		if contact_x==0.0 or displacement*spin_y>=0:
			failures += 1
	# Matched spin fixtures use the same geometry, power, selected tip offset and
	# time after collision for both versions. No guessed Miniclip distances.
	for tip in [-0.8,0.8]:
		for separation in [90.0,250.0]:
			var old := vertical_spin(false,tip,separation)
			var improved := vertical_spin(true,tip,separation)
			print("SPIN COMPARISON vertical tip=",tip," separation=",separation," old=",old," new=",improved)
			# Cap deliberate vertical spin at a restrained improvement over v0.8.
			# v0.11 added about 4.37 px at this 0.4 s measurement.
			var extra := absf(improved)-absf(old)
			if old*tip>=0.0 or improved*tip>=0.0 or extra<0.1 or extra>2.5:
				failures += 1
	for tip in [-0.8,0.8]:
		var old := side_spin(false,tip)
		var improved := side_spin(true,tip)
		print("SPIN COMPARISON cushion tip=",tip," old lateral velocity=",old," new=",improved)
		if old*improved<=0.0 or absf(improved)<absf(old)*1.20:
			failures += 1
	var centre_old := side_spin(false,0.0)
	var centre_new := side_spin(true,0.0)
	if absf(centre_old-centre_new)>0.0001 or absf(centre_new)>0.0001:
		failures += 1
	# Exercise actual cushion impacts, with identical incoming rolling state.
	# Firm hits should preserve a greater proportion of normal velocity.
	var previous_ratio := -1.0
	for speed in [30.0,60.0,150.0,400.0,900.0,1500.0,2200.0]:
		var ratio := cushion_ratio(speed)
		print("CUSHION SPEED ",speed," normal rebound ratio ",ratio)
		if ratio<=0.0 or ratio>=1.0 or ratio<previous_ratio-0.015:
			failures += 1
		previous_ratio = ratio
	if cushion_ratio(2200.0)-cushion_ratio(30.0)<0.15 or cushion_ratio(2200.0)-cushion_ratio(400.0)<0.04:
		failures += 1
	sim.rack()
	sim.strike(Vector2.RIGHT,1.0)
	for tick in range(2400):
		sim.advance(1.0/60.0)
		if not sim.moving():
			break
	if sim.moving() or sim.first_contact<1 or not sim.escaped.is_empty():
		failures += 1
	print("BREAK: first contact ",sim.first_contact," pots ",sim.potted," escapes ",sim.escaped)
	if failures>0:
		push_error("Physics test failures: "+str(failures))
	quit(1 if failures>0 else 0)

func vertical_spin(enhanced: bool,tip: float,separation: float) -> float:
	var sim := Physics.new()
	sim.physical_contacts = false
	sim.enhanced_spin = enhanced
	sim.empty_table()
	var white = sim.balls[0]
	var object = sim.balls[1]
	white.pos = Vector2(420.0,372.0)
	white.previous_pos = white.pos
	object.active = true
	object.pos = white.pos+Vector2(separation,0.0)
	object.previous_pos = object.pos
	sim.strike(Vector2.RIGHT,0.65,Vector2(0.0,tip))
	for tick in range(480):
		sim.advance(Physics.STEP)
		if sim.first_contact>=1:
			var contact_x: float = white.pos.x
			for step in range(96):
				sim.advance(Physics.STEP)
			return white.pos.x-contact_x
	return 0.0

func side_spin(enhanced: bool,tip: float) -> float:
	var sim := Physics.new()
	sim.physical_contacts = false
	sim.enhanced_spin = enhanced
	sim.empty_table()
	var white = sim.balls[0]
	white.pos = Vector2(470.0,372.0)
	white.previous_pos = white.pos
	sim.strike(Vector2.UP,0.55,Vector2(tip,0.0))
	for tick in range(480):
		sim.advance(Physics.STEP)
		if sim.white_rail_hits>0:
			return white.vel.x
	return 0.0

func cushion_ratio(speed: float) -> float:
	var sim := Physics.new()
	sim.physical_contacts = false
	sim.empty_table()
	var white = sim.balls[0]
	white.pos = Vector2(460.0,Physics.TOP+Physics.WHITE_RADIUS-0.05)
	white.previous_pos = white.pos
	white.vel = Vector2(0.0,-speed)
	white.roll = white.vel
	sim._cushions(white)
	return white.vel.y/speed
