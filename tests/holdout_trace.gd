extends SceneTree
const Physics = preload("res://scripts/pool_physics.gd")

func _initialize() -> void:
	# Two separated free-motion segments from a different official clip.
	# Frame review shows an intervening object-ball interaction; the original
	# contiguous free-roll assumption was invalid. Seed the state separately.
	segment("pre interaction",[[0.0,0.8715,0.2300],[0.45,0.8009,0.2262],[0.9,0.7416,0.2278]],Vector2(-0.162,-0.009))
	segment("post interaction",[[0.0,0.7051,0.2359],[0.45,0.6820,0.2402],[0.9,0.6608,0.2442],[1.36,0.6425,0.2479],[1.81,0.6275,0.2505],[2.26,0.6153,0.2531],[2.71,0.6060,0.2546],[3.17,0.6001,0.2559],[3.62,0.5976,0.2562],[4.07,0.5967,0.2566],[4.52,0.5966,0.2566]],Vector2(-0.053,0.010))
	# Backspin clip, after the cue ball has cleared the yellow-ball interaction.
	segment("backspin free tail",[[0.0,0.0992,0.1757],[0.45,0.1105,0.152],[0.9,0.12,0.133],[1.36,0.1281,0.117],[1.81,0.1355,0.1028],[2.26,0.141,0.0912],[2.71,0.1452,0.0829],[3.17,0.1481,0.077],[3.62,0.15,0.0741]],Vector2(0.026,-0.054))
	quit(0)

func segment(label: String,samples: Array,velocity: Vector2) -> void:
	var sim := Physics.new()
	sim.empty_table()
	# Reference coordinates are both normalised by the detected cloth width.
	var scale := (Physics.RIGHT-Physics.LEFT-2.0*Physics.WHITE_RADIUS)/(0.9591642-0.0372159)
	var white = sim.balls[0]
	var start := Vector2(float(samples[0][1]),float(samples[0][2]))
	white.pos = Vector2(Physics.CENTRE.x,Physics.CENTRE.y)
	var initial_position: Vector2 = white.pos
	white.previous_pos = white.pos
	white.vel = velocity*scale
	white.roll = white.vel
	var error := 0.0
	var count := 0
	var tick := 0
	for sample in samples:
		var target_tick := roundi(float(sample[0])/Physics.STEP)
		while tick<target_tick:
			sim.advance(Physics.STEP)
			tick += 1
		var observed := Vector2(float(sample[1]),float(sample[2]))
		var predicted: Vector2 = start+(white.pos-initial_position)/scale
		if float(sample[0])>0.45:
			error += predicted.distance_squared_to(observed)
			count += 1
		print("HOLDOUT ",label," ",sample[0]," observed ",observed," predicted ",predicted)
	print("HOLDOUT SEGMENT RMSE ",label," ",sqrt(error/maxi(1,count)))
