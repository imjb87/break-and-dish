extends RefCounted
## Local opponent. Plans geometrically, then previews shortlisted shots in
## a private copy of the very same physics/referee at higher difficulties.
## Only the final imperfect cue input is sent to the real table.
const Physics = preload("res://scripts/pool_physics.gd")
const Match = preload("res://scripts/international_match.gd")
const MAX_PREVIEW_STEPS := 2400
const PREVIEW_BUDGET_US := 2400
# Every opponent has the same physical shot strength, including the break.
const BREAK_POWER := 0.96
var level := 5
var rng := RandomNumberGenerator.new()
var candidates: Array[Dictionary] = []
var trial_queue: Array[Dictionary] = []
var trial = null
var trial_ref = null
var trial_candidate: Dictionary = {}
var trial_steps := 0
var best_trial: Dictionary = {}
var best_value := -INF
var finished_trials := 0
var started := false
var source = null
var rules = null

func _init() -> void:
	rng.randomize()

func skill() -> float:
	return float(clampi(level,1,10)-1)/9.0

func aim_error() -> float:
	return lerpf(0.055,0.0008,pow(skill(),0.8))

func preview_count() -> int:
	return [0,0,0,2,3,4,6,8,10,14][clampi(level,1,10)-1]

func reset() -> void:
	candidates.clear()
	trial_queue.clear()
	trial = null
	trial_ref = null
	trial_candidate = {}
	best_trial = {}
	best_value = -INF
	finished_trials = 0
	started = false
	source = null
	rules = null

func _clear(sim, a: Vector2, b: Vector2, radius: float, ignore: int) -> bool:
	var segment := b-a
	var length_sq := segment.length_squared()
	if length_sq<0.001:
		return false
	for i in range(1,sim.balls.size()):
		var ball = sim.balls[i]
		if not ball.active or i==ignore:
			continue
		var offset: Vector2 = ball.pos-a
		var t := clampf(offset.dot(segment)/length_sq,0.0,1.0)
		if ball.pos.distance_squared_to(a+segment*t)<pow(radius+ball.radius+0.25,2.0):
			return false
	return true

func _power_for_speed(speed: float) -> float:
	var low := 0.025
	var high := 1.0
	for i in range(13):
		var mid := (low+high)*0.5
		if Physics.shot_speed(mid)<speed:
			low = mid
		else:
			high = mid
	return (low+high)*0.5

func _candidate(origin: Vector2,dir: Vector2,power: float,spin: Vector2,value: float,kind: String) -> Dictionary:
	return {"origin":origin,"direction":dir.normalized(),"power":clampf(power,0.035,1.0),"spin":spin.limit_length(0.75),"value":value,"kind":kind}

func _offer_pot(sim,i: int,pocket: Vector2,origin: Vector2,placing: bool) -> void:
	var ball = sim.balls[i]
	var to_pocket: Vector2 = pocket-ball.pos
	var distance := to_pocket.length()
	if distance<1.0:
		return
	var normal := to_pocket/distance
	var ghost: Vector2 = ball.pos-normal*(ball.radius+Physics.WHITE_RADIUS+0.02)
	var cue: Vector2 = ghost-origin
	if cue.length()<2.0:
		return
	var cosine := cue.normalized().dot(normal)
	if cosine<0.16 or not _clear(sim,origin,ghost,Physics.WHITE_RADIUS,i):
		return
	if not _clear(sim,ball.pos,pocket,ball.radius,i):
		return
	if not Rect2(Physics.LEFT+Physics.WHITE_RADIUS-0.25,Physics.TOP+Physics.WHITE_RADIUS-0.25,Physics.RIGHT-Physics.LEFT-2*Physics.WHITE_RADIUS+0.5,Physics.BOTTOM-Physics.TOP-2*Physics.WHITE_RADIUS+0.5).has_point(ghost):
		return
	# Potting cost rewards straight, short, unobstructed shots. An
	# energy estimate supplies a starting power; previews refine it.
	var object_speed := sqrt(2.0*82.0*distance)+78.0
	var contact_speed := object_speed/(maxf(0.22,cosine)*0.93)
	var initial_speed := sqrt(contact_speed*contact_speed+2.0*125.0*cue.length())+45.0
	if initial_speed>Physics.MAX_SPEED*1.13:
		return
	var power := _power_for_speed(initial_speed)
	var value := 100.0+cosine*48.0-distance*0.052-cue.length()*0.037-power*16.0
	if placing:
		value += 2.0
	# Avoid driving directly through a pocket after the object ball.
	var follow := cue.normalized()-normal*cosine
	if follow.length()>0.08:
		for hole in sim.pockets:
			var offset: Vector2 = hole-ghost
			if offset.length()<200.0 and follow.normalized().dot(offset.normalized())>0.97:
				value -= 22.0
	candidates.append(_candidate(origin,cue,power,Vector2.ZERO,value,"pot"))

func _offer_safety(sim,i: int,origin: Vector2) -> void:
	var ball = sim.balls[i]
	var offset: Vector2 = ball.pos-origin
	if offset.length()<0.1:
		return
	var n := offset.normalized()
	# Choose a controlled contact towards the closest cushion, not a
	# random low-power hit that would necessarily foul on an open bed.
	var nearest := minf(minf(ball.pos.x-Physics.LEFT,Physics.RIGHT-ball.pos.x),minf(ball.pos.y-Physics.TOP,Physics.BOTTOM-ball.pos.y))
	var ghost: Vector2 = ball.pos-n*(ball.radius+Physics.WHITE_RADIUS)
	if _clear(sim,origin,ghost,Physics.WHITE_RADIUS,i):
		var speed := sqrt(2.0*140.0*offset.length()+2.0*90.0*(nearest+70.0))+140.0
		candidates.append(_candidate(origin,n,_power_for_speed(speed),Vector2.ZERO,26.0-offset.length()*0.025,"safety"))
		if level>=4:
			for side in [-1.0,1.0]:
				var cut: Vector2 = (n+n.orthogonal()*float(side)*0.55).normalized()
				var touch: Vector2 = ball.pos-cut*(ball.radius+Physics.WHITE_RADIUS)
				if _clear(sim,origin,touch,Physics.WHITE_RADIUS,i):
					candidates.append(_candidate(origin,touch-origin,_power_for_speed(speed*1.15),Vector2(0,0.12),21.0-offset.length()*0.02,"safety"))

func _offer_escape(sim,i: int,origin: Vector2) -> void:
	var ball = sim.balls[i]
	# One-cushion escape via reflected object-ball position. The real
	# cushion and jaw geometry, including losses, is used in previews.
	for edge in range(4):
		var reflected: Vector2 = ball.pos
		var rail := 0.0
		if edge<2:
			rail = Physics.LEFT+Physics.WHITE_RADIUS if edge==0 else Physics.RIGHT-Physics.WHITE_RADIUS
			reflected.x = 2.0*rail-reflected.x
		else:
			rail = Physics.TOP+Physics.WHITE_RADIUS if edge==2 else Physics.BOTTOM-Physics.WHITE_RADIUS
			reflected.y = 2.0*rail-reflected.y
		var d := reflected-origin
		var axis := d.x if edge<2 else d.y
		if absf(axis)<0.001:
			continue
		var t := (rail-(origin.x if edge<2 else origin.y))/axis
		if t<=0.0 or t>=1.0:
			continue
		var bank := origin+d*t
		if not Rect2(Physics.LEFT+Physics.WHITE_RADIUS-1.0,Physics.TOP+Physics.WHITE_RADIUS-1.0,Physics.RIGHT-Physics.LEFT-2*Physics.WHITE_RADIUS+2.0,Physics.BOTTOM-Physics.TOP-2*Physics.WHITE_RADIUS+2.0).has_point(bank):
			continue
		var near_hole := false
		for hole in sim.pockets:
			if hole.distance_to(bank)<52.0:
				near_hole = true
		if near_hole or not _clear(sim,origin,bank,Physics.WHITE_RADIUS,i) or not _clear(sim,bank,ball.pos,Physics.WHITE_RADIUS,i):
			continue
		candidates.append(_candidate(origin,d,_power_for_speed(sqrt(2.0*155.0*d.length())+320.0),Vector2.ZERO,8.0-d.length()*0.004,"escape"))

func start(sim,referee) -> void:
	reset()
	source = sim
	rules = referee
	started = true
	var origin: Vector2 = sim.balls[0].pos
	if referee.breaking:
		var start_at := Vector2(Physics.BAULK-24.0,Physics.CENTRE.y+rng.randf_range(-35.0,35.0)*(1.0-skill()))
		if sim.can_place_white(start_at):
			origin = start_at
		var apex: Vector2 = sim.balls[1].pos
		candidates.append(_candidate(origin,apex-origin,BREAK_POWER,Vector2.ZERO,100.0,"break"))
		return
	var on_kind: int = referee.ball_on(sim)
	var legal: Array[int] = []
	for i in range(1,sim.balls.size()):
		if sim.balls[i].active and referee.kind_on(sim.balls[i].kind,on_kind):
			legal.append(i)
	var hand: bool = referee.placement>0
	for i in legal:
		for pocket in sim.pockets:
			_offer_pot(sim,i,pocket,origin,false)
			if hand:
				var ball = sim.balls[i]
				var normal: Vector2 = (pocket-ball.pos).normalized()
				for distance in [85.0,155.0,245.0]:
					var at: Vector2 = ball.pos-normal*distance
					if referee.placement==2 and at.x>Physics.BAULK:
						continue
					if sim.can_place_white(at):
						_offer_pot(sim,i,pocket,at,true)
		_offer_safety(sim,i,origin)
	# Escapes are useful when there is no direct legal shot, or as a
	# stronger player's alternative to an especially risky pot.
	if candidates.is_empty() or level>=7:
		for i in legal:
			_offer_escape(sim,i,origin)
	if candidates.is_empty():
		var dir := Vector2.RIGHT
		if not legal.is_empty():
			dir = (sim.balls[legal[0]].pos-origin).normalized()
		candidates.append(_candidate(origin,dir,0.46,Vector2.ZERO,0.0,"escape"))
	candidates.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return float(a["value"])>float(b["value"]))
	var limit := preview_count()
	if limit==0:
		return
	# Interleave power and spin variants with distinct target lines.
	# Include one safety/escape even if several pots look attractive.
	var pot_count := 0
	var alternate: Dictionary = {}
	for c in candidates:
		if c["kind"]!="pot":
			alternate = c
			break
	for c in candidates:
		if trial_queue.size()>=limit:
			break
		if c["kind"]=="pot":
			trial_queue.append(c)
			pot_count += 1
			if pot_count<=2 and level>=6 and trial_queue.size()<limit:
				var variant := c.duplicate()
				variant["power"] = clampf(float(c["power"])*0.83,0.035,1.0)
				variant["spin"] = Vector2(0.0,0.36 if level>=8 else 0.18)
				trial_queue.append(variant)
		elif pot_count==0 or (level>=8 and trial_queue.size()<limit-2):
			trial_queue.append(c)
		if trial_queue.size()>=maxi(1,limit-1):
			break
	if not alternate.is_empty() and trial_queue.size()<limit and not trial_queue.has(alternate):
		trial_queue.append(alternate)
	if trial_queue.is_empty():
		trial_queue.append(candidates[0])

func _start_trial(c: Dictionary) -> bool:
	trial = Physics.new()
	for i in range(source.balls.size()):
		var original = source.balls[i]
		var copy = trial.balls[i]
		copy.pos = original.pos
		copy.previous_pos = original.pos
		copy.active = original.active
		copy.orientation = original.orientation
	trial_ref = Match.new()
	trial_ref.groups.assign(rules.groups)
	trial_ref.player = rules.player
	trial_ref.breaking = rules.breaking
	trial_ref.placement = rules.placement
	if rules.placement>0 and not trial.place_white(c["origin"]):
		trial = null
		return false
	if not trial.strike(c["direction"],c["power"],c["spin"]):
		trial = null
		return false
	trial_ref.begin_shot(trial)
	trial_steps = 0
	trial_candidate = c
	return true

func _next_chance(sim,referee) -> float:
	if not sim.balls[0].active:
		return 0.0
	var white: Vector2 = sim.balls[0].pos
	var on: int = referee.ball_on(sim)
	var best := 0.0
	for i in range(1,sim.balls.size()):
		var b = sim.balls[i]
		if not b.active or not referee.kind_on(b.kind,on):
			continue
		for pocket in sim.pockets:
			var normal: Vector2 = (pocket-b.pos).normalized()
			var ghost: Vector2 = b.pos-normal*(b.radius+Physics.WHITE_RADIUS)
			var aim := ghost-white
			if aim.length()<1.0:
				continue
			var cosine := aim.normalized().dot(normal)
			if cosine>0.25 and _clear(sim,white,ghost,Physics.WHITE_RADIUS,i) and _clear(sim,b.pos,pocket,b.radius,i):
				var quality := maxf(0.0,cosine*60.0-aim.length()*0.025-b.pos.distance_to(pocket)*0.025)
				best = maxf(best,quality)
	return best

func _finish_trial() -> void:
	var shooter: int = rules.player
	var value := -400.0
	if not trial.moving():
		var before: int = trial_ref.colour_left(source,trial_ref.target)
		var original_target: int = trial_ref.target
		trial_ref.resolve(trial)
		if trial_ref.phase==Match.Phase.FRAME_OVER:
			value = 1000.0 if trial_ref.winner==shooter else -1000.0
		elif trial_ref.phase==Match.Phase.RECOVERY:
			value = -350.0
		elif trial_ref.player==shooter:
			var group: int = trial_ref.groups[shooter]
			var pots: int = before-trial_ref.colour_left(trial,original_target) if original_target!=Match.OPEN else trial.shot_pot_numbers.size()
			value = 150.0+maxi(1,pots)*45.0
			if group!=Match.OPEN and trial_ref.colour_left(trial,group)==0:
				value += 32.0
			value += _next_chance(trial,trial_ref)*skill()*1.1
		else:
			value = 25.0-_next_chance(trial,trial_ref)*skill()
		# Minor tie-break toward simpler, lower-energy strokes.
		value += float(trial_candidate["value"])*0.035-float(trial_candidate["power"])*2.0
	if not trial.moving() and value>best_value:
		best_value = value
		best_trial = trial_candidate
	finished_trials += 1
	trial = null
	trial_ref = null

func search_slice() -> bool:
	# Bound each UI frame's planning cost; never step the live simulation.
	var deadline := Time.get_ticks_usec()+PREVIEW_BUDGET_US
	while Time.get_ticks_usec()<deadline:
		if trial==null:
			if trial_queue.is_empty():
				return true
			var c: Dictionary = trial_queue.pop_front()
			if not _start_trial(c):
				continue
		if not trial.moving() or trial_steps>=MAX_PREVIEW_STEPS:
			_finish_trial()
		else:
			trial._step()
			trial_steps += 1
	return trial==null and trial_queue.is_empty()

func choose() -> Dictionary:
	if candidates.is_empty():
		return {}
	var chosen: Dictionary
	if not best_trial.is_empty():
		chosen = best_trial.duplicate()
	else:
		var range_size := mini(candidates.size(),maxi(1,ceili(5.0*(1.0-skill()))))
		chosen = candidates[rng.randi_range(0,range_size-1)].duplicate()
	# Difficulty affects directional accuracy, not physical strength.
	# Use the selected shot's exact power at every level. Tactical
	# differences in speed arise only from choosing different shots.
	var jitter := (rng.randf_range(-1.0,1.0)+rng.randf_range(-1.0,1.0))*aim_error()*0.5
	var dir: Vector2 = chosen["direction"]
	chosen["direction"] = dir.rotated(jitter)
	if level<=3:
		chosen["spin"] = Vector2.ZERO
	return chosen
