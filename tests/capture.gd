extends SceneTree
const Physics = preload("res://scripts/pool_physics.gd")
const Match = preload("res://scripts/international_match.gd")

func _initialize() -> void:
	call_deferred("_capture")

func _capture() -> void:
	var scene = load("res://scenes/practice.tscn").instantiate()
	scene.match_mode = false
	scene.editor_mode = true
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
	# Capture live match HUD at two viewport widths and a frame-end state.
	scene.match_mode = true
	scene._layout()
	scene.referee.reset_frame(0)
	scene.dirty = true
	await process_frame
	await RenderingServer.frame_post_draw
	var match_open_result := root.get_texture().get_image().save_png("user://match_hud_open.png")
	var match_layout_wide: bool = scene._match_layout_clear()
	scene.referee.groups[0] = Physics.Kind.RED
	scene.referee.groups[1] = Physics.Kind.YELLOW
	scene.referee.breaking = false
	scene.referee.scores[0] = 2
	scene.referee.scores[1] = 1
	scene.referee.clock = 4.0
	scene.referee.message = "Player 1 continues"
	scene.dirty = true
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var match_hud_result := root.get_texture().get_image().save_png("user://match_hud_wide.png")
	root.size = Vector2i(1440,720)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var match_compact_result := root.get_texture().get_image().save_png("user://match_hud.png")
	var match_layout_compact: bool = scene._match_layout_clear()
	var ring_art: Image = scene.AVATAR_TURN_RING.get_image()
	var ring_ok: bool = ring_art.get_pixel(164,30).a>0.8 and ring_art.get_pixel(30,164).a>0.8 and ring_art.get_pixel(297,164).a>0.8 and ring_art.get_pixel(164,297).a>0.8 and ring_art.get_pixel(164,164).a<0.01
	# Match control artwork at partial power and an off-centre spin setting.
	scene.power = 0.65
	scene.wheel_offset = 3.0
	scene.spin = Vector2(0.32,-0.4)
	scene.dirty = true
	await process_frame
	await RenderingServer.frame_post_draw
	var match_controls_result := root.get_texture().get_image().save_png("user://match_hud_controls.png")
	scene.power = 0.0
	scene.spin = Vector2.ZERO
	# Capture the original spin picker and populated tray.
	scene.referee.clock = 32.0
	scene._begin(0,scene._spin_rect().get_center())
	var spin_open_ok: bool = scene.spin_open
	scene.spin_tween = 1.0
	scene.dirty = true
	await process_frame
	await RenderingServer.frame_post_draw
	var match_spin_result := root.get_texture().get_image().save_png("user://match_spin.png")
	scene._begin(0,scene.SPIN_CENTER-Vector2(0,129))
	scene._end(0,scene.SPIN_CENTER-Vector2(0,129),false)
	var match_spin_ok: bool = spin_open_ok and not scene.spin_open and absf(scene.spin.y+0.5)<0.001
	scene.spin = Vector2.ZERO
	scene.spin_tween = 0.0
	# Pot one selected ball; the next ball stays in its numbered slot.
	scene._update_match_indicators(1.0)
	var stable_slot: Vector2 = scene.hud_sprites[1].position
	scene.sim.balls[1].active = false
	scene._update_match_indicators(scene.HUD_FADE_SECONDS*0.5)
	scene._sync_spheres()
	var fade_mid: bool = scene.hud_sprites[0].visible and scene.hud_sprites[0].modulate.a>0.0 and scene.hud_sprites[0].modulate.a<1.0
	var stable_ok: bool = scene.hud_sprites[1].position.distance_to(stable_slot)<0.01 and scene.hud_sprites[1].modulate.a>0.99
	scene._update_match_indicators(scene.HUD_FADE_SECONDS)
	scene._sync_spheres()
	var fade_ok: bool = fade_mid and stable_ok and not scene.hud_sprites[0].visible
	scene.sim.balls[1].active = true
	scene._update_match_indicators(1.0)
	for i in range(1,7):
		var ball = scene.sim.balls[i]
		ball.active = false
		scene.sim.return_numbers.append(ball.number)
		scene.return_progress.append(1.0)
	scene._update_match_indicators(1.0)
	scene.dirty = true
	await process_frame
	await RenderingServer.frame_post_draw
	var match_return_result := root.get_texture().get_image().save_png("user://match_return.png")
	# Mirror the active state at a normal clock value and a partial rack.
	scene.referee.player = 1
	scene.referee.clock = 31.0
	scene.break_placement = false
	scene.referee.message = "Player 2 to play"
	scene.dirty = true
	await process_frame
	await RenderingServer.frame_post_draw
	var match_other_result := root.get_texture().get_image().save_png("user://match_hud_other.png")
	# Check the actual toast receives a useful colour-assignment message.
	scene.notice_display_text = ""
	scene.notice_display_kind = ""
	scene.notice_slide = 0.0
	scene.referee.ready("Player 2 on yellows")
	scene.ball_in_hand = false
	scene._update_match_feedback(0.01)
	scene._update_match_feedback(0.4)
	var group_notice_ok: bool = scene.notice_display_text=="Player Two on yellows" and scene.notice_display_kind=="status" and scene.notice_slide==1.0
	scene.dirty = true
	await process_frame
	await RenderingServer.frame_post_draw
	var group_notice_result := root.get_texture().get_image().save_png("user://match_hud_group.png")
	# Real rendered wrong-colour guide and referee notifications.
	scene.return_progress.clear()
	scene.sim.empty_table()
	scene.sim.place_white(Vector2(480,360))
	scene.sim.place_object(1,Vector2(720,360))
	scene.sim.place_object(9,Vector2(850,490))
	scene.referee.player = 1
	scene.referee.groups[0] = Physics.Kind.RED
	scene.referee.groups[1] = Physics.Kind.YELLOW
	scene.referee.last_foul_target = Physics.Kind.RED
	scene.referee.last_foul_player = 0
	scene.referee.last_foul_reason = "No legal first contact • ball in hand"
	scene.referee.foul_serial += 1
	scene.ball_in_hand = true
	scene.break_placement = false
	scene.angle = 0.0
	scene.trace_angle = INF
	# Isolate the new banner from any preceding screenshot's transient state.
	scene.notice_display_text = ""
	scene.notice_display_kind = ""
	scene.notice_slide = 0.0
	scene._update_match_feedback(0.01)
	scene._update_match_feedback(0.08)
	var entering_ok: bool = scene.notice_display_kind=="foul" and scene.notice_slide>0.0 and scene.notice_slide<1.0
	var entering_y: float = scene._notice_rect(scene.notice_display_text,22).position.y
	scene._update_match_feedback(0.4)
	var arrived_ok: bool = scene.notice_slide==1.0 and scene._notice_rect(scene.notice_display_text,22).position.y<entering_y
	scene.dirty = true
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var foul_result := root.get_texture().get_image().save_png("user://match_hud_foul.png")
	var notice_ok: bool = scene.notice_is_foul and scene.notice_text=="Player One failed to hit a red ball" and scene.referee.illegal_aim(scene.sim,1,Vector2.RIGHT)
	scene._update_match_feedback(4.0)
	scene._update_match_feedback(0.4)
	var hand_ok: bool = not scene.notice_is_foul and scene.ball_in_hand and scene.notice_display_kind=="hand" and scene.notice_slide==1.0
	var left_near: Vector2 = scene._match_ball_position(0,0)
	var right_near: Vector2 = scene._match_ball_position(1,0)
	var left_gap: float = scene.MATCH_AVATAR_LEFT.position.x-left_near.x-scene.HUD_SLOT_RADIUS
	var right_gap: float = right_near.x-scene.MATCH_AVATAR_RIGHT.end.x-scene.HUD_SLOT_RADIUS
	var avatar_alignment_ok: bool = absf(left_gap-scene.HUD_SLOT_GAP)<0.01 and absf(right_gap-scene.HUD_SLOT_GAP)<0.01 and absf(left_near.y+scene.HUD_SLOT_RADIUS-scene.MATCH_AVATAR_LEFT.end.y)<0.01 and absf(right_near.y+scene.HUD_SLOT_RADIUS-scene.MATCH_AVATAR_RIGHT.end.y)<0.01
	scene.dirty = true
	await process_frame
	await RenderingServer.frame_post_draw
	var hand_result := root.get_texture().get_image().save_png("user://match_hud_hand.png")
	scene.referee.finish(true,"Eight-ball potted • frame won")
	scene._update_match_feedback(1.0)
	scene.dirty = true
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var match_end_result := root.get_texture().get_image().save_png("user://match_hud_end.png")
	var result_buttons_ok: bool = scene.FRAME_MODAL.encloses(scene.RESULT_LEAVE) and scene.FRAME_MODAL.encloses(scene.NEXT_FRAME) and not scene.RESULT_LEAVE.intersects(scene.NEXT_FRAME)
	scene._begin(0,scene.RESULT_LEAVE.get_center())
	scene._end(0,scene.RESULT_LEAVE.get_center(),true)
	result_buttons_ok = result_buttons_ok and not scene.leaving_match
	scene._begin(0,scene.RESULT_LEAVE.get_center())
	scene._drag(0,scene.NEXT_FRAME.get_center())
	scene._end(0,scene.NEXT_FRAME.get_center(),false)
	result_buttons_ok = result_buttons_ok and not scene.leaving_match and not scene.replay_transition
	var old_breaker: int = scene.referee.breaker
	var old_score: int = scene.referee.scores[1]
	scene._begin(0,Vector2(200,300))
	scene._end(0,scene.NEXT_FRAME.get_center(),false)
	var outside_ok: bool = scene.referee.phase==Match.Phase.FRAME_OVER
	scene._begin(0,scene.NEXT_FRAME.get_center())
	scene._end(0,scene.NEXT_FRAME.get_center(),true)
	var cancel_ok: bool = scene.referee.phase==Match.Phase.FRAME_OVER
	scene._begin(0,scene.NEXT_FRAME.get_center())
	scene._end(0,scene.NEXT_FRAME.get_center(),false)
	scene._process(0.07)
	var replay_motion_ok: bool = scene.replay_transition and scene.modal_progress>0.0 and scene.modal_progress<1.0
	scene._process(0.3)
	var replay_ok: bool = scene.referee.phase==Match.Phase.AIM and scene.referee.breaker==1-old_breaker and scene.referee.scores[1]==old_score and scene.referee.clock==45.0
	scene.match_mode = false
	scene._layout()
	scene._reset()
	root.size = Vector2i(1607,720)
	await process_frame
	await process_frame
	# Test the actual GPU shader, not only its parameters. A descending
	# sphere overlaps the slate geometrically, but no pixels may leak out.
	var mask_ok := await _pocket_mask_check(scene)
	var depth_ok := await _spatial_pocket_check(scene)
	var cue_ok := await _spatial_cue_check(scene)
	var numbers_ok := await _spatial_numbers_check(scene)
	quit(0 if result==OK and spin_result==OK and action_result==OK and wide_result==OK and tray_result==OK and power_result==OK and matched_result==OK and hud_result==OK and match_hud_result==OK and match_compact_result==OK and match_controls_result==OK and match_end_result==OK and foul_result==OK and hand_result==OK and group_notice_ok and group_notice_result==OK and notice_ok and hand_ok and entering_ok and arrived_ok and avatar_alignment_ok and outside_ok and cancel_ok and result_buttons_ok and replay_motion_ok and replay_ok and match_open_result==OK and match_other_result==OK and match_layout_wide and match_layout_compact and ring_ok and match_spin_result==OK and match_spin_ok and fade_ok and match_return_result==OK and pickup_result==OK and legacy_result==OK and spatial_ok and mask_ok and depth_ok and cue_ok and numbers_ok and _number_atlas_clear(scene.NUMBERS.get_image()) else 1)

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

func _spatial_cue_check(scene: Node2D) -> bool:
	# Force a playing cue to cross a stationary red and the power control.
	# Check actual rendered pixels with and without the cue mesh.
	scene._reset()
	scene.set_process(false)
	scene.sim.empty_table()
	scene.sim.balls[0].pos = Vector2(400,372)
	scene.sim.balls[0].previous_pos = scene.sim.balls[0].pos
	var object = scene.sim.balls[1]
	object.active = true
	object.pos = Vector2(300,372)
	object.previous_pos = object.pos
	scene.angle = 0.0
	scene.power = 0.0
	scene.controls_slide = 0.0
	scene.placing = false
	scene.spin_open = false
	scene.gesture = ""
	scene.pointer = -2
	scene.hand_hint_consumed = true
	scene._sync_spheres()
	scene.queue_redraw()
	scene.guide_layer.queue_redraw()
	scene.hand_layer.queue_redraw()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var renderer = scene.spatial_renderer
	var with_cue: Image = renderer.view.get_texture().get_image()
	var screenshot_ok := root.get_texture().get_image().save_png("user://cue_layering.png")==OK
	var above: bool = renderer.cue.visible and renderer.cue.position.y>2.0*Physics.RADIUS/Physics.PX_PER_METRE
	var ball_px: Vector2 = renderer.camera.unproject_position(renderer.point(object.pos))
	var mask_px: Vector2 = renderer.camera.unproject_position(renderer.point(Vector2(scene.side_left_delta-8.0,372.0)))
	var mask_alpha := with_cue.get_pixel(roundi(mask_px.x),roundi(mask_px.y)).a
	renderer.cue.visible = false
	renderer.view.render_target_update_mode = SubViewport.UPDATE_ONCE
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var without_cue: Image = renderer.view.get_texture().get_image()
	var changed := 0
	for x in range(-8,9):
		for y in range(-2,3):
			var a := with_cue.get_pixel(roundi(ball_px.x)+x,roundi(ball_px.y)+y)
			var b := without_cue.get_pixel(roundi(ball_px.x)+x,roundi(ball_px.y)+y)
			if absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b)>0.18:
				changed += 1
	print("SPATIAL CUE over-ball pixels changed ",changed," masked alpha ",mask_alpha)
	return screenshot_ok and above and changed>12 and mask_alpha<0.05

func _spatial_numbers_check(scene: Node2D) -> bool:
	# Show every actual mesh and its true rotating inlay at game scale.
	scene._reset()
	scene.set_process(false)
	scene.sim.empty_table()
	scene.placing = true
	for i in range(scene.sim.balls.size()):
		var ball = scene.sim.balls[i]
		ball.active = true
		ball.pos = Vector2(390.0+float(i%8)*70.0,300.0+float(i/8)*100.0)
		ball.previous_pos = ball.pos
		ball.orientation = Basis.IDENTITY
	scene._sync_spheres()
	scene.queue_redraw()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var renderer = scene.spatial_renderer
	var frame: Image = renderer.view.get_texture().get_image()
	var readable := 0
	for i in range(1,16):
		var centre: Vector2 = renderer.camera.unproject_position(renderer.balls[i].position)
		var dark := 0
		var light := 0
		for yy in range(-4,5):
			for xx in range(-4,5):
				if Vector2(xx,yy).length()>5.0:
					continue
				var pixel := frame.get_pixel(roundi(centre.x)+xx,roundi(centre.y)+yy)
				var lum := (pixel.r+pixel.g+pixel.b)/3.0
				if lum<0.35:
					dark+=1
				if lum>0.65:
					light+=1
		if dark>=3 and light>=8:
			readable+=1
		print("BALL INLAY ",scene.sim.balls[i].number," dark ",dark," light ",light)
	var saved := root.get_texture().get_image().save_png("user://ball_inlays.png")==OK
	# Retain rotations; not screen-facing text. Test a second angle.
	for i in range(1,16):
		scene.sim.balls[i].orientation = Basis.from_euler(Vector3(0.35,-0.28,0.25))
	scene._sync_spheres()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	saved = saved and root.get_texture().get_image().save_png("user://ball_inlays_angled.png")==OK
	print("BALL INLAYS contrast passed ",readable,"/15")
	return saved and readable==15

# Check every double digit has clear separation and stays inside the ivory
# inlay even with the three locator tabs. This is the shared real atlas.
func _number_atlas_clear(atlas: Image) -> bool:
	for number in range(10,16):
		var columns := PackedInt32Array()
		columns.resize(128)
		for y in range(128):
			for x in range(128):
				if atlas.get_pixel(number*128+x,y).a>0.5:
					columns[x] += 1
					if Vector2(x-63.5,y-63.5).length()>49.5:
						push_error("Number %d crowds inlay edge" % number)
						return false
		var gap := 0
		var longest := 0
		for x in range(45,84):
			if columns[x]==0:
				gap += 1
				longest = maxi(longest,gap)
			else:
				gap = 0
		if longest<3:
			push_error("Number %d has insufficient digit spacing" % number)
			return false
	return true
