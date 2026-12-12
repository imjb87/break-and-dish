extends SceneTree
const Physics = preload("res://scripts/pool_physics.gd")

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
	# The comparison is from the same scene and camera, not a mockup.
	var spatial_ok: bool = scene.use_spatial and scene.spatial_renderer.balls.size()==16 and scene.spatial_renderer.wells.size()==6
	if spatial_ok:
		var renderer = scene.spatial_renderer
		var actual: Vector2 = renderer.camera.unproject_position(renderer.balls[0].position)
		var expected: Vector2 = scene.sim.render_position(scene.sim.balls[0])+Vector2(renderer.view.size)*0.5-Vector2(640,360)
		spatial_ok = actual.distance_to(expected)<0.6
		print("SPATIAL PROJECTION error px ",actual.distance_to(expected))
		# The texture must contain actual rendered table pixels.
		var rendered: Image = renderer.view.get_texture().get_image()
		spatial_ok = spatial_ok and rendered.get_pixel(int(renderer.view.size.x/2.0),int(renderer.view.size.y/2.0)).a>0.95
	scene.set_spatial_rendering(false)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var legacy_result := root.get_texture().get_image().save_png("user://legacy.png")
	scene.set_spatial_rendering(true)
	# Record the actual held-white state as well as the idle state.
	var white_start: Vector2 = scene.sim.balls[0].pos
	scene._begin(0,white_start)
	scene._drag(0,Vector2(280,330))
	scene.dirty = true
	for frame in range(30):
		await process_frame
	await RenderingServer.frame_post_draw
	var pickup_result := root.get_texture().get_image().save_png("user://pickup.png")
	scene._end(0,Vector2(280,330),false)
	scene._reset()
	scene.dirty = true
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
	# Capture the normal HUD too, with the compact top layout.
	scene._reset()
	scene.editor_mode = false
	scene.dirty = true
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var hud_result := root.get_texture().get_image().save_png("user://hud.png")
	# Test the actual GPU shader, not only its parameters. A descending
	# sphere overlaps the slate geometrically, but no pixels may leak out.
	var mask_ok := await _pocket_mask_check(scene)
	var depth_ok := await _spatial_pocket_check(scene)
	quit(0 if result==OK and spin_result==OK and action_result==OK and wide_result==OK and tray_result==OK and power_result==OK and matched_result==OK and hud_result==OK and pickup_result==OK and legacy_result==OK and spatial_ok and mask_ok and depth_ok else 1)

func _pocket_mask_check(scene: Node2D) -> bool:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(128,128)
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var sprite := Sprite2D.new()
	sprite.texture = scene.ball_sprites[0].texture
	sprite.material = scene.ball_sprites[0].material.duplicate()
	sprite.position = Vector2(76,64)
	sprite.scale = Vector2.ONE*32.0/float(sprite.texture.get_width())
	viewport.add_child(sprite)
	var material := sprite.material as ShaderMaterial
	material.set_shader_parameter("ball_kind",0)
	material.set_shader_parameter("pocket_clip",Vector3(12.0/16.0,0.0,18.0/16.0))
	material.set_shader_parameter("pocket_mouth",Vector2.RIGHT)
	material.set_shader_parameter("pocket_mouth_width",1.5)
	material.set_shader_parameter("pocket_allow_mouth",false)
	material.set_shader_parameter("chute_clip",Vector3(0.0,0.0,2.0))
	await process_frame
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	var leaked := 0
	var visible := 0
	for y in range(48,80):
		for x in range(60,92):
			var alpha := image.get_pixel(x,y).a
			if alpha>0.05:
				if Vector2(x+0.5,y+0.5).distance_to(Vector2(64,64))>19.0:
					leaked += 1
				else:
					visible += 1
	print("RENDER POCKET MASK visible pixels ",visible," outside aperture ",leaked)
	viewport.queue_free()
	return leaked==0 and visible>100


func _spatial_pocket_check(scene: Node2D) -> bool:
	# Render controlled positions from the same floor/chute path as the
	# solver. Freeze the simulation so the screenshots are reproducible.
	scene.set_process(false)
	scene.sim.empty_table()
	var ball = scene.sim.balls[0]
	var pocket: Vector2 = scene.sim.pockets[3]
	var inward: Vector2 = Physics._pocket_inward(pocket)
	ball.drop_target = pocket
	var start: Vector2 = pocket+inward*43.0
	var outlet: Vector2 = pocket+inward*Physics.pocket_centre_limit(ball)*0.80
	var measurements: Array[float] = []
	var saved := true
	for i in range(4):
		ball.active = i==0
		ball.drop = 0.0 if i==0 else 1.0
		ball.drop_stage = 0 if i<2 else (1 if i==2 else 2)
		ball.pos = start if i==0 else (pocket if i==1 else outlet+inward*(0.0 if i==2 else 4.0))
		ball.previous_pos = ball.pos
		ball.drop_depth = [0.0,8.0,Physics.POCKET_FLOOR_DEPTH,Physics.POCKET_FLOOR_DEPTH+5.0][i]
		scene._sync_spheres()
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var renderer = scene.spatial_renderer
		var frame: Image = renderer.view.get_texture().get_image()
		var projected: Vector2 = renderer.camera.unproject_position(renderer.balls[0].position)
		var peak := 0.0
		var pixels := 0
		for y in range(-9,10):
			for x in range(-9,10):
				var c := frame.get_pixel(int(projected.x)+x,int(projected.y)+y)
				peak = maxf(peak,minf(c.r,minf(c.g,c.b)))
				if minf(c.r,minf(c.g,c.b))>0.22:
					pixels += 1
		measurements.append(peak)
		print("SPATIAL POCKET phase ",i," peak neutral light ",peak," visible neutral pixels ",pixels)
		saved = saved and frame.save_png("user://drop_phase_%d.png" % i)==OK
	# Floor must look darker than the bed but stay visible, including
	# the beginning of chute travel. Compare measured pixels, not alpha.
	return saved and measurements[0]>0.5 and measurements[1]>measurements[2] and measurements[2]<measurements[0]*0.90 and measurements[2]>0.22 and measurements[3]>0.12
