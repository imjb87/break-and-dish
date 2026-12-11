extends SceneTree
const Physics = preload("res://scripts/pool_physics.gd")

func _initialize() -> void:
	var sim := Physics.new()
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
		if power==1.0 and (sim.white_rail_hits<5 or sim.white_rail_hits>7):
			failed = true
	file.close()
	quit(1 if failed else 0)
