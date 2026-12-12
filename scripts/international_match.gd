extends RefCounted
const Physics = preload("res://scripts/pool_physics.gd")
const SHOT_SECONDS := 45.0
const OPEN := -1
enum Phase { AIM, SHOT, RECOVERY, BREAK_CHOICE, FRAME_OVER }

var phase := Phase.AIM
var player := 0
var breaker := 0
var groups: Array[int] = [OPEN, OPEN]
var scores: Array[int] = [0, 0]
var breaking := true
var clock := SHOT_SECONDS
var message := "Player 1 to break"
var winner := -1
var nomination := OPEN
var target := OPEN
var shot_nomination := OPEN
var choice_player := 0
var placement := 0 # 0 normal, 1 anywhere, 2 baulk
var touching_on := false

func opponent() -> int:
	return 1-player

func reset_frame(next_breaker: int) -> void:
	breaker = next_breaker
	player = breaker
	groups = [OPEN, OPEN]
	breaking = true
	winner = -1
	placement = 2
	ready("Player %d to break" % (player+1))

func ready(reason: String) -> void:
	phase = Phase.AIM
	clock = SHOT_SECONDS
	nomination = OPEN
	message = reason

func tick(delta: float) -> bool:
	if phase!=Phase.AIM:
		return false
	clock = maxf(0.0,clock-delta)
	return clock<=0.0

func colour_left(sim, group: int) -> int:
	var count := 0
	for ball in sim.balls:
		if ball.active and ball.kind==group:
			count += 1
	return count

func begin_shot(sim) -> void:
	phase = Phase.SHOT
	shot_nomination = nomination
	target = groups[player]
	if target!=OPEN and colour_left(sim,target)==0:
		target = Physics.Kind.BLACK
	touching_on = false
	for i in sim.touching:
		var kind: int = sim.balls[i].kind
		if kind==target or (target==OPEN and kind==shot_nomination):
			touching_on = true
	placement = 0

func break_points(sim) -> int:
	var scored: Dictionary = {}
	for number in sim.shot_pot_numbers:
		if number!=0:
			scored[number] = true
	for number in sim.break_crossed:
		if number!=0 and not sim.escaped_numbers.has(number):
			scored[number] = true
	return scored.size()

func illegal_break(reason: String) -> void:
	choice_player = opponent()
	phase = Phase.BREAK_CHOICE
	message = reason
	clock = 0.0

func choose_break(take: bool) -> void:
	var chosen := choice_player if take else 1-choice_player
	# A failed break does not change the alternating match schedule.
	player = chosen
	groups = [OPEN, OPEN]
	breaking = true
	placement = 2
	ready("Player %d to re-break" % (player+1))

func foul(reason: String, baulk: bool=false) -> void:
	player = opponent()
	placement = 2 if baulk else 1
	phase = Phase.RECOVERY
	message = reason

func timeout() -> void:
	if breaking:
		illegal_break("Time foul • re-rack")
	else:
		foul("Time foul • ball in hand")

func finish(won: bool, reason: String) -> void:
	winner = player if won else opponent()
	scores[winner] += 1
	phase = Phase.FRAME_OVER
	message = reason

func _rail_legal(sim, contact_number: int) -> bool:
	if not sim.cushion_after_contact:
		return false
	if contact_number<0 or sim.initial_rails.get(contact_number,[]).is_empty():
		return true
	for number in sim.rail_contacts:
		if number==0:
			return true
		for side in sim.rail_contacts[number]:
			if not sim.initial_rails.get(number,[]).has(side):
				return true
	return false

# Return object numbers to re-spot before the next visit.
func resolve(sim) -> Array[int]:
	var respots: Array[int] = []
	for number in sim.escaped_numbers:
		if number!=0:
			respots.append(number)
	var black: bool = sim.potted.has(Physics.Kind.BLACK)
	var scratch: bool = sim.potted.has(Physics.Kind.WHITE)
	var reds: bool = sim.potted.has(Physics.Kind.RED)
	var yellows: bool = sim.potted.has(Physics.Kind.YELLOW)
	if breaking:
		if break_points(sim)<3:
			illegal_break("Illegal break • %d/3 points" % break_points(sim))
			return []
		breaking = false
		if black and not respots.has(8):
			respots.append(8)
		if not sim.escaped.is_empty():
			foul("Ball off table • ball in hand")
		elif scratch:
			foul("In-off on break • baulk",true)
		elif reds or yellows:
			ready("Open table • Player %d continues" % (player+1))
		else:
			player = opponent()
			ready("Open table • Player %d" % (player+1))
		return respots
	var contact_kind := OPEN
	var contact_number := -1
	if sim.first_contact>0:
		contact_kind = sim.balls[sim.first_contact].kind
		contact_number = sim.balls[sim.first_contact].number
	var on_contact := touching_on or (contact_kind==target if target!=OPEN else (contact_kind==Physics.Kind.RED or contact_kind==Physics.Kind.YELLOW))
	var reason := ""
	if scratch:
		reason = "In-off"
	elif not sim.escaped.is_empty():
		reason = "Ball off table"
	elif sim.touching_violation:
		reason = "Failed to play away"
	elif not on_contact:
		reason = "No legal first contact"
	elif not reds and not yellows and not black and not _rail_legal(sim,contact_number):
		reason = "No cushion or pot"
	if black:
		if target!=Physics.Kind.BLACK or not reason.is_empty():
			finish(false,"Illegal eight-ball • loss of frame")
		else:
			finish(true,"Eight-ball potted • frame won")
		return respots
	if not reason.is_empty():
		foul(reason+" • ball in hand")
		return respots
	if target==OPEN:
		var chosen := OPEN
		if shot_nomination!=OPEN:
			if (contact_kind==shot_nomination or touching_on) and sim.potted.has(shot_nomination):
				chosen = shot_nomination
		elif reds and yellows:
			chosen = contact_kind
		elif reds:
			chosen = Physics.Kind.RED
		elif yellows:
			chosen = Physics.Kind.YELLOW
		if chosen==Physics.Kind.RED or chosen==Physics.Kind.YELLOW:
			groups[player] = chosen
			groups[opponent()] = Physics.Kind.YELLOW if chosen==Physics.Kind.RED else Physics.Kind.RED
			ready("Player %d on %s" % [player+1,"reds" if chosen==Physics.Kind.RED else "yellows"])
			return respots
	elif sim.potted.has(target):
		ready("Player %d continues" % (player+1))
		return respots
	player = opponent()
	ready("Player %d to play" % (player+1))
	return respots
