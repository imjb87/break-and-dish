extends RefCounted
const Physics = preload("res://scripts/pool_physics.gd")
const SHOT_SECONDS := 45.0
const OPEN := -1
enum Phase { AIM, SHOT, RECOVERY, FRAME_OVER }

var phase := Phase.AIM
var player := 0
var breaker := 0
var groups: Array[int] = [OPEN, OPEN]
var scores: Array[int] = [0, 0]
var breaking := true
var clock := SHOT_SECONDS
var message := "Player 1 to break"
var winner := -1
var target := OPEN
var placement := 0 # 0 normal, 1 anywhere, 2 baulk
var touching_on := false
var foul_serial := 0
var last_foul_player := -1
var last_foul_reason := ""
var last_foul_target := OPEN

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

func ball_on(sim) -> int:
	var group := groups[player]
	if group!=OPEN and colour_left(sim,group)==0:
		return Physics.Kind.BLACK
	return group

func group_name(group: int) -> String:
	return "reds" if group==Physics.Kind.RED else "yellows"

func turn_notice(sim) -> String:
	if ball_on(sim)==Physics.Kind.BLACK:
		return "Player %d on the black" % (player+1)
	if groups[player]==OPEN:
		return "Open table • Player %d to play" % (player+1)
	return "Player %d to play" % (player+1)

func kind_on(kind: int, on_kind: int) -> bool:
	return kind==on_kind if on_kind!=OPEN else (kind==Physics.Kind.RED or kind==Physics.Kind.YELLOW)

# Warning only: a cushion-first shot can still be legal. A touching
# ball on counts as first contact when the cue ball is played away.
func illegal_aim(sim, hit: int, direction: Vector2) -> bool:
	var on_kind := ball_on(sim)
	var legal_touching := false
	for i in range(1,sim.balls.size()):
		var ball = sim.balls[i]
		if not ball.active:
			continue
		var offset: Vector2 = ball.pos-sim.balls[0].pos
		if offset.length()<=ball.radius+Physics.WHITE_RADIUS+0.15:
			if direction.normalized().dot(offset.normalized())>0.001:
				return true
			legal_touching = legal_touching or kind_on(ball.kind,on_kind)
	if legal_touching or hit<=0 or hit>=sim.balls.size():
		return false
	return not kind_on(sim.balls[hit].kind,on_kind)

func begin_shot(sim) -> void:
	phase = Phase.SHOT
	target = ball_on(sim)
	touching_on = false
	for i in sim.touching:
		var kind: int = sim.balls[i].kind
		if kind_on(kind,target):
			touching_on = true
	placement = 0

func foul(reason: String) -> void:
	last_foul_player = player
	last_foul_reason = reason
	last_foul_target = target
	foul_serial += 1
	player = opponent()
	placement = 1
	breaking = false
	phase = Phase.RECOVERY
	message = reason

func timeout() -> void:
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
	# No minimum break points or re-racks. Ordinary shot rules apply.
	# Keep the black on the table if it happens to fall on the opening shot.
	var was_break := breaking
	breaking = false
	if was_break and black and not respots.has(8):
		respots.append(8)
	var contact_kind := OPEN
	var contact_number := -1
	if sim.first_contact>0:
		contact_kind = sim.balls[sim.first_contact].kind
		contact_number = sim.balls[sim.first_contact].number
	var on_contact := touching_on or kind_on(contact_kind,target)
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
	if black and not was_break:
		if target!=Physics.Kind.BLACK or not reason.is_empty():
			finish(false,"Illegal eight-ball • loss of frame")
		else:
			finish(true,"Eight-ball potted • frame won")
		return respots
	if not reason.is_empty():
		foul(reason+" • ball in hand")
		return respots
	# A successful break earns another visit but never establishes a group.
	# Pots remain down; only a subsequent legal coloured pot assigns groups.
	if was_break:
		if reds or yellows:
			ready("Open table • Player %d to play" % (player+1))
		else:
			player = opponent()
			ready("Open table • Player %d to play" % (player+1))
		return respots
	if target==OPEN:
		# potted is appended when each ball commits to the pocket, in order.
		# Do not use the first object-ball contact to infer colour.
		var chosen := OPEN
		for kind in sim.potted:
			if kind==Physics.Kind.RED or kind==Physics.Kind.YELLOW:
				chosen = kind
				break
		if chosen==Physics.Kind.RED or chosen==Physics.Kind.YELLOW:
			groups[player] = chosen
			groups[opponent()] = Physics.Kind.YELLOW if chosen==Physics.Kind.RED else Physics.Kind.RED
			if ball_on(sim)==Physics.Kind.BLACK:
				ready("Player %d on %s • black ball next" % [player+1,group_name(chosen)])
			else:
				ready("Player %d on %s" % [player+1,group_name(chosen)])
			return respots
	elif sim.potted.has(target):
		# Ordinary pots need no toast; only the transition to the black does.
		ready("Player %d on the black" % (player+1) if ball_on(sim)==Physics.Kind.BLACK else "")
		return respots
	player = opponent()
	ready(turn_notice(sim))
	return respots
