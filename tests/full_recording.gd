extends SceneTree
const Physics = preload("res://scripts/pool_physics.gd")
# 10Hz frame samples from 25428.mp4, 54.7 to 59.0 seconds.
# The source cue ball is not the smaller English white, so preserve the
# measured contact normal when positioning the object rather than imposing
# a different cut angle. Source release estimated from pre-contact movement.
const REFERENCE := [[794.3,312.28],[783.95,434.01],[737.69,265.87],[696.42,173.24],[670.31,299.4],[644.52,419.87],[623.71,437.9],[608.1,351.21],[595.35,285.18],[579.47,203.26],[562.83,164.23],[552.68,224.59],[541.62,281.91],[533.44,319.25],[521.83,365.8],[510.33,404.76],[498.18,442.27],[487.34,476.5],[478.29,458.16],[469.48,436.58],[460.56,421.31],[451.53,405.76],[442.68,390.37],[433.66,375.16],[425.43,361.24],[417.13,346.84],[408.78,332.32],[400.84,318.86],[392.92,305.48],[385.11,292.16],[377.49,279.19],[370.1,266.46],[362.82,253.95],[355.74,241.72],[348.77,229.8],[341.8,218.13],[335.36,206.75],[328.84,195.71],[322.14,184.41],[316.28,174.35],[310.18,164.0],[304.28,153.72],[298.79,144.3],[293.45,140.67]]
const SCALE := 960.0/731.0
const ORIGIN := Vector2(237.0,127.0)
const BASE := Vector2(160,132)
const WHITE_START := Vector2(782.215,192.0)
const GHOST := Vector2(807.245,445.0)
const OBJECT_CENTRE := Vector2(829.2,450.7)

static func setup(sim: Physics) -> Vector2:
	sim.empty_table()
	var direction := (GHOST-WHITE_START).normalized()
	var normal := (OBJECT_CENTRE-GHOST).normalized()
	var white = sim.balls[0]
	white.pos = BASE+(WHITE_START-ORIGIN)*SCALE
	white.previous_pos = white.pos
	var object = sim.balls[1]
	object.active = true
	object.pos = BASE+(GHOST-ORIGIN)*SCALE+normal*(white.radius+object.radius)
	object.previous_pos = object.pos
	return direction

func measure(continuous: bool,physical: bool=false) -> Dictionary:
	var sim := Physics.new()
	sim.continuous_contacts = continuous
	sim.physical_contacts = physical
	var direction := setup(sim)
	sim.strike(direction,1.0)
	var tick := 0
	var error := 0.0
	var points: Array = []
	for i in range(REFERENCE.size()):
		var target := roundi((0.052+i*0.1)/Physics.STEP)
		while tick<target:
			sim.advance(Physics.STEP)
			tick += 1
		var observed := Vector2(REFERENCE[i][0],REFERENCE[i][1])
		var predicted: Vector2 = ORIGIN+(sim.balls[0].pos-BASE)/SCALE
		error += observed.distance_squared_to(predicted)
		points.append([predicted.x,predicted.y])
		print("FULL TRACE ",continuous," ",i," observed ",observed," predicted ",predicted)
	return {"rmse":sqrt(error/REFERENCE.size()),"pots":sim.pocketed_numbers.duplicate(),"first_contact":sim.first_contact,"rail_contacts":sim.white_rail_hits,"points":points}

func _initialize() -> void:
	var old := measure(false)
	var new := measure(true)
	var physical := measure(true,true)
	print("PHYSICAL FULL REPLAY RMSE ",physical.rmse," pots ",physical.pots," contact ",physical.first_contact)
	print("FULL REPLAY old RMSE ",old.rmse," new RMSE ",new.rmse," / 731 reference px")
	print("FULL REPLAY old pots ",old.pots," new pots ",new.pots," first contact ",new.first_contact," rail hits ",new.rail_contacts)
	var file := FileAccess.open("user://full_replay.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"observed":REFERENCE,"old":old,"new":new,"physical":physical}))
	file.close()
	# Diagnostic baseline; a poor trajectory must remain visible in the report.
	quit(0 if new.first_contact==1 and physical.first_contact==1 else 1)
