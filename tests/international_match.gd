extends SceneTree
const Physics = preload("res://scripts/pool_physics.gd")
const Match = preload("res://scripts/international_match.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func fresh(sim, m) -> void:
	sim.rack()
	m.reset_frame(0)

func _initialize() -> void:
	var sim := Physics.new()
	var m := Match.new()
	fresh(sim,m)
	m.begin_shot(sim)
	sim.first_contact = 1
	sim.cushion_after_contact = true
	m.resolve(sim)
	check(m.player==1 and m.groups==[-1,-1] and not m.breaking and m.phase==Match.Phase.AIM,"Dry break needs no minimum break points or rerack")

	fresh(sim,m)
	m.begin_shot(sim)
	sim.first_contact = 1
	sim.potted = [Physics.Kind.RED]
	m.resolve(sim)
	check(m.groups==[Physics.Kind.RED,Physics.Kind.YELLOW] and m.player==0,"First legal break pot assigns colours")

	fresh(sim,m)
	m.begin_shot(sim)
	sim.first_contact = 1
	sim.potted = [Physics.Kind.YELLOW,Physics.Kind.RED]
	m.resolve(sim)
	check(m.groups==[Physics.Kind.YELLOW,Physics.Kind.RED] and m.player==0,"First potted colour wins even when first contact was a different colour")

	fresh(sim,m)
	m.begin_shot(sim)
	sim.first_contact = 1
	sim.potted = [Physics.Kind.RED,Physics.Kind.WHITE]
	m.resolve(sim)
	check(m.groups==[-1,-1] and m.player==1 and m.placement==1,"Foul pot does not assign colour; unrestricted ball in hand")
	m.ready("test")
	sim._clear_shot()
	m.begin_shot(sim)
	sim.first_contact = 1
	sim.potted = [Physics.Kind.YELLOW]
	m.resolve(sim)
	check(m.groups==[Physics.Kind.RED,Physics.Kind.YELLOW] and m.player==1,"Next legal pot assigns colour")
	sim._clear_shot()
	m.begin_shot(sim)
	sim.first_contact = 2
	sim.potted = [Physics.Kind.RED]
	m.resolve(sim)
	check(m.player==0 and m.placement==0,"Opponent-only combination pot loses visit")
	check(m.tick(45.0),"45 second expiry")
	m.timeout()
	check(m.player==1 and m.placement==1 and m.phase==Match.Phase.RECOVERY,"Time foul grants ball in hand")

	fresh(sim,m)
	check(m.tick(45.0),"Opening clock expires")
	m.timeout()
	check(m.player==1 and m.placement==1 and not m.breaking,"Opening time foul grants ball in hand, not a rerack")

	fresh(sim,m)
	m.begin_shot(sim)
	sim.first_contact = 1
	sim.potted = [Physics.Kind.BLACK]
	var spots := m.resolve(sim)
	check(spots==[8] and m.player==1 and m.groups==[-1,-1],"Black-only opening shot respots black")
	sim._clear_shot()
	m.begin_shot(sim)
	sim.first_contact = 1
	sim.potted = [Physics.Kind.RED]
	m.resolve(sim)
	check(m.groups[1]==Physics.Kind.RED and m.player==1,"Open table assignment after dry break")
	sim._clear_shot()
	m.begin_shot(sim)
	sim.first_contact = 1
	sim.potted = [Physics.Kind.BLACK]
	m.resolve(sim)
	check(m.winner==0 and m.scores[0]==1,"Early black after break loses frame")
	m.reset_frame(1)
	check(m.player==1 and m.clock==45.0 and m.scores[0]==1,"Alternating break and score")
	quit(1 if failures else 0)
