extends SceneTree
const Physics = preload("res://scripts/pool_physics.gd")

func _initialize() -> void:
	var sim := Physics.new()
	var failures := 0
	if sim.balls.size()!=16:
		failures += 1
	for i in range(1,11):
		var power := float(i)/10.0
		if Physics.shot_speed(power)<=Physics.shot_speed(power-0.1):
			failures += 1
	if absf(Physics.shot_speed(1.0)-Physics.MAX_SPEED)>0.01:
		failures += 1
	for power in [0.1,0.25,0.5,1.0]:
		sim.rack()
		for i in range(1,16):
			sim.balls[i].active = false
		var start: Vector2 = sim.balls[0].pos
		if not sim.strike(Vector2.RIGHT,power):
			failures += 1
		var max_distance := 0.0
		for tick in range(2400):
			sim.advance(1.0/60.0)
			max_distance = maxf(max_distance,start.distance_to(sim.balls[0].pos))
			if not sim.moving():
				break
		if sim.moving() or not sim.escaped.is_empty():
			failures += 1
		print("POWER ",power," initial speed ",Physics.shot_speed(power)," maximum displacement ",max_distance)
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
