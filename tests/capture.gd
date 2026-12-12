extends SceneTree

func _initialize() -> void:
	call_deferred("_capture")

func _capture() -> void:
	var scene = load("res://scenes/practice.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var result := image.save_png("user://practice.png")
	scene.spin_open = true
	scene.spin_tween = 1.0
	scene.dirty = true
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var spin_image := root.get_texture().get_image()
	var spin_result := spin_image.save_png("user://spin.png")
	scene.spin_open = false
	scene.drill = true
	scene._reset()
	scene.show_diagnostics = true
	scene.sim.strike(Vector2.DOWN,1.0)
	for i in range(120):
		await process_frame
	await RenderingServer.frame_post_draw
	var action_result := root.get_texture().get_image().save_png("user://action.png")
	scene.drill = false
	scene._reset()
	scene.show_diagnostics = false
	root.size = Vector2i(1607,720)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var wide_result := root.get_texture().get_image().save_png("user://wide.png")
	scene.power = 0.65
	scene.dirty = true
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var power_result := root.get_texture().get_image().save_png("user://power.png")
	scene.power = 0.0
	# Capture a populated return, not just an empty slot.
	for i in range(1,8):
		var ball = scene.sim.balls[i]
		ball.active = false
		scene.sim.pocketed_balls.append(ball.kind)
		scene.sim.pocketed_numbers.append(ball.number)
		scene.sim.return_numbers.append(ball.number)
		scene.return_progress.append(1.0)
	scene.dirty = true
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var tray_result := root.get_texture().get_image().save_png("user://tray.png")
	# Render the exact measured cut-shot arrangement, not just a fresh rack.
	scene._reset()
	var direction := preload("res://tests/full_recording.gd").setup(scene.sim)
	scene.angle = direction.angle()
	scene.power = 1.0
	scene.dirty = true
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var matched_result := root.get_texture().get_image().save_png("user://matched.png")
	quit(0 if result==OK and spin_result==OK and action_result==OK and wide_result==OK and tray_result==OK and power_result==OK and matched_result==OK else 1)
