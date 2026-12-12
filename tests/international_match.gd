extends SceneTree
const Physics = preload("res://scripts/pool_physics.gd")
const Match = preload("res://scripts/international_match.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func _initialize() -> void:
	var sim := Physics.new()
	var m := Match.new()
	m.reset_frame(0)
	m.begin_shot(sim)
	sim.break_crossed = {1:true,2:true}
	sim.shot_pot_numbers = [1]
	check(m.break_points(sim)==2,"Break points do not double count")
	m.resolve(sim)
	check(m.phase==Match.Phase.BREAK_CHOICE,"Illegal break choice")
	m.choose_break(true)
	check(m.player==1 and m.breaking,"Opponent takes re-break")
	m.begin_shot(sim)
	sim.break_crossed = {2:true,3:true}
	sim.shot_pot_numbers = [8]
	sim.potted = [Physics.Kind.BLACK]
	var spots := m.resolve(sim)
	check(spots==[8] and m.player==0 and m.groups==[-1,-1],"Black only break respots and passes turn")
	sim._clear_shot()
	m.begin_shot(sim)
	sim.first_contact = 1
	sim.potted = [Physics.Kind.RED]
	m.resolve(sim)
	check(m.groups[0]==Physics.Kind.RED and m.player==0,"Open table assigns colours")
	sim._clear_shot()
	m.begin_shot(sim)
	sim.first_contact = 1
	sim.potted = [Physics.Kind.YELLOW]
	m.resolve(sim)
	check(m.player==1 and m.placement==0,"Opponent-only pot is loss of turn")
	check(m.tick(45.0),"45 second expiry")
	m.timeout()
	check(m.player==0 and m.placement==1 and m.phase==Match.Phase.RECOVERY,"Time foul grants ball in hand")
	m.ready("test")
	sim._clear_shot()
	m.begin_shot(sim)
	sim.first_contact = 1
	sim.potted = [Physics.Kind.BLACK]
	m.resolve(sim)
	check(m.winner==1 and m.scores[1]==1,"Early black loses frame")
	m.reset_frame(1)
	check(m.player==1 and m.clock==45.0 and m.scores[1]==1,"Alternating break and score")
	quit(1 if failures else 0)
