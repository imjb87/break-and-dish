extends SceneTree

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	change_scene_to_file("res://scenes/main_menu.tscn")
	await process_frame
	await process_frame
	var menu = current_scene
	await RenderingServer.frame_post_draw
	var home_ok: bool = root.get_texture().get_image().save_png("user://menu_home.png")==OK
	var initial_ok: bool = not menu.opened and not menu.launching and menu.get_child_count()==1 and menu.showcase.texture!=null
	var perspective_ok: bool = menu.showcase.renderer.camera.projection==Camera3D.PROJECTION_PERSPECTIVE and menu.showcase.renderer.camera.position.y<0.3
	var spacing_ok: bool = menu.CARD.end.y<menu.SHEET_TOP and menu._sheet_rect().size.x==menu.SHEET_WIDTH and menu.viewport_bounds.encloses(menu.CARD)
	menu._press(0,menu.CARD.get_center())
	menu._release(0,menu.CARD.get_center(),true)
	var cancel_ok: bool = not menu.opened
	menu._press(0,menu.CARD.get_center())
	menu._release(0,menu.CARD.get_center())
	menu._process(0.1)
	var moving_ok: bool = menu.progress>0.0 and menu.progress<1.0 and menu._mode_rect().position.y>menu.MODE.position.y
	menu._process(0.4)
	await process_frame
	await RenderingServer.frame_post_draw
	var drawer_ok: bool = root.get_texture().get_image().save_png("user://menu_drawer.png")==OK
	menu._press(0,Vector2(130,160))
	menu._release(0,Vector2(130,160))
	var dismiss_ok: bool = not menu.opened
	menu._process(0.08)
	var close_motion_ok: bool = menu.progress>0.0 and menu.progress<1.0
	menu._process(0.4)
	menu._press(0,menu.CARD.get_center())
	menu._release(0,menu.CARD.get_center())
	menu._process(0.4)
	root.size = Vector2i(1607,720)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var wide_ok: bool = root.get_texture().get_image().save_png("user://menu_wide.png")==OK and menu.viewport_bounds.encloses(menu._mode_rect())
	# Verify the second offline mode and its animated configuration dialog.
	menu._press(0,menu._computer_rect().get_center())
	menu._release(0,menu._computer_rect().get_center())
	menu._process(0.4)
	menu._press(0,menu._level_rect(10).get_center())
	menu._release(0,menu._level_rect(10).get_center())
	menu._press(0,menu._length_rect(4).get_center())
	menu._release(0,menu._length_rect(4).get_center())
	var setup_ok: bool = menu.configuring and menu.difficulty==10 and menu.best_of==11 and menu.viewport_bounds.encloses(menu.SETUP)
	await process_frame
	await RenderingServer.frame_post_draw
	var setup_capture: bool = root.get_texture().get_image().save_png("user://menu_computer_setup.png")==OK
	menu._press(0,menu.SETUP_CANCEL.get_center())
	menu._release(0,menu.SETUP_CANCEL.get_center())
	menu._process(0.4)
	setup_ok = setup_ok and not menu.configuring and menu.opened
	menu._press(0,menu._mode_rect().get_center())
	menu._release(0,menu._mode_rect().get_center())
	await process_frame
	await process_frame
	var game = current_scene
	var game_ok: bool = game!=null and game.scene_file_path=="res://scenes/practice.tscn" and game.match_mode and game.referee.player==0 and game.referee.breaking and game.referee.clock>40.0
	if not game_ok:
		push_error("Could not launch game from menu")
		quit(1)
		return
	var game_clock: float = game.referee.clock
	var white_at: Vector2 = game.sim.balls[0].pos
	game.spin = Vector2(0.2,-0.3)
	game._begin(0,game._match_menu_button().get_center())
	game._end(0,game._match_menu_button().get_center(),false)
	var drop_ok: bool = game.game_menu==game.GameMenu.DROPDOWN and game._match_layout_clear()
	game._process(0.08)
	var drop_motion_ok: bool = game.dropdown_progress>0.0 and game.dropdown_progress<1.0
	game._process(1.0)
	var pause_ok: bool = game.referee.clock==game_clock and game.sim.balls[0].pos==white_at
	await process_frame
	await RenderingServer.frame_post_draw
	var rendered: Image = root.get_texture().get_image()
	var dropdown_capture: bool = rendered.save_png("user://menu_game_dropdown.png")==OK
	var native_ok: bool = game.use_spatial and game.spatial_renderer.balls[0].scale.x<0.10
	if native_ok:
		var renderer = game.spatial_renderer
		for i in range(game.sim.balls.size()):
			var ball = game.sim.balls[i]
			native_ok = native_ok and absf(renderer.balls[i].scale.x-ball.radius*renderer.S)<0.0001
		# Sample clear cloth, away from the cue and rack. An unscaled
		# native mesh obscuring the table must fail the menu regression.
		var pixel: Vector2 = game.to_global(Vector2(400,500))
		var cloth := rendered.get_pixel(roundi(pixel.x),roundi(pixel.y))
		native_ok = native_ok and cloth.b>cloth.r and cloth.g>cloth.r and cloth.r<0.6
	game._begin(0,Vector2(550,360))
	game._end(0,Vector2(550,360),false)
	var outside_ok: bool = game.game_menu==game.GameMenu.CLOSED and game.sim.balls[0].pos==white_at and game.stroke_left==0.0
	game._process(0.09)
	var exit_motion_ok: bool = game.dropdown_progress>0.0 and game.dropdown_progress<1.0 and game.referee.clock==game_clock
	game._process(0.3)
	game._begin(0,game._match_menu_button().get_center())
	game._end(0,game._match_menu_button().get_center(),false)
	game._process(0.4)
	game._begin(0,game._leave_dropdown().get_center())
	game._end(0,game._leave_dropdown().get_center(),false)
	var confirm_ok: bool = game.game_menu==game.GameMenu.CONFIRM
	game._process(0.08)
	var confirm_motion_ok: bool = game.confirm_progress>0.0 and game.confirm_progress<1.0
	game._process(0.4)
	await process_frame
	await RenderingServer.frame_post_draw
	var confirm_capture: bool = root.get_texture().get_image().save_png("user://menu_game_leave.png")==OK
	game._begin(0,game.LEAVE_CONFIRM.get_center())
	game._end(0,game.LEAVE_CONFIRM.get_center(),true)
	var cancelled_touch_ok: bool = game.game_menu==game.GameMenu.CONFIRM and not game.leaving_match
	game._begin(0,game.LEAVE_CANCEL.get_center())
	game._end(0,game.LEAVE_CANCEL.get_center(),false)
	var resume_ok: bool = game.game_menu==game.GameMenu.CLOSED and game.referee.clock==game_clock and game.sim.balls[0].pos==white_at and game.spin==Vector2(0.2,-0.3)
	game._process(0.25)
	game._process(0.25)
	resume_ok = resume_ok and game.referee.clock<game_clock
	# Android back uses the identical confirmation and cannot skip it.
	game._match_back()
	var back_ok: bool = game.game_menu==game.GameMenu.CONFIRM and not game.leaving_match
	game._match_back()
	back_ok = back_ok and game.game_menu==game.GameMenu.CLOSED
	game._match_back()
	game._process(0.4)
	game._begin(0,game.LEAVE_CONFIRM.get_center())
	game._end(0,game.LEAVE_CONFIRM.get_center(),false)
	game._process(0.4)
	await process_frame
	await process_frame
	var leave_ok: bool = current_scene!=null and current_scene.scene_file_path=="res://scenes/main_menu.tscn" and not current_scene.opened
	var checks := [home_ok,initial_ok,perspective_ok,spacing_ok,cancel_ok,moving_ok,drawer_ok,dismiss_ok,close_motion_ok,wide_ok,setup_ok,setup_capture,game_ok,drop_ok,drop_motion_ok,exit_motion_ok,confirm_motion_ok,pause_ok,dropdown_capture,native_ok,outside_ok,confirm_ok,confirm_capture,cancelled_touch_ok,resume_ok,back_ok,leave_ok]
	print("Menu checks: ",checks)
	quit(1 if checks.has(false) else 0)
