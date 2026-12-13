extends SceneTree
const Physics = preload("res://scripts/pool_physics.gd")
var failures := 0

func check(ok: bool,label: String) -> void:
	print("SCIENCE ", "PASS " if ok else "FAIL ",label)
	if not ok:
		failures += 1

func _initialize() -> void:
	var sim := Physics.new()
	sim.empty_table()
	var white = sim.balls[0]
	# From rest in angular coordinates, a sliding sphere reaches 5/7 of
	# initial linear velocity at natural roll, regardless of friction.
	white.vel = Vector2(800,0)
	white.roll = Vector2.ZERO
	var transition := 800.0/(3.5*Physics.CLOTH_SLIDE_MU*Physics.GRAVITY)
	sim._cloth_step(white,transition)
	check(absf(white.vel.x-800.0*5.0/7.0)<0.01 and white.vel.distance_to(white.roll)<0.01,"analytic 5/7 sliding-to-rolling transition")
	white.vel = Vector2(300,0)
	white.roll = white.vel
	sim._cloth_step(white,0.2)
	check(absf(white.vel.x-(300.0-0.2*Physics.CLOTH_ROLL_MU*Physics.GRAVITY))<0.01,"rolling deceleration in metric units")
	# Compare complete stopping distances and time against closed-form results.
	var distances_ok := true
	var stop_ok := true
	var split_ok := true
	var a_roll := Physics.CLOTH_ROLL_MU*Physics.GRAVITY
	for speed in [2.0,15.0,45.0,100.0,200.0]:
		white.vel = Vector2(speed,0)
		white.roll = white.vel
		white.side = 0.0
		var stop_time: float = speed/a_roll
		var expected: float = speed*speed/(2.0*a_roll)
		var distance: Vector2 = Physics._cloth_step(white,stop_time+0.1)
		distances_ok = distances_ok and absf(distance.x-expected)<0.002
		stop_ok = stop_ok and white.vel==Vector2.ZERO and white.roll==Vector2.ZERO
		sim.empty_table()
		white = sim.balls[0]
		white.pos = Physics.CENTRE
		white.previous_pos = white.pos
		white.vel = Vector2(speed,0)
		white.roll = white.vel
		for tick in range(2400):
			if not sim.moving():
				break
			sim.advance(Physics.STEP)
		split_ok = split_ok and not sim.moving() and absf(sim.shot_distance-expected)<0.02 and absf(white.pos.x-Physics.CENTRE.x-expected)<0.03
		print("SCIENCE ROLL STOP speed ",speed," expected distance ",expected," simulated distance ",sim.shot_distance)
	check(distances_ok,"rolling displacement integrates exactly to rest, including sub-threshold speeds")
	check(stop_ok,"rolling stops without reversing or retaining velocity")
	check(split_ok,"fixed-step rolling matches analytic stopping distances")
	# A centre strike initially skids, then rolls to rest.
	white.vel = Vector2(180,0)
	white.roll = Vector2.ZERO
	var skid_time := 180.0/(3.5*Physics.CLOTH_SLIDE_MU*Physics.GRAVITY)
	var roll_speed := 180.0*5.0/7.0
	var expected_total := (180.0+roll_speed)*0.5*skid_time+roll_speed*roll_speed/(2.0*a_roll)
	var actual: Vector2 = Physics._cloth_step(white,skid_time+roll_speed/a_roll+0.1)
	check(absf(actual.x-expected_total)<0.005 and white.vel==Vector2.ZERO,"complete centre-ball skid and roll matches analytic distance")
	# A sideways component of horizontal rotation yields a curved skid path.
	white.vel = Vector2(300,0)
	white.roll = Vector2(0,200)
	var before := Physics._energy(white)
	sim._cloth_step(white,0.03)
	check(white.vel.y>0.0 and Physics._energy(white)<before,"cloth friction curves a non-aligned skid without adding energy")
	white.vel = Vector2(300,0)
	white.roll = white.vel
	white.side = 180.0
	sim._cloth_step(white,0.1)
	check(absf(white.vel.y)<0.0001 and white.side<180.0,"pure axial English on a level table decays without invented lateral force")
	# Friction impulses at an oblique collision conserve planar momentum,
	# transfer side/vertical spin and cannot increase total kinetic energy.
	for tip in [-1.0,0.0,1.0]:
		sim.empty_table()
		var a = sim.balls[0]
		var b = sim.balls[1]
		b.active = true
		a.pos = Vector2(500,372)
		b.pos = a.pos+Vector2(a.radius+b.radius-0.001,0)
		a.vel = Vector2(700,150)
		a.roll = Vector2(-300*tip,0)
		a.side = 300*tip
		var momentum: Vector2 = a.mass*a.vel+b.mass*b.vel
		var energy := Physics._energy(a)+Physics._energy(b)
		sim._collide(0,1,Physics.STEP,false)
		check((a.mass*a.vel+b.mass*b.vel).distance_to(momentum)<0.1,"ball collision conserves planar momentum spin %.0f" % tip)
		check(Physics._energy(a)+Physics._energy(b)<=energy+0.1,"ball collision dissipates energy spin %.0f" % tip)
		check(absf(b.side)>1.0 or b.roll.length()>1.0,"friction transfers angular velocity spin %.0f" % tip)
	# Independent experimental reference: Mathavan et al. 2010, sec. 3.3
	# Riley Renaissance snooker table, rolling perpendicular shots, no side.
	# This is a normal-speed baseline, not an Iron Man jaw measurement.
	for speed_mps in [0.5,1.0,1.5,2.0]:
		var v: float = speed_mps*Physics.PX_PER_METRE
		white.vel = Vector2(0,-v)
		white.roll = white.vel
		white.side = 0.0
		Physics._rail_impulse(white,Vector2.DOWN,false)
		var measured_ratio: float = white.vel.y/v
		print("REFERENCE RILEY normal speed m/s ",speed_mps," rebound ratio ",measured_ratio)
		check(absf(measured_ratio-Physics.REFERENCE_ROLL_REBOUND)<0.025,"published effective normal rolling rebound %.1f m/s" % speed_mps)
	# Rails and jaws: a grid of spin, impact angles and velocities.
	var energy_ok := true
	var rebound_ok := true
	var samples := 0
	for jaw in [false,true]:
		for speed in [50.0,400.0,1200.0,2600.0]:
			for angle in [-70.0,-35.0,0.0,35.0,70.0]:
				for roll in [-1.0,0.0,1.0,1.25]:
					for side in [-1.25,0.0,1.25]:
						white.vel = Vector2(sin(deg_to_rad(angle)),-cos(deg_to_rad(angle)))*speed
						white.roll = white.vel*roll
						white.side = side*speed
						var energy := Physics._energy(white)
						Physics._rail_impulse(white,Vector2.DOWN,jaw)
						samples += 1
						energy_ok = energy_ok and Physics._energy(white)<=energy+0.1
						rebound_ok = rebound_ok and white.vel.y>=-0.001 and white.vel.is_finite()
	check(energy_ok,"rail and jaw impulses conserve or dissipate total energy (%d cases)" % samples)
	check(rebound_ok,"rail and jaw impulses rebound into legal half-plane")
	# Rotating/mirroring a local impact must not change its response.
	var symmetry_ok := true
	for speed in [60.0,400.0,1000.0,2000.0]:
		for incidence in [10.0,30.0,55.0,80.0]:
			var v: Vector2 = Vector2(sin(deg_to_rad(incidence)),-cos(deg_to_rad(incidence)))*speed
			white.vel = v
			white.roll = v
			white.side = speed*0.3
			Physics._rail_impulse(white,Vector2.DOWN,true)
			var expected: Vector2 = white.vel.rotated(PI*0.75)
			white.vel = v.rotated(PI*0.75)
			white.roll = white.vel
			white.side = speed*0.3
			Physics._rail_impulse(white,Vector2.DOWN.rotated(PI*0.75),true)
			symmetry_ok = symmetry_ok and white.vel.distance_to(expected)<0.01
	check(symmetry_ok,"jaw impulse independent of orientation across 16 angle-speed cases")
	var left := english_rebound(-0.7)
	var right := english_rebound(0.7)
	print("SCIENCE ENGLISH left ",left," right ",right)
	check(left<0.0 and right>0.0 and absf(left+right)<0.01,"player-relative English mirrors off perpendicular cushion")
	white.vel = Vector2(0,-700)
	white.roll = white.vel
	white.side = 0.0
	Physics._rail_impulse(white,Vector2.DOWN,false)
	var rail: float = white.vel.y
	check(white.roll.distance_to(white.vel)>1.0,"cushion preserves residual slip rather than forcing instant rolling")
	white.vel = Vector2(0,-700)
	white.roll = white.vel
	white.side = 0.0
	Physics._rail_impulse(white,Vector2.DOWN,true)
	check(white.vel.y<rail,"jaw facing dissipates more normal motion than straight cushion")
	# Same selected spin, different distances and strengths: compare the
	# actual angular/linear states at contact, not artificial post-hit gains.
	var close := contact_roll(0.65,0.8,90.0)
	var far := contact_roll(0.65,0.8,350.0)
	var soft := contact_roll(0.35,0.8,90.0)
	print("SCIENCE DRAW AT CONTACT close ",close," far ",far," soft ",soft)
	check(close<far and close<soft,"screw wears off with travel and slower stroke")
	# Full head-on shot trajectories: residual spin should change the
	# direction of the white after contact, not just its launch speed.
	var draw := head_on_finish(0.8)
	var follow := head_on_finish(-0.8)
	print("SCIENCE POSITION draw displacement ",draw," follow displacement ",follow)
	check(draw< -20.0 and follow>20.0,"head-on screw and follow move the white in opposite directions")
	# Equal-mass object-ball stun, avoiding the smaller English white's
	# mass difference. Friction and non-unit restitution perturb 90 degrees.
	sim.empty_table()
	var a = sim.balls[1]
	var b = sim.balls[2]
	a.active = true
	b.active = true
	a.pos = Vector2(500,372)
	b.pos = a.pos+Vector2(a.radius+b.radius-0.001,0)
	a.vel = Vector2(700,150)
	sim._collide(1,2,Physics.STEP,false)
	check(absf(a.vel.normalized().dot(b.vel.normalized()))<0.15,"equal-mass stun cut is approximately a right-angle separation")
	check(b.vel.y>0.0,"cut-induced throw follows tangential contact slip")
	var throw_left := spin_throw(-300.0)
	var throw_right := spin_throw(300.0)
	check(throw_left<0.0 and throw_right>0.0 and absf(throw_left+throw_right)<0.01,"opposite side mirrors spin-induced throw")
	var reverse := angled_rail(600.0,false)
	var running := angled_rail(-600.0,false)
	check(running>reverse,"running side retains more tangential speed than reverse side")
	check(angled_rail(600.0,true)<running,"jaw and rail responses remain distinct")
	# Pocket descent begins with the actual incoming velocity and spin.
	sim.empty_table()
	var pocket: Vector2 = sim.pockets[1]
	var falling = sim.balls[1]
	falling.active = true
	falling.pos = pocket+Vector2(0,8)
	falling.vel = Vector2(60,-100)
	falling.roll = falling.vel
	falling.side = 40.0
	sim._pot(falling,pocket)
	var initial_pos: Vector2 = falling.pos
	var initial_orientation: Basis = falling.orientation
	check(falling.drop_velocity==Vector2(60,-100) and falling.drop_omega.length()>0.0,"pocket retains entry momentum and spin")
	sim._pocket_step(falling,0.02)
	check(absf(falling.drop_depth-0.5*Physics.GRAVITY*0.02*0.02)<0.001,"pocket vertical displacement follows gravity")
	check(falling.pos.distance_to(initial_pos+Vector2(60,-100)*0.02)<0.001,"pocket lateral travel retains entry angle")
	check(not falling.orientation.is_equal_approx(initial_orientation),"ball continues rotating while falling")
	var first_depth: float = falling.drop_depth
	sim._pocket_step(falling,0.02)
	check(absf(falling.drop_depth-4.0*first_depth)<0.001,"fall accelerates rather than following linear animation")
	# Faster entry hits the liner and dissipates energy rather than
	# following the same path as a gentle pot.
	falling.pos = pocket
	falling.drop_velocity = Vector2(1800,0)
	# Measure immediately after the first impact; the smaller Iron Man
	# cavity can produce several rebounds during the old 20 ms interval.
	var hits_before: int = falling.drop_wall_hits
	var impact_time := Physics.pocket_centre_limit(falling)/1800.0+0.001
	sim._pocket_step(falling,impact_time)
	check(falling.drop_wall_hits==hits_before+1 and falling.drop_velocity.x<0.0 and falling.drop_velocity.length()<1800.0,"hard pot rebounds from liner with energy loss")
	check(sim.pocketed_numbers.is_empty() and sim.return_numbers.is_empty(),"entering the mouth does not commit a pot")
	var saw_floor := false
	var saw_chute := false
	for tick in range(720):
		if falling.drop<=0.0:
			break
		sim._pocket_step(falling,Physics.STEP)
		saw_floor = saw_floor or falling.drop_stage==1
		saw_chute = saw_chute or falling.drop_stage==2
	check(saw_floor and saw_chute,"ball hits liner floor before entering chute")
	check(falling.drop<=0.0 and absf(falling.drop_depth-Physics.DROP_DEPTH)<0.01 and sim.pocketed_numbers==[falling.number],"only completed chute descent commits the pot")
	# Slate throat geometry must meet the actual jaw chord.
	var corner_centre: Vector2 = sim.pockets[0]
	var corner_inward: Vector2 = Physics._pocket_inward(corner_centre)
	var jaw_a: Vector2 = Physics.CORNER_LONG[-1]-corner_centre
	var jaw_b: Vector2 = Physics.CORNER_SHORT[-1]-corner_centre
	check(absf(jaw_a.dot(corner_inward)-Physics.CORNER_THROAT_JAW_DEPTH)<0.001 and absf(jaw_b.dot(corner_inward)-Physics.CORNER_THROAT_JAW_DEPTH)<0.001 and absf(absf(jaw_a.dot(corner_inward.orthogonal()))-Physics.CORNER_THROAT_HALF_WIDTH)<0.001,"corner jaw coordinates remain unchanged")
	# All six pockets have a cloth-facing lip; the cabinet-facing sector
	# stays flat and the actual opening and jaw chord are unchanged.
	for i in range(6):
		var aperture_centre: Vector2 = sim.pockets[i]
		var opening: float = Physics.pocket_opening(aperture_centre)
		var inward: Vector2 = Physics._pocket_inward(aperture_centre)
		check(absf(opening-(22.0 if i in [1,4] else 24.0))<0.001,"unchanged pocket aperture %d" % i)
		var outer: float = Physics.MIDDLE_RECESS_RADIUS if i in [1,4] else Physics.CORNER_RECESS_RADIUS
		check(Physics.pocket_support_depth(aperture_centre+inward*(outer+1.0),aperture_centre,Physics.RADIUS)<0.0001,"flat cloth beyond recess %d" % i)
		check(Physics.pocket_support_depth(aperture_centre+inward*(outer-2.0),aperture_centre,Physics.RADIUS)>0.0,"extended recess %d" % i)
		check(Physics.pocket_support_depth(aperture_centre-inward*(opening+1.0),aperture_centre,Physics.RADIUS)<0.0001,"no recess under moulding %d" % i)
		var depth: float = Physics.pocket_support_depth(aperture_centre+inward*(opening+1.0),aperture_centre,Physics.RADIUS)
		var max_depth: float = Physics.MIDDLE_THROAT_RECESS if i in [1,4] else Physics.CORNER_THROAT_RECESS
		check(depth>1.0 and depth<=max_depth,"cloth-only recess %d" % i)
	# Reproduce the low-speed approach at every real throat, rather than
	# starting the drop already inside the well. Both ball sizes must
	# stay supported while their centres are outside the aperture.
	for index in range(6):
		for number in [0,1]:
			for speed in [12.0,30.0,60.0]:
				sim.empty_table()
				var gentle = sim.balls[number]
				var centre: Vector2 = sim.pockets[index]
				var inward: Vector2 = Physics._pocket_inward(centre)
				var start_distance := 24.5 if index==1 or index==4 else 42.0
				gentle.active = true
				gentle.pos = centre+inward*start_distance
				gentle.previous_pos = gentle.pos
				gentle.vel = -inward*speed
				gentle.roll = gentle.vel
				var gentle_entered := false
				var supported := true
				var gentle_chute := false
				for tick in range(1200):
					sim.advance(Physics.STEP)
					gentle_entered = gentle_entered or gentle.drop>0.0
					if gentle.drop>0.0 and gentle.drop_stage==0 and gentle.pos.distance_to(centre)>Physics.pocket_centre_limit(gentle) and (gentle.pos-centre).dot(inward)>0.0 and gentle.drop_velocity.dot(gentle.pos-centre)<=0.0:
						var bound: float = Physics.pocket_support_depth(gentle.pos,centre,gentle.radius)
						supported = supported and gentle.drop_depth<=bound+0.1
					gentle_chute = gentle_chute or gentle.drop_stage==2
					if gentle_entered and gentle.drop<=0.0:
						break
					if not sim.moving():
						break
				check(gentle_entered and supported and gentle_chute and gentle.drop_committed and sim.return_numbers==[gentle.number],"slow throat support pocket %d ball %d speed %.0f" % [index,number,speed])
	# A fast direct middle shot can rebound out while a slow one falls.
	for index in [1,4]:
		sim.empty_table()
		var entry = sim.balls[1]
		var centre: Vector2 = sim.pockets[index]
		var inward: Vector2 = Physics._pocket_inward(centre)
		entry.active = true
		entry.pos = centre+inward*58.0
		entry.previous_pos = entry.pos
		entry.vel = -inward*2500.0
		entry.roll = entry.vel
		var entered := false
		var returned := false
		for tick in range(720):
			sim.advance(Physics.STEP)
			entered = entered or entry.drop>0.0
			if entered and entry.active:
				returned = true
				break
			if not sim.moving():
				break
		check(entered and returned and sim.pocketed_numbers.is_empty() and sim.return_numbers.is_empty(),"hard middle entry rebounds to slate without scoring %d" % index)
	# A hard corner entry must make repeated physical impacts without
	# crossing the radius-inset back wall or increasing horizontal energy.
	for index in [0,2,3,5]:
		sim.empty_table()
		var rattling = sim.balls[1]
		var centre: Vector2 = sim.pockets[index]
		var inward: Vector2 = Physics._pocket_inward(centre)
		var tangent := Vector2(-inward.y,inward.x)
		rattling.active = true
		rattling.pos = centre+inward*4.0+tangent*3.0
		rattling.vel = -inward*2100.0+tangent*420.0
		rattling.roll = rattling.vel
		sim._pot(rattling,centre)
		var contained := true
		for tick in range(720):
			if rattling.drop<=0.0 or rattling.drop_stage==2:
				break
			sim._pocket_step(rattling,Physics.STEP)
			if rattling.drop_stage!=2:
				contained = contained and rattling.pos.distance_to(centre)<=Physics.pocket_centre_limit(rattling)+0.01
		print("SCIENCE RATTLE corner ",index," wall impacts ",rattling.drop_wall_hits)
		check(contained,"whole ball remains within pocket back edge %d" % index)
		check(rattling.drop_wall_hits>=2,"hard corner entry physically rattles more than once %d" % index)
	# Recording 25583: white approaches the short rail just below its
	# rounded top shoulder. A later jaw contact must not replace the
	# earlier straight-face collision. Coordinates are reconstructed
	# from the video; initial angular state is not directly measured.
	sim.empty_table()
	var rail_ball = sim.balls[0]
	var rail_start := Vector2(178.0,180.0)
	var rail_dir := Vector2(-1000.0,300.0).normalized()
	var hit_first: Vector4 = sim._rail_hit(rail_start,rail_dir,20.0,rail_ball.radius)
	check(hit_first.z>=0.0 and hit_first.w==0.0 and Vector2(hit_first.x,hit_first.y).dot(Vector2.RIGHT)>0.999,"short straight cushion wins over neighbouring jaw")
	var short_rail_rebound_ok := true
	for mirror_x in [false,true]:
		for mirror_y in [false,true]:
			for shot_speed in [500.0,1100.0,1800.0]:
				sim.empty_table()
				rail_ball = sim.balls[0]
				var sign_x := -1.0 if mirror_x else 1.0
				var sign_y := -1.0 if mirror_y else 1.0
				rail_ball.pos = Vector2(1280.0-rail_start.x if mirror_x else rail_start.x,744.0-rail_start.y if mirror_y else rail_start.y)
				rail_ball.previous_pos = rail_ball.pos
				rail_ball.vel = Vector2(-sign_x,0.3*sign_y).normalized()*shot_speed
				rail_ball.roll = rail_ball.vel
				rail_ball.side = 0.0
				for tick in range(120):
					sim.advance(Physics.STEP)
					if sim.white_rail_hits>0:
						break
				short_rail_rebound_ok = short_rail_rebound_ok and sim.white_rail_hits>0 and rail_ball.vel.x*sign_x>shot_speed*0.40
				for tick in range(24):
					sim.advance(Physics.STEP)
				var clearance: float = rail_ball.pos.x-Physics.LEFT-rail_ball.radius if not mirror_x else Physics.RIGHT-rail_ball.pos.x-rail_ball.radius
				short_rail_rebound_ok = short_rail_rebound_ok and clearance>8.0 and rail_ball.active
	check(short_rail_rebound_ok,"12 mirrored short-rail shots rebound away from cushion instead of running along it")
	# Approximate the complete two-rail trajectory observed at t=0 to
	# t=0.35s. Video supplies planar position/velocity, not angular state.
	var replay_ok := true
	for rolling_fraction in [0.45,0.65,0.85]:
		sim.empty_table()
		rail_ball = sim.balls[0]
		rail_ball.pos = Vector2(534.66,266.93)
		rail_ball.previous_pos = rail_ball.pos
		rail_ball.vel = Vector2(-1240.0,-580.0)
		rail_ball.roll = rail_ball.vel*rolling_fraction
		rail_ball.side = 0.0
		for tick in range(240):
			sim.advance(Physics.STEP)
			if sim.white_rail_hits>=2:
				break
		var rebound_velocity: Vector2 = rail_ball.vel
		print("VIDEO 25583 reconstructed second rebound ",rolling_fraction," position ",rail_ball.pos," velocity ",rebound_velocity," contacts ",sim.white_rail_hits)
		replay_ok = replay_ok and sim.white_rail_hits>=2 and rebound_velocity.x>200.0
		for tick in range(24):
			sim.advance(Physics.STEP)
		replay_ok = replay_ok and rail_ball.pos.x>Physics.LEFT+rail_ball.radius+10.0 and rail_ball.active
	check(replay_ok,"reconstructed two-cushion video shot leaves short rail across estimated rolling states")
	# Validate complete physical-profile shots (including high speed break).
	sim.rack()
	check(sim.strike(Vector2.RIGHT,1.0),"physical profile accepts break")
	for tick in range(2400):
		sim.advance(1.0/60.0)
		if not sim.moving():
			break
	check(not sim.moving() and sim.first_contact>=1 and sim.escaped.is_empty(),"physical break settles without escaped balls")
	print("SCIENCE FAILURES ",failures)
	quit(1 if failures else 0)

func english_rebound(tip: float) -> float:
	var sim := Physics.new()
	sim.empty_table()
	sim.strike(Vector2.UP,0.55,Vector2(tip,0))
	var white = sim.balls[0]
	Physics._rail_impulse(white,Vector2.DOWN,false)
	return white.vel.x

func contact_roll(power: float,tip: float,distance: float) -> float:
	var sim := Physics.new()
	sim.empty_table()
	var white = sim.balls[0]
	var object = sim.balls[1]
	object.active = true
	white.pos = Vector2(400,372)
	white.previous_pos = white.pos
	object.pos = white.pos+Vector2(distance,0)
	object.previous_pos = object.pos
	sim.strike(Vector2.RIGHT,power,Vector2(0,tip))
	for tick in range(2400):
		sim.advance(Physics.STEP)
		if sim.first_contact>=1:
			return white.roll.x
	return 100000.0

func head_on_finish(tip: float) -> float:
	var sim := Physics.new()
	sim.empty_table()
	var white = sim.balls[0]
	var object = sim.balls[1]
	white.pos = Vector2(500,372)
	white.previous_pos = white.pos
	object.active = true
	object.pos = Vector2(550,372)
	object.previous_pos = object.pos
	sim.strike(Vector2.RIGHT,0.65,Vector2(0,tip))
	for tick in range(240):
		sim.advance(Physics.STEP)
		if sim.first_contact>=1:
			var at_contact: float = white.pos.x
			for after in range(120):
				sim.advance(Physics.STEP)
			return white.pos.x-at_contact
	return 0.0

func spin_throw(side: float) -> float:
	var sim := Physics.new()
	sim.empty_table()
	var a = sim.balls[1]
	var b = sim.balls[2]
	a.active = true
	b.active = true
	a.pos = Vector2(500,372)
	b.pos = a.pos+Vector2(a.radius+b.radius-0.001,0)
	a.vel = Vector2(700,0)
	a.side = side
	sim._collide(1,2,Physics.STEP,false)
	return b.vel.y

func angled_rail(side: float,jaw: bool) -> float:
	var sim := Physics.new()
	sim.empty_table()
	var white = sim.balls[0]
	white.vel = Vector2(400,-600)
	white.roll = white.vel
	white.side = side
	Physics._rail_impulse(white,Vector2.DOWN,jaw)
	return white.vel.x
