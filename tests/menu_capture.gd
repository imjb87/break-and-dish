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
	var initial_ok: bool = not menu.opened and not menu.launching and menu.get_child_count()==0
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
	menu._process(0.4)
	menu._press(0,menu.CARD.get_center())
	menu._release(0,menu.CARD.get_center())
	menu._process(0.4)
	root.size = Vector2i(1607,720)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var wide_ok: bool = root.get_texture().get_image().save_png("user://menu_wide.png")==OK and menu.viewport_bounds.encloses(menu._mode_rect())
	menu._press(0,menu._mode_rect().get_center())
	menu._release(0,menu._mode_rect().get_center())
	await process_frame
	await process_frame
	var game = current_scene
	var game_ok: bool = game!=null and game.scene_file_path=="res://scenes/practice.tscn" and game.match_mode and game.referee.player==0 and game.referee.breaking and game.referee.clock>40.0
	var ok := home_ok and initial_ok and cancel_ok and moving_ok and drawer_ok and dismiss_ok and wide_ok and game_ok
	print("Menu checks: ",[home_ok,initial_ok,cancel_ok,moving_ok,drawer_ok,dismiss_ok,wide_ok,game_ok])
	quit(0 if ok else 1)
