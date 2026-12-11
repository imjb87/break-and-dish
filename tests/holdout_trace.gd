extends SceneTree
const Physics = preload("res://scripts/pool_physics.gd")

func _initialize() -> void:
	# Independent post-rebound segment of the public topspin animation.
	# Candidate centre tracking is approximate. Initial state estimated from the
	# first two samples; subsequent points are held out. Unknown cue/spin state.
	var samples := [[0.0,0.8715],[0.45,0.8009],[0.90,0.7416],[1.36,0.7051],[1.81,0.682],[2.26,0.6608],[2.72,0.6425],[3.17,0.6275],[3.62,0.6153],[4.07,0.606],[4.53,0.6001],[4.98,0.5976],[5.43,0.5967],[5.88,0.5966]]
	var sim := Physics.new()
	sim.empty_table()
	var lo := Physics.LEFT+Physics.WHITE_RADIUS
	var hi := Physics.RIGHT-Physics.WHITE_RADIUS
	var reference_lo := 0.0372159
	var reference_hi := 0.9591642
	var scale := (hi-lo)/(reference_hi-reference_lo)
	var white = sim.balls[0]
	white.pos = Vector2(lo+(0.8715-reference_lo)*scale,372.0)
	white.previous_pos = white.pos
	white.vel = Vector2(-0.162*scale,0)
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
		if float(sample[0])>0.45:
			sq_error += pow(predicted-observed,2.0)
			count += 1
		print("HOLDOUT ",sample[0]," observed ",observed," predicted ",predicted)
	var rmse := sqrt(sq_error/count)
	print("HOLDOUT RMSE ",rmse," normalized length")
	# Diagnostic, not a release gate: source cue stats and spin state are unknown.
	quit(0)
