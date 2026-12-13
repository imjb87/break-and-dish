extends SceneTree
const Physics = preload("res://scripts/pool_physics.gd")
const Match = preload("res://scripts/international_match.gd")
const AI = preload("res://scripts/computer_player.gd")
var failed := 0

func check(ok: bool,label: String) -> void:
	if not ok:
		failed += 1
		push_error(label)

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var sim := Physics.new()
	var ref := Match.new()
	ref.reset_frame(1)
	var bot := AI.new()
	bot.rng.seed = 40
	for level in range(1,11):
		bot.level = level
		var err := bot.aim_error()
		bot.start(sim,ref)
		var choice := bot.choose()
		check(not choice.is_empty() and is_equal_approx(float(choice["power"]),AI.BREAK_POWER),"Equal break strength level %d" % level)
		# Force identical planned shots at every skill, including both soft
		# and full-power strokes. Only the direction may be perturbed.
		for planned_power in [0.08,0.45,1.0]:
			bot.reset()
			bot.candidates.append({"origin":Vector2(400,372),"direction":Vector2.RIGHT,"power":planned_power,"spin":Vector2.ZERO,"value":100.0,"kind":"pot"})
			for attempt in range(12):
				var stroke := bot.choose()
				check(is_equal_approx(float(stroke["power"]),float(planned_power)),"Identical power at level %d" % level)
				var direction: Vector2 = stroke["direction"]
				check(absf(direction.angle())<=err+0.00001,"Aim error bounded by level %d" % level)
		check(sim.balls[0].pos==Vector2(400,372) and not sim.moving(),"Planning cannot alter live table")
		if level<10:
			bot.level += 1
			check(bot.aim_error()<err,"Aim skill increases")
	# A simple straight pot, with ball in hand. Higher levels should
	# actually use a valid geometric shot, not manipulate the live balls.
	sim.empty_table()
	sim.place_white(Vector2(640,410))
	sim.place_object(9,Vector2(640,260))
	sim.place_object(1,Vector2(900,500))
	ref.reset_frame(1)
	ref.breaking = false
	ref.groups = [Physics.Kind.RED,Physics.Kind.YELLOW]
	ref.placement = 1
	bot.level = 10
	bot.start(sim,ref)
	check(not bot.candidates.is_empty() and bot.candidates[0]["kind"]=="pot","Expert selects a direct pot")
	print("Starting physics previews")
	var start_at: Vector2 = sim.balls[0].pos
	var deadline := Time.get_ticks_msec()+6500
	while not bot.search_slice() and Time.get_ticks_msec()<deadline:
		pass
	check(bot.finished_trials>0 and sim.balls[0].pos==start_at and not sim.moving(),"Private physics search finishes without live mutation")
	var shot := bot.choose()
	check(sim.can_place_white(shot["origin"]),"Legal ball in hand")
	check(bot.verified_pots>0,"Expert found a physically verified pot")
	# The selected shot must actually pot a ball and keep the visit.
	check(sim.place_white(shot["origin"]) and sim.strike(shot["direction"],shot["power"],shot["spin"]),"Execute expert shot")
	ref.begin_shot(sim)
	for step in range(AI.MAX_PREVIEW_STEPS):
		if not sim.moving():
			break
		sim._step()
	ref.resolve(sim)
	check(not sim.moving() and ref.player==1 and ref.phase==Match.Phase.AIM and sim.potted.has(Physics.Kind.YELLOW),"Expert converts a straightforward pot")
	# A deterministic two-ball finish: actual yellow then actual black.
	sim.empty_table()
	sim.place_white(Vector2(640,410))
	sim.place_object(9,Vector2(640,260))
	sim.place_object(8,Vector2(640,500))
	ref.reset_frame(1)
	ref.breaking = false
	ref.groups = [Physics.Kind.RED,Physics.Kind.YELLOW]
	ref.placement = 1
	bot.level = 10
	bot.start(sim,ref)
	bot.start_async()
	deadline = Time.get_ticks_msec()+9500
	while not bot.poll_search() and Time.get_ticks_msec()<deadline:
		OS.delay_msec(5)
	shot = bot.choose()
	check(bot.verified_pots>0,"Worker verifies legal opening pot")
	print("Pattern search: ",bot.finished_trials," trials, ",bot.next_shots_tested," second shots")
	check(sim.place_white(shot["origin"]) and sim.strike(shot["direction"],shot["power"],shot["spin"]),"Execute pattern opener")
	ref.begin_shot(sim)
	for step in range(AI.MAX_PREVIEW_STEPS):
		if not sim.moving():
			break
		sim._step()
	ref.resolve(sim)
	check(ref.player==1 and ref.phase==Match.Phase.AIM and ref.ball_on(sim)==Physics.Kind.BLACK,"Pattern opener leaves black on")
	if ref.phase==Match.Phase.AIM and ref.player==1:
		bot.start(sim,ref)
		bot.start_async()
		deadline = Time.get_ticks_msec()+9500
		while not bot.poll_search() and Time.get_ticks_msec()<deadline:
			OS.delay_msec(5)
		shot = bot.choose()
		check(sim.strike(shot["direction"],shot["power"],shot["spin"]),"Execute pattern black")
		ref.begin_shot(sim)
		for step in range(AI.MAX_PREVIEW_STEPS):
			if not sim.moving():
				break
			sim._step()
		ref.resolve(sim)
		check(ref.phase==Match.Phase.FRAME_OVER and ref.winner==1,"Expert clears yellow and black in one visit")
	# At level ten the break position must still vary.
	var origins := {}
	for k in range(8):
		sim.rack()
		ref.reset_frame(1)
		bot.start(sim,ref)
		shot = bot.choose()
		origins[str(shot["origin"])] = true
	check(origins.size()>=5,"Expert break locations vary")
	bot.reset()
	# Exercise the actual gameplay scene, including the human input gate,
	# alternating breaks, first-to score, final reset and a real AI stroke.
	print("Preview checks complete: ",bot.finished_trials)
	set_meta("match_setup",{"computer":true,"difficulty":7,"best_of":5})
	change_scene_to_file("res://scenes/practice.tscn")
	await process_frame
	await process_frame
	var game = current_scene
	print("Scene loaded")
	game.set_process(false)
	check(game.computer_mode and game.computer_level==7 and game.best_of==5 and game.referee.player==0,"Scene configuration")
	for n in [3,5,7,9,11]:
		game.best_of = n
		game.referee.scores[0] = int((n-1)/2)
		game.referee.scores[1] = 0
		check(not game._match_finished(),"Match not finished early")
		game.referee.scores[0] += 1
		check(game._match_finished(),"Best-of threshold")
	game.best_of = 5
	game.referee.scores[0] = 1
	game.referee.scores[1] = 0
	game.referee.finish(true,"test")
	game.modal_progress = 1.0
	game.replay_transition = true
	game._update_overlay_motion(1.0)
	check(game.referee.breaker==1 and game.referee.scores==[2,0] and game.referee.player==1,"Next frame alternates break and preserves score")
	game._begin(0,Vector2(700,360))
	check(game.pointer==-2,"Human cannot aim computer turn")
	game.computer_level = 1
	game._process(0.7)
	game._process(0.7)
	game._process(0.2)
	game._process(0.1)
	check(game.referee.phase==Match.Phase.SHOT and game.sim.moving(),"Computer executes real stroke")
	check(is_equal_approx(float(game.sim.last_power),AI.BREAK_POWER),"Live computer break uses common power")
	game.referee.scores[0] = 3
	game.referee.scores[1] = 0
	game.referee.phase = Match.Phase.FRAME_OVER
	game.modal_progress = 1.0
	game.replay_transition = true
	game._update_overlay_motion(1.0)
	check(game.referee.scores==[0,0] and game.referee.breaker==0 and game.referee.player==0,"Replay after match starts new match")
	# Test actual result-screen navigation in both offline modes, including
	# an intermediate computer frame and a completed best-of match.
	for mode in [0,1,2]:
		if mode>0:
			set_meta("match_setup",{"computer":mode==1,"difficulty":7,"best_of":5})
			change_scene_to_file("res://scenes/practice.tscn")
			await process_frame
			await process_frame
			game = current_scene
			game.set_process(false)
		game.referee.scores[0] = 1 if mode==1 else 3
		game.referee.phase = Match.Phase.FRAME_OVER
		game.modal_progress = 1.0
		game._begin(0,game.RESULT_LEAVE.get_center())
		game._end(0,game.RESULT_LEAVE.get_center(),false)
		check(game.leaving_match and not game.replay_transition and game.game_menu==game.GameMenu.CLOSED,"Leave result without confirmation, mode %d" % mode)
		game._process(0.06)
		check(game.modal_progress>0.0 and game.modal_progress<1.0 and current_scene==game,"Animated result exit, mode %d" % mode)
		game._process(0.3)
		await process_frame
		await process_frame
		check(current_scene!=null and current_scene.scene_file_path=="res://scenes/main_menu.tscn","Leave returns to main menu, mode %d" % mode)
	print("Computer checks: ",failed," failures")
	quit(1 if failed else 0)
