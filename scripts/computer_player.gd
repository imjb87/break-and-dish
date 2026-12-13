extends RefCounted
## Local opponent. Plans geometrically, then previews shortlisted shots in
## a private copy of the very same physics/referee at higher difficulties.
## Only the final imperfect cue input is sent to the real table.
const Physics = preload("res://scripts/pool_physics.gd")
const Match = preload("res://scripts/international_match.gd")
const MAX_PREVIEW_STEPS := 9600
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
var worker: Thread
var stop_mutex := Mutex.new()
var stop_requested := false
var ranked: Array[Dictionary] = []
var follow_queue: Array[Dictionary] = []
var follow_trial := false
var follow_parent: Dictionary = {}
var next_shots_tested := 0
var verified_pots := 0
var verified_wins := 0
var previews_complete := false
var roots_done := 0
var trial_base = null
var trial_rules = null
var break_search := false

func _init() -> void:
	rng.randomize()

func skill() -> float:
	return float(clampi(level,1,10)-1)/9.0

func aim_error() -> float:
	return lerpf(0.095,0.00010,pow(skill(),0.85))

func preview_count() -> int:
	return [0,0,2,4,6,10,16,22,30,42][clampi(level,1,10)-1]

func search_seconds() -> float:
	return [0.0,0.0,1.2,1.8,2.5,3.5,4.5,6.0,7.0,8.0][clampi(level,1,10)-1]

func _copy_table(sim):
	var copy = Physics.new()
	copy.physical_contacts = sim.physical_contacts
	copy.continuous_contacts = sim.continuous_contacts
	copy.enhanced_spin = sim.enhanced_spin
	copy.oblique_rail_loss = sim.oblique_rail_loss
	copy.sliding_rail_loss = sim.sliding_rail_loss
	for i in range(sim.balls.size()):
		var from = sim.balls[i]
		var to = copy.balls[i]
		to.pos = from.pos
		to.previous_pos = from.pos
		to.active = from.active
		to.orientation = from.orientation
	return copy

func _copy_rules(referee):
	var copy = Match.new()
	copy.groups.assign(referee.groups)
	copy.player = referee.player
	copy.breaker = referee.breaker
	copy.breaking = referee.breaking
	copy.placement = referee.placement
	return copy

# All expensive stepping happens on immutable private snapshots. The UI
# never reads the worker's search results before joining it.
func start_async() -> void:
	if trial_queue.is_empty() or search_seconds()<=0.0:
		return
	stop_mutex.lock()
	stop_requested = false
	stop_mutex.unlock()
	worker = Thread.new()
	if worker.start(_search_worker)!=OK:
		worker = null

func _search_worker() -> void:
	var deadline := Time.get_ticks_msec()+int(search_seconds()*1000.0)
	while Time.get_ticks_msec()<deadline:
		stop_mutex.lock()
		var stop := stop_requested
		stop_mutex.unlock()
		if stop or search_slice():
			return

func poll_search() -> bool:
	if worker==null:
		return search_slice()
	if worker.is_alive():
		return false
	worker.wait_to_finish()
	worker = null
	return true

func finish_search() -> void:
	if worker!=null:
		stop_mutex.lock()
		stop_requested = true
		stop_mutex.unlock()
		worker.wait_to_finish()
		worker = null


func reset() -> void:
	finish_search()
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
	ranked.clear()
	follow_queue.clear()
	follow_trial = false
	follow_parent = {}
	next_shots_tested = 0
	verified_pots = 0
	verified_wins = 0
	previews_complete = false
	roots_done = 0
	trial_base = null
	trial_rules = null
	break_search = false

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
	if cosine<0.19 or not _clear(sim,origin,ghost,Physics.WHITE_RADIUS,i):
		return
	if not _clear(sim,ball.pos,pocket,ball.radius,i):
		return
	if not Rect2(Physics.LEFT+Physics.WHITE_RADIUS-0.25,Physics.TOP+Physics.WHITE_RADIUS-0.25,Physics.RIGHT-Physics.LEFT-2*Physics.WHITE_RADIUS+0.5,Physics.BOTTOM-Physics.TOP-2*Physics.WHITE_RADIUS+0.5).has_point(ghost):
		return
	# Use the actual cloth coefficients and unequal cue/object mass.
	# A stationary object initially slides, then rolls at about 5/7 speed.
	var rolling_drag := Physics.CLOTH_ROLL_MU*Physics.GRAVITY
	var object_speed := sqrt(2.0*rolling_drag*distance+65.0*65.0)/0.7142857
	var transfer := (1.0+Physics.BALL_RESTITUTION)*(97.8/118.5)/(1.0+97.8/118.5)
	var contact_speed := object_speed/(maxf(0.19,cosine)*transfer)
	var initial_speed := _required_speed(contact_speed,cue.length(),0.0)
	if initial_speed>Physics.MAX_SPEED*1.03:
		return
	var value := 120.0+cosine*60.0-distance*0.055-cue.length()*0.048-_power_for_speed(initial_speed)*18.0
	if placing:
		value += 3.0
	var follow := cue.normalized()-normal*cosine
	if follow.length()>0.08:
		for hole in sim.pockets:
			var offset: Vector2 = hole-ghost
			if offset.length()<170.0 and follow.normalized().dot(offset.normalized())>0.97:
				value -= 25.0
	var c := _candidate(origin,cue,_power_for_speed(initial_speed),Vector2.ZERO,value,"pot")
	c["object"] = i
	c["pocket"] = pocket
	c["normal"] = normal
	c["contact_speed"] = contact_speed
	c["cue_length"] = cue.length()
	c["cut"] = cue.normalized().dot(normal.orthogonal())
	c["target_pos"] = ball.pos
	c["object_radius"] = ball.radius
	candidates.append(c)

# Invert the cue ball's sliding/rolling free flight to obtain a physically
# reasonable impact speed. Spin changes the slide-to-roll distance.
func _speed_at_distance(speed: float,distance: float,vertical: float) -> float:
	var a := Physics.CLOTH_SLIDE_MU*Physics.GRAVITY
	var roll := speed*(-vertical*Physics.MAX_TIP_OFFSET/0.87/Physics.INERTIA_FACTOR)
	var slip := speed-roll
	var duration := absf(slip)/(a*(1.0+1.0/Physics.INERTIA_FACTOR))
	var signed_a := a*signf(slip)
	var sliding_distance := maxf(0.0,speed*duration-0.5*signed_a*duration*duration)
	if distance<=sliding_distance:
		return sqrt(maxf(0.0,speed*speed-2.0*signed_a*distance))
	var rolling_speed := maxf(0.0,speed-signed_a*duration)
	return sqrt(maxf(0.0,rolling_speed*rolling_speed-2.0*Physics.CLOTH_ROLL_MU*Physics.GRAVITY*(distance-sliding_distance)))

func _required_speed(contact: float,distance: float,vertical: float) -> float:
	var lo := 0.0
	var hi := Physics.MAX_SPEED*1.1
	for i in range(16):
		var mid := (lo+hi)*0.5
		if _speed_at_distance(mid,distance,vertical)<contact:
			lo = mid
		else:
			hi = mid
	return (lo+hi)*0.5

func _pot_variant(c: Dictionary,vertical: float,speed_scale: float,throw_scale: float,side: float=0.0) -> Dictionary:
	var out := c.duplicate()
	var origin: Vector2 = c["origin"]
	var normal: Vector2 = c["normal"]
	# Ball-ball friction throws a cut ball slightly along the tangent.
	# Try the compensated line and the uncompensated line in the actual
	# solver, rather than assuming a single ideal ghost ball is exact.
	var correction := -float(c["cut"])*0.042*throw_scale
	var corrected := normal.rotated(correction)
	var target: Vector2 = c["target_pos"]
	var ghost := target-corrected*(float(c["object_radius"])+Physics.WHITE_RADIUS+0.02)
	out["direction"] = (ghost-origin).normalized()
	out["spin"] = Vector2(side,vertical).limit_length(0.75)
	out["power"] = _power_for_speed(_required_speed(float(c["contact_speed"])*speed_scale,(ghost-origin).length(),vertical))
	return out

func _pot_lines(limit: int) -> Array[Dictionary]:
	# Preserve different object/pocket lines and placement choices rather
	# than exhausting every spin variant of the same first candidate.
	var result: Array[Dictionary] = []
	var used := {}
	for c in candidates:
		if c["kind"]!="pot":
			continue
		var key := str(c["object"])+":"+str(c["pocket"])
		if used.has(key):
			continue
		used[key] = true
		result.append(c)
		if result.size()>=limit:
			break
	return result

func _build_queue(limit: int) -> void:
	var lines := _pot_lines(mini(7,maxi(2,limit/3)))
	var variants := [
		Vector4(0.0,1.0,1.0,0.0),       # controlled centre-ball
		Vector4(-0.55,1.06,1.0,0.0),    # follow
		Vector4(0.56,1.04,1.0,0.0),     # screw
		Vector4(0.0,1.22,0.0,0.0),      # firmer, no throw compensation
		Vector4(0.36,1.28,1.4,0.0),     # stun/draw with extra pace
		Vector4(-0.65,1.28,0.7,0.0),    # longer positional route
		Vector4(0.0,1.08,1.0,0.40),    # running/check side
		Vector4(0.0,1.08,1.0,-0.40),
		Vector4(0.68,1.38,0.0,0.0)
	]
	var max_variants := 2 if level<=4 else (4 if level<=6 else (6 if level<=8 else variants.size()))
	var spare := 2 if level>=7 else 1
	for v in range(max_variants):
		for c in lines:
			if trial_queue.size()>=maxi(1,limit-spare):
				break
			var params: Vector4 = variants[v]
			trial_queue.append(_pot_variant(c,params.x,params.y,params.z,params.w))
		if trial_queue.size()>=maxi(1,limit-spare):
			break
	# Include credible defensive and cushion escape options. If snookered,
	# fill the entire budget with distinct escapes, not one desperate shot.
	for c in candidates:
		if c["kind"]!="pot" and trial_queue.size()<limit:
			trial_queue.append(c)
	if trial_queue.is_empty() and not candidates.is_empty():
		trial_queue.append(candidates[0])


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
	source = _copy_table(sim)
	rules = _copy_rules(referee)
	started = true
	var origin: Vector2 = source.balls[0].pos
	if referee.breaking:
		break_search = true
		# Every level can break from either side of baulk or the centre.
		# Do not collapse the placement variation as skill increases.
		var offsets := [-156.0,-103.0,-48.0,48.0,103.0,156.0]
		var rotation := rng.randi_range(0,offsets.size()-1)
		var apex: Vector2 = source.balls[1].pos
		for k in range(offsets.size()):
			var y := float(offsets[(k+rotation)%offsets.size()])+rng.randf_range(-12.0,12.0)
			var at := Vector2(Physics.BAULK-rng.randf_range(6.0,82.0),Physics.CENTRE.y+y)
			if not source.can_place_white(at):
				continue
			var aim := apex+Vector2(0,rng.randf_range(-3.0,3.0))
			var tip := Vector2(0.0,rng.randf_range(-0.22,0.28)) if level>=5 else Vector2.ZERO
			candidates.append(_candidate(at,aim-at,BREAK_POWER,tip,100.0,"break"))
		if candidates.is_empty():
			candidates.append(_candidate(origin,apex-origin,BREAK_POWER,Vector2.ZERO,100.0,"break"))
		if level>=5:
			for i in range(mini(candidates.size(),2 if level<=7 else 4)):
				trial_queue.append(candidates[i])
		return
	var on_kind: int = rules.ball_on(source)
	var legal: Array[int] = []
	for i in range(1,source.balls.size()):
		if source.balls[i].active and rules.kind_on(source.balls[i].kind,on_kind):
			legal.append(i)
	var hand: bool = rules.placement>0
	for i in legal:
		for pocket in source.pockets:
			_offer_pot(source,i,pocket,origin,false)
			if hand:
				var ball = source.balls[i]
				var normal: Vector2 = (pocket-ball.pos).normalized()
				for distance in [85.0,155.0,245.0]:
					var at: Vector2 = ball.pos-normal*distance
					if rules.placement==2 and at.x>Physics.BAULK:
						continue
					if source.can_place_white(at):
						_offer_pot(source,i,pocket,at,true)
		_offer_safety(source,i,origin)
	if candidates.is_empty() or level>=7:
		for i in legal:
			_offer_escape(source,i,origin)
	if candidates.is_empty():
		var dir := Vector2.RIGHT
		if not legal.is_empty():
			dir = (source.balls[legal[0]].pos-origin).normalized()
		candidates.append(_candidate(origin,dir,0.46,Vector2.ZERO,0.0,"escape"))
	candidates.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return float(a["value"])>float(b["value"]))
	var limit := preview_count()
	if limit>0:
		_build_queue(limit)


func _start_trial(c: Dictionary) -> bool:
	trial_base = source if not follow_trial else follow_parent["table"]
	trial_rules = rules if not follow_trial else follow_parent["referee"]
	trial = _copy_table(trial_base)
	trial_ref = _copy_rules(trial_rules)
	if trial_rules.placement>0 and not trial.place_white(c["origin"]):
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
	var second := 0.0
	var playable := 0
	var blocked := 0
	for i in range(1,sim.balls.size()):
		var b = sim.balls[i]
		if not b.active or not referee.kind_on(b.kind,on):
			continue
		var ball_best := 0.0
		for pocket in sim.pockets:
			var normal: Vector2 = (pocket-b.pos).normalized()
			var ghost: Vector2 = b.pos-normal*(b.radius+Physics.WHITE_RADIUS)
			var aim := ghost-white
			if aim.length()<1.0:
				continue
			var cosine := aim.normalized().dot(normal)
			if cosine>0.25 and _clear(sim,white,ghost,Physics.WHITE_RADIUS,i) and _clear(sim,b.pos,pocket,b.radius,i):
				var quality := maxf(0.0,cosine*85.0-aim.length()*0.048-b.pos.distance_to(pocket)*0.040)
				ball_best = maxf(ball_best,quality)
		if ball_best>0.0:
			playable += 1
			if ball_best>best:
				second = best
				best = ball_best
			else:
				second = maxf(second,ball_best)
		else:
			blocked += 1
	# Multiple usable options matter more than a single speculative cut.
	# On the black, this automatically evaluates the final winning pot.
	return maxf(0.0,best+second*0.24+float(playable)*5.0-float(blocked)*3.0)

func _layout_value(sim,referee,shooter: int) -> float:
	var group: int = referee.groups[shooter]
	if group==Match.OPEN:
		return 0.0
	var value := 0.0
	for i in range(1,sim.balls.size()):
		var b = sim.balls[i]
		if not b.active or b.kind!=group:
			continue
		var open_pockets := 0
		for hole in sim.pockets:
			if _clear(sim,b.pos,hole,b.radius,i):
				open_pockets += 1
		# Clearing a tied-up ball is worth more than leaving it until last.
		value -= 12.0 if open_pockets==0 else (5.0 if open_pockets==1 else 0.0)
	return value

func _remember_root(value: float,continues: bool) -> void:
	if value>best_value:
		best_value = value
		best_trial = trial_candidate.duplicate()
	if level>=7 and continues and not break_search:
		ranked.append({"shot":trial_candidate.duplicate(),"value":value,"table":_copy_table(trial),"referee":_copy_rules(trial_ref)})
		ranked.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return float(a["value"])>float(b["value"]))
		while ranked.size()>4:
			ranked.pop_back()

func _queue_followups() -> void:
	if ranked.is_empty():
		return
	# Two-ply beam: for the best first-shot outcomes, generate and actually
	# simulate the next pot. Evaluate the third ball geometrically.
	for root in ranked:
		var planner = get_script().new()
		planner.level = level
		var table = root["table"]
		var ref = root["referee"]
		var origin: Vector2 = table.balls[0].pos
		var on: int = ref.ball_on(table)
		for i in range(1,table.balls.size()):
			if table.balls[i].active and ref.kind_on(table.balls[i].kind,on):
				for hole in table.pockets:
					planner._offer_pot(table,i,hole,origin,false)
		planner.candidates.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return float(a["value"])>float(b["value"]))
		var lines: Array[Dictionary] = planner._pot_lines(2)
		for c in lines:
			follow_queue.append({"parent":root,"shot":planner._pot_variant(c,0.0,1.0,1.0)})
			if level>=9:
				follow_queue.append({"parent":root,"shot":planner._pot_variant(c,-0.45,1.07,1.0)})


func _finish_trial() -> void:
	var shooter: int = trial_rules.player
	var value := -500.0
	var continues := false
	if not trial.moving():
		var original_target: int = trial_ref.target
		var before: int = trial_ref.colour_left(trial_base,original_target)
		var respots: Array[int] = trial_ref.resolve(trial)
		if trial_ref.phase==Match.Phase.FRAME_OVER:
			value = 2000.0 if trial_ref.winner==shooter else -2000.0
			if trial_ref.winner==shooter:
				verified_wins += 1
		elif trial_ref.phase==Match.Phase.RECOVERY:
			value = -450.0
		elif trial_ref.player==shooter:
			var pots: int = before-trial_ref.colour_left(trial,original_target) if original_target!=Match.OPEN else trial.shot_pot_numbers.size()
			var next := _next_chance(trial,trial_ref)
			continues = respots.is_empty() and trial.balls[0].active
			verified_pots += 1
			value = 120.0+maxi(1,pots)*55.0+next*1.8+_layout_value(trial,trial_ref,shooter)
			# A pot that leaves no viable next shot is markedly less valuable.
			if next<12.0:
				value -= 85.0
			if trial_ref.ball_on(trial)==Physics.Kind.BLACK:
				value += 45.0 if next>20.0 else -30.0
		else:
			# Defend the table when the runout is not available: reduce the
			# opponent's accessible pots and never reward ball in hand.
			var chance := _next_chance(trial,trial_ref)
			value = 25.0-chance*1.4
		value += float(trial_candidate["value"])*0.025
		if follow_trial:
			next_shots_tested += 1
			# Only a legal second pot earns a substantial continuation
			# bonus. A winning black dominates every other route.
			var combined: float = float(follow_parent["value"])
			if value>=1900.0:
				combined += 480.0
			elif continues:
				combined += 100.0+maxf(0.0,value-120.0)*0.55
			else:
				combined -= 65.0
			if combined>best_value:
				best_value = combined
				best_trial = follow_parent["shot"].duplicate()
		else:
			_remember_root(value,continues)
	finished_trials += 1
	trial = null
	trial_ref = null
	trial_base = null
	trial_rules = null


func search_slice() -> bool:
	var deadline := Time.get_ticks_usec()+PREVIEW_BUDGET_US
	while Time.get_ticks_usec()<deadline:
		if trial==null:
			var c: Dictionary
			# Reserve a portion of the budget for actual pattern play;
			# do not consume the entire search on first-shot variations.
			if not follow_trial and level>=7 and not break_search and not ranked.is_empty() and roots_done>=maxi(3,int(preview_count()*0.45)):
				follow_trial = true
				_queue_followups()
			if follow_trial:
				if follow_queue.is_empty():
					follow_trial = false
					# Follow-up phase is single-use; continue root search
					# without rebuilding the same beam.
					roots_done = -100000
					if trial_queue.is_empty():
						previews_complete = true
						return true
					continue
				var item: Dictionary = follow_queue.pop_front()
				follow_parent = item["parent"]
				c = item["shot"]
			else:
				if trial_queue.is_empty():
					if level>=7 and not break_search and not ranked.is_empty() and roots_done>=0:
						follow_trial = true
						_queue_followups()
						continue
					previews_complete = true
					return true
				c = trial_queue.pop_front()
				roots_done += 1
			if not _start_trial(c):
				continue
		if not trial.moving() or trial_steps>=MAX_PREVIEW_STEPS:
			_finish_trial()
			# A simulated winning black is definitive; don't waste time.
			if not follow_trial and best_value>=1900.0:
				previews_complete = true
				return true
		else:
			trial._step()
			trial_steps += 1
	return false


func choose() -> Dictionary:
	finish_search()
	if candidates.is_empty():
		return {}
	var chosen: Dictionary
	if not best_trial.is_empty():
		chosen = best_trial.duplicate()
	else:
		var range_size := candidates.size() if break_search else mini(candidates.size(),maxi(1,ceili(6.0*(1.0-skill()))))
		chosen = candidates[rng.randi_range(0,range_size-1)].duplicate()
		if chosen.has("normal") and level>=4:
			chosen = _pot_variant(chosen,0.0,1.06,1.0)
	# Difficulty affects directional accuracy, not physical strength.
	# Use the selected shot's exact power at every level. Tactical
	# differences in speed arise only from choosing different shots.
	var jitter := (rng.randf_range(-1.0,1.0)+rng.randf_range(-1.0,1.0))*aim_error()*0.5
	var dir: Vector2 = chosen["direction"]
	chosen["direction"] = dir.rotated(jitter)
	if level<=3:
		chosen["spin"] = Vector2.ZERO
	return chosen
