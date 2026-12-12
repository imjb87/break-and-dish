extends SceneTree
const Physics = preload("res://scripts/pool_physics.gd")

func _initialize() -> void:
	# Derived from the user's 2410x1080 recording 25428.mp4, resized to 1205x540.
	# Cushion nose separation approximately 736 px; tip travel 178..424 px.
	# Speeds from the first few pre-contact video samples, scaled to 960 logical px.
	# 0.427 and 0.415 are nearby separate pulls, used as diagnostic holdouts.
	var samples := [[0.362,573.4],[0.427,700.8],[0.415,739.5],[0.772,1657.7],[0.467,808.6],[1.0,3067.4]]
	var failed := false
	var sim := Physics.new()
	for sample in samples:
		var power := float(sample[0])
		var observed := float(sample[1])
		sim.empty_table()
		if not sim.strike(Vector2.RIGHT,power):
			failed = true
		var speed: float = sim.balls[0].vel.length()
		var error := absf(speed-observed)/observed
		print("RECORDED LAUNCH ",power," observed ",observed," engine ",speed," relative error ",error)
		if error>0.15:
			failed = true
	# Low pull is a playability calibration, not a measured reference.
	# Keep tiny shots available, boost gentle shots, and preserve the 36% anchor.
	var previous := 0.0
	for i in range(1,101):
		var speed := Physics.shot_speed(float(i)/100.0)
		if speed <= previous:
			failed = true
		previous = speed
	for sample in [[0.05,40.0],[0.10,103.0],[0.20,262.0],[0.25,355.0],[0.36,580.0],[1.0,3000.0]]:
		var speed := Physics.shot_speed(float(sample[0]))
		print("POWER CURVE ",sample[0]," speed ",speed)
		if absf(speed-float(sample[1]))>3.0:
			failed = true
	if Physics.shot_speed(0.0)!=0.0:
		failed = true
	# Full-power break/rail stress test, with substepping active.
	sim.rack()
	sim.strike(Vector2.RIGHT,1.0)
	for i in range(3600):
		sim.advance(1.0/60.0)
		if not sim.moving():
			break
	if sim.moving() or sim.first_contact<1 or not sim.escaped.is_empty():
		failed = true
	print("RECORDED LAUNCH CHECK ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
