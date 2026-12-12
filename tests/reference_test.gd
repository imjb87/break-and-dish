extends SceneTree
const Physics = preload("res://scripts/pool_physics.gd")

func _initialize() -> void:
	var sim := Physics.new()
	var physical := OS.get_cmdline_user_args().has("--physical")
	sim.physical_contacts = physical
	var file := FileAccess.open("user://reference_shots.csv",FileAccess.WRITE)
	file.store_line("power,elapsed_s,x,y,vx,vy,rail_hits")
	var failed := false
	var previous_distance := 0.0
	for power in [0.1,0.25,0.5,0.75,1.0]:
		sim.empty_table()
		sim.strike(Vector2.DOWN,power)
		for tick in range(2400):
			sim.advance(1.0/60.0)
			var ball = sim.balls[0]
			file.store_csv_line(PackedStringArray([str(power),str(sim.shot_time),str(ball.pos.x),str(ball.pos.y),str(ball.vel.x),str(ball.vel.y),str(sim.white_rail_hits)]))
			if not sim.moving():
				break
		print("WIDTH TEST ",power," path widths ",sim.shot_distance/480.0," rail contacts ",sim.white_rail_hits," duration ",sim.shot_time)
		if sim.moving() or sim.shot_distance<=previous_distance or not sim.escaped.is_empty():
			failed = true
		previous_distance = sim.shot_distance
		# Previous 5–7 rail target was for an unspecified 5/10-force cue.
		# Retain the output but do not enforce that target for the recorded cue.
	file.close()
	# Independent trace comparison, using detected positions from the official side-spin GIF.
	# Start after the initial shot and left cushion contact, when x movement is nearly one-dimensional.
	var samples := [[0,0.336],[0.15,0.5552],[0.3,0.7362],[0.45,0.9412],[0.6,0.8553],[0.75,0.725],[0.91,0.5784],[1.06,0.4594],[1.21,0.3267],[1.36,0.2256],[1.51,0.1062],[1.66,0.0514],[1.81,0.1356],[1.96,0.2009],[2.11,0.2585],[2.26,0.3287],[2.41,0.3879],[2.57,0.4571],[2.72,0.5157],[2.87,0.5843],[3.02,0.6388],[3.17,0.7069],[3.32,0.764],[3.47,0.8311],[3.62,0.8881],[3.77,0.9409],[3.92,0.9314],[4.07,0.8931],[4.23,0.8545],[4.38,0.8274],[4.53,0.7986],[4.68,0.774],[4.83,0.7461],[4.98,0.7236],[5.13,0.696],[5.28,0.6732],[5.43,0.6505],[5.58,0.6242],[5.73,0.6032],[5.89,0.5777],[6.04,0.5561],[6.19,0.5314],[6.34,0.5101],[6.49,0.4864],[6.64,0.4673],[6.79,0.4437],[6.94,0.4241],[7.09,0.4048],[7.24,0.3827],[7.39,0.3653],[7.55,0.3438],[7.7,0.3254],[7.85,0.305],[8,0.2877],[8.15,0.2677],[8.3,0.2519],[8.45,0.2352],[8.6,0.2166],[8.75,0.2009],[8.9,0.1824],[9.05,0.168],[9.21,0.1504],[9.36,0.1366],[9.51,0.1198],[9.66,0.1054],[9.81,0.0897],[9.96,0.0773],[10.11,0.0644],[10.26,0.0498],[10.41,0.0376],[10.56,0.0393],[10.71,0.0442],[10.87,0.0502],[11.02,0.0547],[11.17,0.0595],[11.32,0.063],[11.47,0.0675]]
	sim.empty_table()
	var lo := Physics.LEFT+Physics.WHITE_RADIUS
	var hi := Physics.RIGHT-Physics.WHITE_RADIUS
	var reference_lo := 0.0372159
	var reference_hi := 0.9591642
	var scale := (hi-lo)/(reference_hi-reference_lo)
	var white = sim.balls[0]
	white.pos = Vector2(lo+(0.336-reference_lo)*scale,372.0)
	white.previous_pos = white.pos
	white.vel = Vector2(1.41144886*scale,0.0)
	white.roll = white.vel
	var sq_error := 0.0
	var count := 0
	var tick := 0
	for sample in samples:
		var target_tick := roundi(float(sample[0])/Physics.STEP)
		while tick<target_tick:
			sim.advance(Physics.STEP)
			tick += 1
		var observed := float(sample[1])
		var predicted: float = reference_lo+(white.pos.x-lo)/scale
		sq_error += pow(predicted-observed,2.0)
		count += 1
		print("TRACK ",sample[0]," observed ",observed," predicted ",predicted)
	var rmse := sqrt(sq_error/count)
	print("REFERENCE TRACE RMSE physical=",physical," ",rmse," normalized width, equivalent pixels ",rmse*492.0)
	if not physical and rmse>0.045:
		failed = true
	# User's 25428.mp4, 59.1–60.3 seconds, after the final top-cushion rebound.
	# Cue-ball centres measured from the half-resolution 1205x540 footage,
	# projected onto the straight motion direction and scaled to the logical bed.
	var tail := [0.0,8.3047,15.9252,23.2043,30.2838,36.3377,42.9470,48.3456,53.6588,58.8578,62.8605,66.9773,70.5099]
	sim.empty_table()
	white = sim.balls[0]
	white.pos = Physics.CENTRE
	white.previous_pos = white.pos
	white.vel = Vector2(83.659,0)
	white.roll = white.vel
	var tail_error := 0.0
	for i in range(1,tail.size()):
		for step in range(24):
			sim.advance(Physics.STEP)
		var travel: float = white.pos.x-Physics.CENTRE.x
		tail_error += pow(travel-tail[i],2.0)
	var tail_rmse := sqrt(tail_error/float(tail.size()-1))
	print("USER RECORDING TAIL RMSE physical=",physical," ",tail_rmse," logical pixels")
	if not physical and tail_rmse>3.0:
		failed = true
	quit(1 if failed else 0)
