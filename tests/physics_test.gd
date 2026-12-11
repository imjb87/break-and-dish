extends SceneTree
const Physics = preload("res://scripts/pool_physics.gd")

func _initialize() -> void:
	var sim := Physics.new()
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
