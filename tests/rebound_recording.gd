extends SceneTree
const Physics = preload("res://scripts/pool_physics.gd")
# Derived cue-ball centres from 25428.mp4, 55.4–58.9s, half-resolution frame pixels.
# Seed after the object-ball collision; this is NOT a complete replay.
const SAMPLES := [[616.81,398.17],[601.09,313.81],[584.14,227.71],[569.14,150.16],[558.19,192.35],[547.36,252.63],[537.23,302.29],[525.64,351.2],[514.35,391.69],[502.75,428.3],[491.3,463.91],[480.88,465.46],[472.38,442.88],[463.67,426.61],[454.75,411.22],[445.21,395.17],[437.17,381.05],[428.34,366.33],[420.03,351.8],[411.16,336.81],[402.83,322.47],[395.68,310.24],[387.82,296.7],[379.85,283.08],[372.24,270.15],[365.34,258.42],[358.13,246.06],[350.77,233.46],[343.94,221.7],[337.57,210.51],[330.84,199.15],[324.21,188.19],[318.11,177.55],[311.99,167.19],[306.31,157.25],[300.72,147.55]]

func measure(corrected: bool,physical: bool=false) -> float:
	var sim := Physics.new()
	sim.oblique_rail_loss = corrected
	sim.physical_contacts = physical
	sim.empty_table()
	var scale_px := 960.0/731.0
	var origin := Vector2(237.0,127.0)
	var white = sim.balls[0]
	white.pos = Vector2(Physics.LEFT,Physics.TOP)+(Vector2(616.81,398.17)-origin)*scale_px
	white.previous_pos = white.pos
	white.vel = Vector2(-162.0,-840.0)*scale_px
	white.roll = white.vel
	var error := 0.0
	for i in range(1,SAMPLES.size()):
		for j in range(24):
			sim.advance(Physics.STEP)
		var observed := Vector2(SAMPLES[i][0],SAMPLES[i][1])
		var predicted: Vector2 = origin+(white.pos-Vector2(Physics.LEFT,Physics.TOP))/scale_px
		error += predicted.distance_squared_to(observed)
		print("REBOUND TRACE ",corrected," ",i*0.1," observed ",observed," predicted ",predicted)
	return sqrt(error/float(SAMPLES.size()-1))

func _initialize() -> void:
	var before := measure(false)
	var after := measure(true)
	var physical := measure(true,true)
	print("PHYSICAL REBOUND RMSE ",physical)
	print("REBOUND RMSE reference pixels before ",before," after ",after)
	# This is a calibration regression, not independent evidence of exact parity.
	quit(0 if after<before*0.7 else 1)
