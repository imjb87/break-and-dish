extends RefCounted
## Planar fixed-step prototype. Distances in logical table pixels.
const LEFT := 160.0
const RIGHT := 1120.0
const TOP := 132.0
const BOTTOM := 612.0
const CENTRE := Vector2(640, 372)
const BAULK := 400.0
const RADIUS := 14.6
const WHITE_RADIUS := RADIUS * 47.6 / 50.8
const STEP := 1.0 / 240.0
const MAX_SPEED := 3000.0
const ROLL_DRAG := 3.6
const ROLL_DAMPING := 0.139
const ROLL_RESTITUTION := 0.654
const SLIDE := 600.0
# Physical profile: metric scale follows the 50.8 mm English object ball.
# Mathavan et al. (2009/2010), Cross (2008), Alciatore physical properties.
const PX_PER_METRE := RADIUS/0.0254
const GRAVITY := 9.81*PX_PER_METRE
const CLOTH_SLIDE_MU := 0.20
const CLOTH_ROLL_MU := 0.009
const SPIN_DECEL := 10.0
const BALL_MU := 0.05
const CUSHION_MU := 0.14
const INERTIA_FACTOR := 0.4
const MAX_TIP_OFFSET := 0.50
const CUSHION_HEIGHT_RATIO := 0.18
# Reference baseline: Mathavan et al. (2010), sec. 3.3, measured
# effective normal rolling rebound ratio 0.818 on Riley snooker cloth.
# The reduced impulse model adds a normal component from friction.
# 0.773 is the fitted impulse coefficient, not a measured Iron Man value.
const REFERENCE_ROLL_REBOUND := 0.818
const EFFECTIVE_RAIL_E := 0.773
const EFFECTIVE_JAW_E := 0.65
# Spin response is independent of the established linear shot-power curve.
const DRAW_GAIN := 2.12
const FOLLOW_GAIN := 2.05
const VERTICAL_SPIN_GRIP := 0.035
const SIDE_GAIN := 1.0
const SIDE_DECAY := 90.0
const SIDE_CUSHION_TRANSFER := 0.25
const SIDE_CUSHION_LIMIT := 0.40
const SIDE_CUSHION_RETENTION := 0.66
const MAX_STEPS := 12
const DROP_DEPTH := RADIUS*4.0 # provisional pocket liner depth below the bed
const DROP_TIME := sqrt(2.0*DROP_DEPTH/GRAVITY)
const POCKET_WALL_E := 0.56
const POCKET_WALL_TANGENT := 0.90
const POCKET_FLOOR_DEPTH := RADIUS*1.7
# Provisional slope of the unsupported throat toward the liner well.
const POCKET_ENTRY_SLOPE := 0.24
const POCKET_FLOOR_E := 0.20
const POCKET_SLOPE := 0.085
const POCKET_FLOOR_DAMPING := 3.0
const POCKET_FLOOR_WALL_E := 0.38
const POCKET_FLOOR_WALL_TANGENT := 0.96
const MIDDLE_BACK_E := 0.55
const MIDDLE_BACK_SLOPE := 0.17
const STOP_SPEED := 5.0
const SLOW_ROLL_SPEED := 170.0
const SLOW_ROLL_DRAG := 44.0
const BALL_RESTITUTION := 0.97
const RAIL_RESTITUTION := 0.90
# Empirical rubber response: gentle impacts lose a larger fraction of
# their normal speed, while firmer impacts approach the elastic limit.
const CUSHION_SOFT_SPEED := 70.0
const CUSHION_FIRM_SPEED := 2200.0
const CUSHION_SOFT_LOSS := 0.19
const CUSHION_FIRM_GAIN := 0.06
const SLIDING_OBLIQUE_RESTITUTION := 0.84
const SLIDING_TANGENT_LOSS := 0.30
const SLIDING_ROLL_RESTITUTION := 0.80
const SLIDING_TANGENT_ROLL_RETENTION := 0.60
const CAPTURE := 18.0
const CORNER_CAPTURE := 24.0
const CORNER_GATE := 30.5
const SIDE_GATE := 15.0
# Cavity diameters must not exceed the chord between the jaw ends.
const CORNER_OPENING := 24.0
const CORNER_RECESS_RADIUS := sqrt(30.0*30.0+4.0*4.0)
const CORNER_THROAT_RECESS := 3.0
# Slate-level corner throat follows the unchanged cushion endpoints.
const CORNER_THROAT_HALF_WIDTH := 34.0/sqrt(2.0)
const CORNER_THROAT_JAW_DEPTH := 26.0/sqrt(2.0)
# Middle pocket retains its circular opening, with a shallow cloth-facing lip.
const MIDDLE_OPENING := 22.0
const MIDDLE_RECESS_RADIUS := 29.0
const MIDDLE_THROAT_RECESS := 2.0

enum Kind { WHITE, RED, YELLOW, BLACK }

class Ball extends RefCounted:
	var kind: int
	var number: int
	var pos: Vector2
	var previous_pos: Vector2
	var vel := Vector2.ZERO
	# State at the start of the current physics substep for swept impacts.
	var start_vel := Vector2.ZERO
	var start_roll := Vector2.ZERO
	var start_side := 0.0
	# Most recent uninterrupted travel segment within the substep.
	# A ball-ball collision may replace the original segment.
	var jaw_start := Vector2.ZERO
	var jaw_start_vel := Vector2.ZERO
	var jaw_start_roll := Vector2.ZERO
	var jaw_start_side := 0.0
	var jaw_time := 0.0
	var radius: float
	var mass: float
	var active := true
	var roll := Vector2.ZERO
	var side := 0.0
	var orientation := Basis.IDENTITY
	var drop := 0.0
	var drop_start := Vector2.ZERO
	var drop_target := Vector2.ZERO
	var drop_depth := 0.0
	var drop_vz := 0.0
	var drop_velocity := Vector2.ZERO
	var drop_omega := Vector3.ZERO
	var drop_stage := 0 # 0 = entry, 1 = liner floor, 2 = chute
	var drop_committed := false
	var drop_wall_hits := 0

	func _init(p: Vector2, k: int, r: float, n: int=0) -> void:
		pos = p
		previous_pos = p
		kind = k
		number = n
		radius = r
		mass = 97.8/118.5 if k==Kind.WHITE else 1.0

var balls: Array[Ball] = []
var pockets := PackedVector2Array([
	Vector2(145, 117), Vector2(640, 110), Vector2(1135, 117),
	Vector2(145, 627), Vector2(640, 634), Vector2(1135, 627)])
var rails: Array[PackedVector2Array] = []
var accumulator := 0.0
var first_contact := -1
var shot_pot_numbers: Array[int] = []
var escaped_numbers: Array[int] = []
var rail_contacts: Dictionary = {}
var initial_rails: Dictionary = {}
var touching: Array[int] = []
var touching_violation := false
var potted: Array[int] = []
var escaped: Array[int] = []
var cushion_after_contact := false
var shot_distance := 0.0
var shot_time := 0.0
var last_power := 0.0
var white_rail_hits := 0
var oblique_rail_loss := true
var sliding_rail_loss := true
var continuous_contacts := true
# Legacy coefficients retained only for the controlled spin regression fixture.
var enhanced_spin := true
# Keep the v0.13 profile available for recorded arcade comparisons.
var physical_contacts := true:
	set(value):
		physical_contacts = value
		_build_rails()
var shot_vertical_tip := 0.0
var contact_mask := 0
var pocketed_balls: Array[int] = []
var pocketed_numbers: Array[int] = []
# Presentation queue includes the white (number zero), unlike the scoring history.
var return_numbers: Array[int] = []

# Iron Man plan: rounded UK pocket shoulders, sampled in logical pixels.
# These same vertices define the visible cushion noses in assets/table.svg.
const CORNER_LONG := [Vector2(204,132),Vector2(194,131),Vector2(186,128),Vector2(180,122),Vector2(175,113)]
const CORNER_SHORT := [Vector2(160,176),Vector2(159,166),Vector2(156,158),Vector2(150,152),Vector2(141,147)]
const MIDDLE_LEFT := [Vector2(584,132),Vector2(594,131),Vector2(603,127),Vector2(611,120),Vector2(618,110)]

func _init() -> void:
	_build_rails()
	rack()

func _build_rails() -> void:
	rails.clear()
	pockets[1] = Vector2(640,110 if physical_contacts else 115)
	pockets[4] = Vector2(640,634 if physical_contacts else 629)
	# Recorded Miniclip fixtures have the original arcade geometry. Do not
	# recalibrate their coefficients against a different UK table shape.
	if not physical_contacts:
		for y in [TOP,BOTTOM]:
			var out: float = -1.0 if y==TOP else 1.0
			_rail(Vector2(194,y),Vector2(613,y))
			_rail(Vector2(667,y),Vector2(1086,y))
			_rail(Vector2(194,y),Vector2(175,y+out*19))
			_rail(Vector2(613,y),Vector2(622,y+out*19))
			_rail(Vector2(667,y),Vector2(658,y+out*19))
			_rail(Vector2(1086,y),Vector2(1105,y+out*19))
		for x in [LEFT,RIGHT]:
			var out: float = -1.0 if x==LEFT else 1.0
			_rail(Vector2(x,166),Vector2(x,578))
			_rail(Vector2(x,166),Vector2(x+out*19,147))
			_rail(Vector2(x,578),Vector2(x+out*19,597))
		return
	for bottom in [false,true]:
		var y := BOTTOM if bottom else TOP
		_rail(Vector2(204,y),Vector2(584,y))
		_rail(Vector2(696,y),Vector2(1076,y))
		_add_shoulder(CORNER_LONG,false,bottom)
		_add_shoulder(CORNER_LONG,true,bottom)
		_add_shoulder(MIDDLE_LEFT,false,bottom)
		_add_shoulder(MIDDLE_LEFT,true,bottom)
	for right in [false,true]:
		var x := RIGHT if right else LEFT
		_rail(Vector2(x,176),Vector2(x,568))
		_add_shoulder(CORNER_SHORT,right,false)
		_add_shoulder(CORNER_SHORT,right,true)

func _add_shoulder(points: Array,mirror_x: bool,mirror_y: bool) -> void:
	for i in range(points.size()-1):
		var a: Vector2 = points[i]
		var b: Vector2 = points[i+1]
		if mirror_x:
			a.x = 2.0*CENTRE.x-a.x
			b.x = 2.0*CENTRE.x-b.x
		if mirror_y:
			a.y = 2.0*CENTRE.y-a.y
			b.y = 2.0*CENTRE.y-b.y
		_rail(a,b)

func _rail(a: Vector2, b: Vector2) -> void:
	rails.append(PackedVector2Array([a,b]))

func empty_table() -> void:
	rack()
	for i in range(1,balls.size()):
		balls[i].active = false
	balls[0].pos = Vector2(340,372)
	balls[0].previous_pos = balls[0].pos

func rack() -> void:
	balls.clear()
	pocketed_balls.clear()
	pocketed_numbers.clear()
	return_numbers.clear()
	balls.append(Ball.new(Vector2(400,372), Kind.WHITE, WHITE_RADIUS))
	# Provisional rack pattern; official arrangement to be verified with rules.
	var pattern := [Kind.RED, Kind.YELLOW, Kind.RED,
		Kind.RED, Kind.BLACK, Kind.YELLOW,
		Kind.YELLOW, Kind.RED, Kind.YELLOW, Kind.RED,
		Kind.RED, Kind.YELLOW, Kind.RED, Kind.YELLOW, Kind.YELLOW]
	var index := 0
	var red_number := 1
	var yellow_number := 9
	var spacing := RADIUS * 2.0 + 0.05
	var apex := 880.0 - sqrt(3.0) * spacing
	for row in range(5):
		for col in range(row+1):
			var p := Vector2(apex + row*spacing*sqrt(3.0)/2.0, 372.0+(col-row/2.0)*spacing)
			var kind: int = pattern[index]
			var number := 8
			if kind==Kind.RED:
				number = red_number
				red_number += 1
			elif kind==Kind.YELLOW:
				number = yellow_number
				yellow_number += 1
			var ball := Ball.new(p,kind,RADIUS,number)
			# Initial markings are scattered, just like a physical rack.
			ball.orientation = Basis.from_euler(Vector3(index*0.37,index*0.91,index*0.61))
			balls.append(ball)
			index += 1
	accumulator = 0.0
	_clear_shot()

func _clear_shot() -> void:
	shot_vertical_tip = 0.0
	first_contact = -1
	potted.clear()
	escaped.clear()
	shot_pot_numbers.clear()
	escaped_numbers.clear()
	rail_contacts.clear()
	initial_rails.clear()
	touching.clear()
	touching_violation = false
	cushion_after_contact = false
	shot_distance = 0.0
	shot_time = 0.0
	last_power = 0.0
	white_rail_hits = 0

func moving() -> bool:
	for ball in balls:
		if (ball.active and (ball.vel.length_squared()>0.0 or ball.roll.length_squared()>0.0 or (physical_contacts and absf(ball.side)>0.01))) or ball.drop>0.0:
			return true
	return false

func strike(direction: Vector2, power: float, spin: Vector2 = Vector2.ZERO) -> bool:
	if moving() or not balls[0].active or direction.is_zero_approx() or power <= 0:
		return false
	_clear_shot()
	for i in range(balls.size()):
		var ball := balls[i]
		if not ball.active:
			continue
		var sides: Array[int] = []
		if absf(ball.pos.x-LEFT-ball.radius)<0.15: sides.append(0)
		if absf(ball.pos.x-RIGHT+ball.radius)<0.15: sides.append(1)
		if absf(ball.pos.y-TOP-ball.radius)<0.15: sides.append(2)
		if absf(ball.pos.y-BOTTOM+ball.radius)<0.15: sides.append(3)
		initial_rails[ball.number] = sides
		if i>0 and ball.pos.distance_to(balls[0].pos)<=ball.radius+WHITE_RADIUS+0.15:
			touching.append(i)
			if direction.normalized().dot((ball.pos-balls[0].pos).normalized())>0.001:
				touching_violation = true
	last_power = clampf(power,0.0,1.0)
	var speed := shot_speed(power)
	balls[0].vel = direction.normalized()*speed
	var tip := spin.limit_length(0.87)
	shot_vertical_tip = tip.y
	if physical_contacts:
		# Solid sphere: I=2/5 mR^2 and angular impulse = offset x linear impulse.
		# Screen's 0.87 marker limit maps to a conservative 0.5R chalked-tip offset.
		var offset := tip*(MAX_TIP_OFFSET/0.87)
		balls[0].roll = direction.normalized()*speed*(-offset.y/INERTIA_FACTOR)
		balls[0].side = -offset.x*speed/INERTIA_FACTOR # right English is clockwise in screen coordinates
		return true
	var vertical_gain := (DRAW_GAIN if tip.y>0.0 else FOLLOW_GAIN) if enhanced_spin else 2.05
	balls[0].roll = direction.normalized()*speed*(-tip.y*vertical_gain)
	balls[0].side = tip.x*speed*(SIDE_GAIN if enhanced_spin else 0.85)
	return true

static func shot_speed(power: float) -> float:
	var x := clampf(power,0.0,1.0)
	# Screen-recording calibration: marker travel, not coloured track height.
	# Below the lowest measured pull, use a gentler progressive response so
	# delicate positional shots remain useful. Keep all measured anchors intact.
	if x <= 0.36:
		return 580.0*pow(x/0.36,1.35)
	if x <= 0.47:
		return lerpf(580.0,820.0,(x-0.36)/0.11)
	if x <= 0.77:
		return lerpf(820.0,1700.0,(x-0.47)/0.30)
	return lerpf(1700.0,MAX_SPEED,(x-0.77)/0.23)

func render_position(ball: Ball) -> Vector2:
	if not ball.active or not moving():
		return ball.pos
	return ball.previous_pos.lerp(ball.pos,clampf(accumulator/STEP,0.0,1.0))

func can_place_white(p: Vector2) -> bool:
	if not Rect2(LEFT+WHITE_RADIUS,TOP+WHITE_RADIUS,RIGHT-LEFT-2*WHITE_RADIUS,BOTTOM-TOP-2*WHITE_RADIUS).has_point(p):
		return false
	for i in range(1,balls.size()):
		if balls[i].active and balls[i].pos.distance_to(p) < balls[i].radius+WHITE_RADIUS+0.1:
			return false
	for i in range(pockets.size()):
		if pockets[i].distance_to(p) < _pocket_radius(i)+WHITE_RADIUS:
			return false
	return true

func place_object(number: int,p: Vector2) -> bool:
	if moving() or not Rect2(LEFT+RADIUS,TOP+RADIUS,RIGHT-LEFT-2*RADIUS,BOTTOM-TOP-2*RADIUS).has_point(p):
		return false
	var chosen: Ball
	for ball in balls:
		if ball.number==number and ball.kind!=Kind.WHITE:
			chosen = ball
		elif ball.active and ball.pos.distance_to(p)<ball.radius+RADIUS+0.1:
			return false
	if chosen==null:
		return false
	for i in range(pockets.size()):
		if pockets[i].distance_to(p)<_pocket_radius(i)+RADIUS:
			return false
	chosen.pos = p
	chosen.previous_pos = p
	chosen.active = true
	chosen.drop = 0.0
	chosen.vel = Vector2.ZERO
	chosen.roll = Vector2.ZERO
	chosen.side = 0.0
	# If returned to play, remove it from the visible pot history.
	var slot := pocketed_numbers.find(number)
	if slot>=0:
		pocketed_numbers.remove_at(slot)
		pocketed_balls.remove_at(slot)
	return_numbers.erase(number)
	return true

func respot_white() -> bool:
	# Prefer the original baulk point; if blocked, find the closest legal spot.
	var preferred := Vector2(BAULK,CENTRE.y)
	if place_white(preferred):
		return true
	for distance in range(1,41):
		for direction in range(32):
			var p := preferred+Vector2.from_angle(TAU*direction/32.0)*float(distance)*12.0
			if place_white(p):
				return true
	return false

func place_white(p: Vector2) -> bool:
	if moving() or not can_place_white(p):
		return false
	balls[0].pos = p
	balls[0].previous_pos = p
	balls[0].vel = Vector2.ZERO
	balls[0].roll = Vector2.ZERO
	balls[0].side = 0.0
	balls[0].drop = 0.0
	balls[0].active = true
	return_numbers.erase(0)
	return true

func advance(delta: float) -> void:
	if not moving():
		accumulator = 0.0
		return
	accumulator = minf(accumulator+delta,STEP*MAX_STEPS)
	var steps := 0
	while accumulator >= STEP and steps<MAX_STEPS:
		_step()
		accumulator -= STEP
		steps += 1

func _step() -> void:
	var start_positions := PackedVector2Array()
	start_positions.resize(balls.size())
	for i in range(balls.size()):
		start_positions[i] = balls[i].pos
	var fast := false
	for ball in balls:
		if ball.active and ball.vel.length_squared()>1800.0*1800.0:
			fast = true
			break
	if fast:
		_integrate(STEP*0.5)
		_integrate(STEP*0.5)
	else:
		_integrate(STEP)
	for i in range(balls.size()):
		balls[i].previous_pos = start_positions[i]

func _integrate(dt: float) -> void:
	shot_time += dt
	for ball in balls:
		ball.previous_pos = ball.pos
		if not ball.active:
			if ball.drop>0.0:
				_pocket_step(ball,dt)
			continue
		ball.start_vel = ball.vel
		ball.start_roll = ball.roll
		ball.start_side = ball.side
		ball.jaw_start = ball.pos
		ball.jaw_start_vel = ball.vel
		ball.jaw_start_roll = ball.roll
		ball.jaw_start_side = ball.side
		ball.jaw_time = dt
		if ball.vel == Vector2.ZERO and ball.roll == Vector2.ZERO and (not physical_contacts or absf(ball.side)<=0.01):
			continue
		var displacement := ball.vel*dt
		if physical_contacts:
			displacement = _cloth_step(ball,dt)
		if ball.kind == Kind.WHITE:
			shot_distance += displacement.length()
		ball.pos += displacement
		if not physical_contacts:
			var slip := ball.vel-ball.roll
			if slip.length()>1.0:
				var grip := SLIDE
				# A deliberate draw/follow shot couples its residual spin into
				# translation more strongly after the object-ball contact. The
				# calibrated centre-ball and pre-contact responses stay unchanged.
				if enhanced_spin and ball.kind==Kind.WHITE and first_contact>=1:
					grip *= 1.0+VERTICAL_SPIN_GRIP*absf(shot_vertical_tip)/0.87
				var change := slip.limit_length(grip*dt)
				change = change.limit_length(slip.length()/3.5)
				ball.vel -= change
				ball.roll += change*2.5
			else:
				var speed := ball.vel.length()
				# Accelerate the final low-speed settling phase without disturbing
				# the established medium/high-speed rolling calibration.
				var tail_drag := SLOW_ROLL_DRAG*(1.0-smoothstep(0.0,SLOW_ROLL_SPEED,speed))
				ball.vel = ball.vel.move_toward(Vector2.ZERO,(ROLL_DRAG+ROLL_DAMPING*speed+tail_drag)*dt)
				ball.roll = ball.vel
			ball.side = move_toward(ball.side,0.0,(SIDE_DECAY if enhanced_spin else 125.0)*dt)
		var angular := Vector3(-ball.roll.y,ball.roll.x,ball.side)/ball.radius
		if angular.length_squared()>0.001:
			ball.orientation = (Basis(angular.normalized(),angular.length()*dt)*ball.orientation).orthonormalized()
		if not physical_contacts and ball.vel.length_squared()<STOP_SPEED*STOP_SPEED and ball.roll.length_squared()<STOP_SPEED*STOP_SPEED:
			ball.vel = Vector2.ZERO
			ball.roll = Vector2.ZERO
			ball.side = 0.0
		# A ball crossing an open throat is committed before the back jaw can reflect it.
		if not physical_contacts:
			_capture_throat(ball)
	contact_mask = 0
	for iteration in range(4):
		for i in range(balls.size()):
			if not balls[i].active:
				continue
			for j in range(i+1,balls.size()):
				if balls[j].active:
					_collide(i,j,dt,iteration==0)
		for ball in balls:
			if ball.active:
				if physical_contacts and iteration==0:
					_sweep_cushions(ball,dt)
				_cushions(ball)
				if physical_contacts:
					_capture_throat(ball)
				if ball.active:
					_capture(ball)

# Scaled angular state: roll=R*(omega_y,-omega_x), side=R*omega_z.
# This is a constrained planar centre with full three-axis angular velocity.
static func _omega(ball: Ball) -> Vector3:
	return Vector3(-ball.roll.y,ball.roll.x,ball.side)/ball.radius

static func _set_omega(ball: Ball,w: Vector3) -> void:
	ball.roll = Vector2(w.y,-w.x)*ball.radius
	ball.side = w.z*ball.radius

static func _energy(ball: Ball) -> float:
	return 0.5*ball.mass*(ball.vel.length_squared()+INERTIA_FACTOR*(ball.roll.length_squared()+ball.side*ball.side))

static func _cloth_step(ball: Ball,dt: float) -> Vector2:
	# Exact free-flight displacement for each constant-acceleration phase.
	# Friction acts against contact-point slip, including during screw reversal.
	var displacement := Vector2.ZERO
	var slip := ball.vel-ball.roll
	var a := CLOTH_SLIDE_MU*GRAVITY
	var transition := slip.length()/((1.0+1.0/INERTIA_FACTOR)*a)
	var skid_time := minf(dt,transition)
	if skid_time>0.0:
		var initial := ball.vel
		var dv := slip.normalized()*a*skid_time
		ball.vel -= dv
		ball.roll += dv/INERTIA_FACTOR
		displacement += (initial+ball.vel)*0.5*skid_time
	if skid_time>=transition:
		ball.roll = ball.vel
	var remaining := dt-skid_time
	if remaining>0.0:
		var initial := ball.vel
		var deceleration := CLOTH_ROLL_MU*GRAVITY
		var stop_time := initial.length()/deceleration
		var roll_time := minf(remaining,stop_time)
		ball.vel = Vector2.ZERO if remaining>=stop_time else initial.move_toward(Vector2.ZERO,deceleration*roll_time)
		ball.roll = ball.vel
		displacement += (initial+ball.vel)*0.5*roll_time
	ball.side = move_toward(ball.side,0.0,ball.radius*SPIN_DECEL*dt)
	return displacement

static func _apply_impulse(ball: Ball,arm: Vector3,j: Vector3) -> void:
	ball.vel += Vector2(j.x,j.y)/ball.mass
	_set_omega(ball,_omega(ball)+arm.cross(j)/(INERTIA_FACTOR*ball.mass*ball.radius*ball.radius))

static func _ball_friction(a: Ball,b: Ball,n: Vector2,normal_impulse: float) -> void:
	# Relative velocity at the actual surface contact, including spin on
	# both balls. Coulomb cap and effective mass prevent slip reversal.
	var axis := Vector3(n.x,n.y,0.0)
	var ra := axis*a.radius
	var rb := -axis*b.radius
	var slip := Vector3(b.vel.x-a.vel.x,b.vel.y-a.vel.y,0.0)+_omega(b).cross(rb)-_omega(a).cross(ra)
	slip -= axis*slip.dot(axis)
	var tangent := Vector3(-n.y,n.x,0.0)
	var inv_mass := 1.0/a.mass+1.0/b.mass
	var horizontal := -slip.dot(tangent)/(inv_mass*(1.0+1.0/INERTIA_FACTOR))
	# The slate constrains vertical centre movement; vertical friction still
	# exerts torque on both balls, rather than creating an artificial jump.
	var vertical := -slip.z/(inv_mass/INERTIA_FACTOR)
	var friction := (tangent*horizontal+Vector3(0.0,0.0,vertical)).limit_length(BALL_MU*normal_impulse)
	_apply_impulse(a,ra,-friction)
	_apply_impulse(b,rb,friction)

static func _rail_impulse(ball: Ball,n: Vector2,jaw: bool) -> void:
	# Reduced planar-centre approximation to raised-nose cushion impact.
	# Not the full Mathavan compression/restitution integrator.
	var h := CUSHION_HEIGHT_RATIO
	var c := sqrt(1.0-h*h)
	var normal := Vector3(n.x,n.y,0.0)
	var tangent := Vector3(-n.y,n.x,0.0)
	var up := Vector3(0.0,0.0,1.0)
	var arm := ball.radius*(-c*normal+h*up)
	var slope := h*normal+c*up
	var incoming := -ball.vel.dot(n)
	var e := EFFECTIVE_JAW_E if jaw else EFFECTIVE_RAIL_E
	# Effective restitution at very low and very high impact speeds is
	# provisional; rigid-cushion data are limited above 2.5 m/s.
	e -= 0.10*(1.0-smoothstep(0.0,0.12*PX_PER_METRE,incoming))
	e -= 0.08*smoothstep(2.5*PX_PER_METRE,5.0*PX_PER_METRE,incoming)
	var normal_j := ball.mass*(1.0+e)*incoming
	_apply_impulse(ball,arm,normal_j*(normal-h/c*up))
	var slip := Vector3(ball.vel.x,ball.vel.y,0.0)+_omega(ball).cross(arm)
	var jt := -ball.mass*slip.dot(tangent)/(1.0+1.0/INERTIA_FACTOR)
	var js := -ball.mass*slip.dot(slope)/(h*h+1.0/INERTIA_FACTOR)
	var friction := Vector2(jt,js).limit_length(CUSHION_MU*normal_j/c)
	# Do not let friction re-enter the cushion after restitution.
	friction.y = maxf(friction.y,-ball.mass*ball.vel.dot(n)/h)
	_apply_impulse(ball,arm,tangent*friction.x+slope*friction.y)

# Earliest approaching contact with ANY cushion, including round endpoints.
# xy = normal, z = travel, w = jaw flag. Negative travel means no contact.
func _rail_hit(origin: Vector2,dir: Vector2,distance: float,radius: float,jaws_only: bool=false) -> Vector4:
	var best := distance+0.001
	var normal := Vector2.ZERO
	var winning_jaw := false
	var overlap_distance := INF
	for rail in rails:
		var edge := rail[1]-rail[0]
		var jaw := absf(edge.x)>=0.01 and absf(edge.y)>=0.01
		if jaws_only and not jaw:
			continue
		var nearest := Geometry2D.get_closest_point_to_segment(origin,rail[0],rail[1])
		var offset := origin-nearest
		if offset.length()>distance+radius:
			continue
		if offset.length_squared()<=radius*radius and offset.length_squared()>0.000001 and dir.dot(offset)<-0.00001:
			# Adjacent polyline segments share endpoints. Select the closest
			# feature rather than the last overlapping feature in array order.
			if offset.length_squared()<overlap_distance:
				best = 0.0
				overlap_distance = offset.length_squared()
				normal = offset.normalized()
				winning_jaw = jaw
			continue
		var perpendicular := edge.normalized().orthogonal()
		for side in [-1.0,1.0]:
			var n: Vector2 = perpendicular*side
			if dir.dot(n)>=-0.00001:
				continue
			var contact = Geometry2D.segment_intersects_segment(origin,origin+dir*best,rail[0]+n*radius,rail[1]+n*radius)
			if contact!=null:
				var travel: float = origin.distance_to(contact)
				if travel<best:
					best = travel
					normal = n
					winning_jaw = jaw
		for endpoint in rail:
			var travel := _ray_circle(origin,dir,endpoint,radius)
			if travel>=0.0 and travel<best:
				var n := (origin+dir*travel-endpoint).normalized()
				if dir.dot(n)<-0.00001:
					best = travel
					normal = n
					winning_jaw = jaw
	return Vector4(normal.x,normal.y,best,1.0 if winning_jaw else 0.0) if best<=distance and normal!=Vector2.ZERO else Vector4(0,0,-1,0)

func _jaw_hit(origin: Vector2,dir: Vector2,distance: float,radius: float) -> Vector3:
	var hit := _rail_hit(origin,dir,distance,radius,true)
	return Vector3(hit.x,hit.y,hit.z)

func _record_rail(ball: Ball, normal: Vector2) -> void:
	if first_contact<0 and touching.is_empty():
		return
	var side := 0
	if absf(normal.x)>=absf(normal.y):
		side = 0 if normal.x>0 else 1
	else:
		side = 2 if normal.y>0 else 3
	if not rail_contacts.has(ball.number):
		rail_contacts[ball.number] = []
	if not rail_contacts[ball.number].has(side):
		rail_contacts[ball.number].append(side)
	cushion_after_contact = true

func _sweep_cushions(ball: Ball,_dt: float) -> void:
	# Skip only if both ends are safely inside the radius-inset bed.
	var safe := Rect2(LEFT+ball.radius+0.01,TOP+ball.radius+0.01,RIGHT-LEFT-2.0*ball.radius-0.02,BOTTOM-TOP-2.0*ball.radius-0.02)
	if safe.has_point(ball.jaw_start) and safe.has_point(ball.pos):
		return
	if ball.jaw_time<=0.000001:
		return
	var start := ball.jaw_start
	var delta := ball.pos-start
	var distance := delta.length()
	if distance<0.000001:
		return
	var hit := _rail_hit(start,delta/distance,distance,ball.radius)
	if hit.z<0.0:
		return
	var n := Vector2(hit.x,hit.y)
	# Restore the actual state at the beginning of this travel segment.
	# After a ball-ball collision that state is post-impact, not from the
	# start of the whole substep. This avoids a second, false deflection.
	var end_vel := ball.vel
	var end_roll := ball.roll
	var end_side := ball.side
	ball.vel = ball.jaw_start_vel
	ball.roll = ball.jaw_start_roll
	ball.side = ball.jaw_start_side
	var impact_time := ball.jaw_time*hit.z/distance
	_cloth_step(ball,impact_time)
	if ball.vel.dot(n)>=0.0:
		ball.vel = end_vel
		ball.roll = end_roll
		ball.side = end_side
		return
	ball.pos = start+delta/distance*hit.z+n*0.002
	_rail_impulse(ball,n,hit.w>0.5)
	_record_rail(ball,n)
	if ball.kind==Kind.WHITE:
		white_rail_hits += 1
	if first_contact!=-1:
		cushion_after_contact = true
	var remaining := ball.jaw_time-impact_time
	for impact in range(4):
		if remaining<=0.000001:
			break
		var initial_vel := ball.vel
		var initial_roll := ball.roll
		var initial_side := ball.side
		var displacement := _cloth_step(ball,remaining)
		var travel := displacement.length()
		if travel<0.000001:
			break
		var dir := displacement/travel
		var next := _rail_hit(ball.pos,dir,travel,ball.radius)
		if next.z<0.0:
			ball.pos += displacement
			break
		ball.vel = initial_vel
		ball.roll = initial_roll
		ball.side = initial_side
		var elapsed := remaining*next.z/travel
		_cloth_step(ball,elapsed)
		n = Vector2(next.x,next.y)
		ball.pos += dir*next.z+n*0.002
		remaining -= elapsed
		if ball.vel.dot(n)>=0.0:
			break
		_rail_impulse(ball,n,next.w>0.5)
		_record_rail(ball,n)
		if ball.kind==Kind.WHITE:
			white_rail_hits += 1
	ball.jaw_time = 0.0

func _jaw_blocks_capture(ball: Ball,pocket: Vector2) -> bool:
	# The broad capture gate is only a candidate. Never remove a ball
	# from the slate while its actual incoming path still meets a jaw.
	var dir := ball.vel.normalized()
	var travel := clampf((pocket-ball.pos).dot(dir),0.0,80.0)
	if travel<=0.00001:
		return false
	return _jaw_hit(ball.pos,dir,travel,ball.radius).z>=0.0

func _capture_throat(ball: Ball) -> void:
	if not ball.active or ball.vel.is_zero_approx():
		return
	if ball.pos.y>TOP+39.0 and ball.pos.y<BOTTOM-39.0:
		return
	for i in range(pockets.size()):
		var pocket := pockets[i]
		if ball.vel.dot(pocket-ball.pos)<=0.0:
			continue
		if physical_contacts and _jaw_blocks_capture(ball,pocket):
			continue
		var from_top := i<3
		var depth := ball.pos.y-TOP if from_top else BOTTOM-ball.pos.y
		if i==1 or i==4:
			var outward_speed := -ball.vel.y if from_top else ball.vel.y
			# A rail-parallel ball must not be sucked into the middle bag.
			# Commit only after its centre reaches the throat, moving outward.
			if absf(ball.pos.x-640.0)<=(SIDE_GATE if physical_contacts else 12.0) and depth<=3.0 and depth>=-25.0 and outward_speed>maxf(1.0,ball.vel.length()*0.12):
				_pot(ball,pocket)
				return
		else:
			var horizontal := ball.pos.x-LEFT if i==0 or i==3 else RIGHT-ball.pos.x
			# Mouth gate is the diagonal joining the cushion noses, not the pocket well.
			if horizontal+depth<=CORNER_GATE and horizontal>=-24.0 and depth>=-24.0 and horizontal<=CORNER_GATE+5.0 and depth<=CORNER_GATE+5.0:
				_pot(ball,pocket)
				return

func _pocket_radius(i: int) -> float:
	return CAPTURE if i==1 or i==4 else CORNER_CAPTURE

func _capture(ball: Ball) -> void:
	if ball.pos.x>LEFT+40 and ball.pos.x<RIGHT-40 and ball.pos.y>TOP+40 and ball.pos.y<BOTTOM-40:
		return
	for i in range(pockets.size()):
		var pocket := pockets[i]
		var radius := _pocket_radius(i)
		if ball.pos.distance_squared_to(pocket) <= radius*radius and ball.vel.dot(pocket-ball.pos)>0.0:
			if physical_contacts and _jaw_blocks_capture(ball,pocket):
				continue
			var depth := ball.pos.y-TOP if i<3 else BOTTOM-ball.pos.y
			if i==1 or i==4:
				if depth>3.0 or absf(ball.pos.x-640.0)>(SIDE_GATE if physical_contacts else 12.0):
					continue
			else:
				var horizontal := ball.pos.x-LEFT if i==0 or i==3 else RIGHT-ball.pos.x
				if horizontal+depth>CORNER_GATE:
					continue
			_pot(ball,pocket)
			return
	# Escape guard: record separately, not as a pot.
	if not Rect2(LEFT-45,TOP-45,RIGHT-LEFT+90,BOTTOM-TOP+90).has_point(ball.pos):
		ball.active = false
		ball.vel = Vector2.ZERO
		escaped.append(ball.kind)
		escaped_numbers.append(ball.number)

static func pocket_opening(pocket: Vector2) -> float:
	return MIDDLE_OPENING if absf(pocket.x-CENTRE.x)<1.0 else CORNER_OPENING

static func pocket_throat_recess(p: Vector2,pocket: Vector2) -> float:
	# Recesses extend into the cloth, never into the cabinet or the jaws.
	var offset := p-pocket
	if absf(pocket.x-CENTRE.x)<1.0:
		if offset.y*signf(CENTRE.y-pocket.y)<0.0:
			return 0.0
		return MIDDLE_THROAT_RECESS*(1.0-smoothstep(MIDDLE_OPENING,MIDDLE_RECESS_RADIUS,offset.length()))
	var local := Vector2(offset.x*signf(CENTRE.x-pocket.x),offset.y*signf(CENTRE.y-pocket.y))
	if local.x<0.0 or local.y<0.0:
		return 0.0
	return CORNER_THROAT_RECESS*(1.0-smoothstep(CORNER_OPENING,CORNER_RECESS_RADIUS,local.length()))

static func pocket_support_depth(p: Vector2,pocket: Vector2,radius: float) -> float:
	var gap := clampf(pocket_opening(pocket)-p.distance_to(pocket),0.0,radius)
	var lip := radius-sqrt(maxf(0.0,radius*radius-gap*gap))
	return minf(radius,lip+pocket_throat_recess(p,pocket)*(1.0-gap/radius))

static func pocket_centre_limit(ball: Ball) -> float:
	# The full sphere must fit inside the drawn pocket boundary, not 65% of it.
	return pocket_opening(ball.drop_target)-ball.radius-0.5

static func _pocket_inward(pocket: Vector2) -> Vector2:
	if absf(pocket.x-CENTRE.x)<1.0:
		return Vector2.DOWN if pocket.y<CENTRE.y else Vector2.UP
	return Vector2(signf(CENTRE.x-pocket.x),signf(CENTRE.y-pocket.y)).normalized()

func _pocket_step(ball: Ball,dt: float) -> void:
	var pocket := ball.drop_target
	var inward := _pocket_inward(pocket)
	var middle := absf(pocket.x-CENTRE.x)<1.0
	var limit := pocket_centre_limit(ball)
	var chute := pocket+inward*limit*0.80
	if ball.drop_stage==2:
		ball.drop_depth += ball.drop_vz*dt+0.5*GRAVITY*dt*dt
		ball.drop_vz += GRAVITY*dt
		# The return gully runs inward, underneath the slate lip.
		# Keep the projected ball moving until the complete sphere is hidden.
		ball.drop_velocity += inward*GRAVITY*0.18*dt
		ball.drop_velocity *= exp(-2.0*dt)
		ball.pos += ball.drop_velocity*dt
		ball.drop_depth = minf(DROP_DEPTH,ball.drop_depth)
		ball.drop_omega = Vector3(-ball.drop_velocity.y,ball.drop_velocity.x,0.0)/ball.radius
		if ball.drop_omega.length_squared()>0.00001:
			ball.orientation = (Basis(ball.drop_omega.normalized(),ball.drop_omega.length()*dt)*ball.orientation).orthonormalized()
		if ball.drop_depth>=DROP_DEPTH and (ball.pos-pocket).dot(inward)>=pocket_opening(pocket)*0.82+ball.radius:
			ball.drop_depth = DROP_DEPTH
			ball.drop = 0.0
			_commit_pot(ball)
		return
	# Capture at the mouth is not the same as entering the circular well.
	# A slowly arriving ball can still be supported by the throat/slate lip.
	# Constrain its descent until it crosses into the opening. Gravity along
	# the sloping throat then carries it into the well, instead of dropping
	# it vertically through the bed. Fast entries keep their free-flight
	# momentum if they reach the cavity before the support is needed.
	if ball.drop_stage==0 and ball.drop_depth>=0.0:
		var offset := ball.pos-pocket
		var opening := pocket_opening(pocket)
		var distance := offset.length()
		if distance>limit and offset.dot(inward)>0.0 and ball.drop_velocity.dot(offset)<=0.0:
			var toward := -offset.normalized()
			var next := offset+ball.drop_velocity*dt
			var gap := maxf(0.0,opening-next.length())
			# A sphere supported by the lip drops by R-sqrt(R²-gap²).
			# Once the complete centre clearance is reached, it is free.
			var support_depth := pocket_support_depth(pocket+next,pocket,ball.radius)
			var free_depth := ball.drop_depth+ball.drop_vz*dt+0.5*GRAVITY*dt*dt
			if next.length()>limit and free_depth>support_depth:
				var initial := ball.drop_velocity
				var slope := maxf(POCKET_ENTRY_SLOPE,minf(0.75,gap/maxf(1.0,ball.radius)))
				ball.drop_velocity += toward*GRAVITY*slope/(1.0+INERTIA_FACTOR)*dt
				ball.pos += (initial+ball.drop_velocity)*0.5*dt
				var next_depth := pocket_support_depth(ball.pos,pocket,ball.radius)
				ball.drop_depth = minf(free_depth,next_depth)
				ball.drop_vz = maxf(0.0,(ball.drop_depth-minf(support_depth,ball.drop_depth))/dt)
				ball.drop_omega = Vector3(-ball.drop_velocity.y,ball.drop_velocity.x,0.0)/ball.radius
				if ball.drop_omega.length_squared()>0.00001:
					ball.orientation = (Basis(ball.drop_omega.normalized(),ball.drop_omega.length()*dt)*ball.orientation).orthonormalized()
				return
	# Free fall retains incoming linear and angular velocity. The liner
	# floor can bounce the ball, and its slope leads into a separate chute.
	var grounded := ball.drop_stage==1 and ball.drop_depth>=POCKET_FLOOR_DEPTH-0.001 and absf(ball.drop_vz)<1.0
	if grounded:
		ball.drop_velocity += (chute-ball.pos).normalized()*GRAVITY*POCKET_SLOPE/(1.0+INERTIA_FACTOR)*dt
		ball.drop_velocity *= exp(-POCKET_FLOOR_DAMPING*dt)
		ball.drop_omega = Vector3(-ball.drop_velocity.y,ball.drop_velocity.x,0.0)/ball.radius
	else:
		ball.drop_depth += ball.drop_vz*dt+0.5*GRAVITY*dt*dt
		ball.drop_vz += GRAVITY*dt
	# Resolve the wall at the actual intersection of the swept ball centre
	# with the radius-inset liner. Spend the remaining time on the rebound.
	# This prevents fast balls appearing beyond the back and permits rattles.
	var remaining := dt
	for impact in range(8):
		if remaining<=0.000001:
			break
		var offset := ball.pos-pocket
		var delta := ball.drop_velocity*remaining
		var next := offset+delta
		var mouth_open := middle and not ball.drop_committed and ball.drop_stage==0 and ball.drop_depth<=0.0 and next.dot(inward)>0.0 and ball.drop_velocity.dot(inward)>0.0 and absf(next.x)<=SIDE_GATE
		if mouth_open:
			ball.pos += delta
			var bed_y := TOP+ball.radius+0.01 if inward.y>0.0 else BOTTOM-ball.radius-0.01
			if (ball.pos.y-bed_y)*inward.y>=0.0:
				ball.active = true
				ball.drop = 0.0
				ball.drop_depth = 0.0
				ball.vel = ball.drop_velocity
				_set_omega(ball,ball.drop_omega)
				return
			break
		var fraction := 2.0
		var qa := delta.length_squared()
		if qa>0.00000001 and next.length()>limit:
			var qb := offset.dot(delta)
			var qc := offset.length_squared()-limit*limit
			var disc := qb*qb-qa*qc
			if qc>0.0 and qb>=0.0:
				fraction = 0.0
			elif disc>=0.0:
				var exit_t := (-qb+sqrt(disc))/qa
				if exit_t>=0.0 and exit_t<=1.0:
					fraction = exit_t
			elif next.dot(delta)>0.0:
				fraction = 1.0
		if fraction>1.0:
			ball.pos += delta
			break
		var normal := (offset+delta*fraction).normalized()
		ball.pos = pocket+normal*(limit-0.001)
		remaining *= 1.0-fraction
		var outward := ball.drop_velocity.dot(normal)
		if outward<=0.0:
			break
		ball.drop_wall_hits += 1
		var back := middle and ball.drop_stage==0 and normal.dot(inward)<-0.5
		if back:
			# Sloped back facing redirects some horizontal energy upward.
			var n := Vector3(normal.x,normal.y,MIDDLE_BACK_SLOPE).normalized()
			var v := Vector3(ball.drop_velocity.x,ball.drop_velocity.y,ball.drop_vz)
			var approach := v.dot(n)
			if approach>0.0:
				v -= n*(1.0+MIDDLE_BACK_E)*approach
			ball.drop_velocity = Vector2(v.x,v.y)
			ball.drop_vz = v.z
		else:
			var tangent_retention := POCKET_FLOOR_WALL_TANGENT if ball.drop_stage==1 else POCKET_WALL_TANGENT
			var restitution := POCKET_FLOOR_WALL_E if ball.drop_stage==1 else POCKET_WALL_E
			ball.drop_velocity = (ball.drop_velocity-normal*outward)*tangent_retention-normal*outward*restitution
		ball.drop_omega *= 0.9
	if ball.drop_depth>=POCKET_FLOOR_DEPTH:
		if not grounded:
			ball.drop_depth = POCKET_FLOOR_DEPTH
			ball.drop_vz = -absf(ball.drop_vz)*POCKET_FLOOR_E
			if absf(ball.drop_vz)<35.0:
				ball.drop_vz = 0.0
			ball.drop_velocity *= 0.72
			ball.drop_stage = 1
		# Only enter the chute after contacting the floor and reaching
		# its outlet. No fixed animation timer commits the pot.
		if ball.pos.distance_to(chute)<ball.radius*0.35 and absf(ball.drop_vz)<1.0 and ball.drop_velocity.dot(inward)>=0.0:
			ball.drop_stage = 2
			ball.drop_vz = 0.0
			ball.drop_velocity = inward*maxf(0.0,ball.drop_velocity.dot(inward))+ball.drop_velocity.slide(inward)*0.25
	if ball.drop_omega.length_squared()>0.00001:
		ball.orientation = (Basis(ball.drop_omega.normalized(),ball.drop_omega.length()*dt)*ball.orientation).orthonormalized()

func _commit_pot(ball: Ball) -> void:
	if ball.drop_committed:
		return
	ball.drop_committed = true
	potted.append(ball.kind)
	shot_pot_numbers.append(ball.number)
	return_numbers.append(ball.number)
	if ball.kind != Kind.WHITE:
		pocketed_balls.append(ball.kind)
		pocketed_numbers.append(ball.number)

func _pot(ball: Ball,pocket: Vector2) -> void:
	ball.active = false
	ball.drop = 1.0
	ball.drop_start = ball.pos
	ball.drop_target = pocket
	ball.drop_depth = 0.0
	ball.drop_vz = 0.0
	ball.drop_velocity = ball.vel
	ball.drop_omega = _omega(ball)
	ball.drop_stage = 0
	ball.drop_committed = false
	ball.drop_wall_hits = 0
	ball.vel = Vector2.ZERO
	ball.roll = Vector2.ZERO
	ball.side = 0.0
	if not physical_contacts:
		_commit_pot(ball)

func _collide(i: int,j: int,dt: float,first_iteration: bool) -> void:
	var a := balls[i]
	var b := balls[j]
	var offset := b.pos-a.pos
	var minimum := a.radius+b.radius
	var squared := offset.length_squared()
	var mask := (1<<i)|(1<<j)
	var time_fraction := -1.0
	var normal := Vector2.ZERO
	# Resolve the first impact at the true swept-circle contact, rather than
	# deriving a cut angle from the overlap at the end of a fast substep.
	if continuous_contacts and first_iteration and (contact_mask&mask)==0:
		var delta_a := a.pos-a.previous_pos
		var delta_b := b.pos-b.previous_pos
		var relative_delta := delta_b-delta_a
		if relative_delta.length_squared()>0.0000001 and squared<=pow(minimum+relative_delta.length(),2.0):
			var initial := b.previous_pos-a.previous_pos
			var c := initial.length_squared()-minimum*minimum
			var qa := relative_delta.length_squared()
			var qb := initial.dot(relative_delta)
			var disc := qb*qb-qa*c
			if c>=-0.001 and qb<0.0 and disc>=0.0:
				var t := (-qb-sqrt(disc))/qa
				if t>=0.0 and t<=1.0:
					time_fraction = t
					normal = (initial+relative_delta*t).normalized()
	if time_fraction<0.0:
		if squared>=minimum*minimum:
			return
		var dist := sqrt(squared)
		normal = offset/dist if dist>0.00001 else Vector2.RIGHT
		var inv_sum := 1.0/a.mass+1.0/b.mass
		var correction := normal*(minimum-dist+0.001)/inv_sum
		a.pos -= correction/a.mass
		b.pos += correction/b.mass
	# The swept contact happens before the end of the substep. Restore
	# angular and linear state at impact so cloth drag is not applied twice
	# or to the wrong ball after a collision.
	var free_a := a.pos-a.previous_pos
	var free_b := b.pos-b.previous_pos
	var impact_a := Vector2.ZERO
	var impact_b := Vector2.ZERO
	if physical_contacts and time_fraction>=0.0:
		var end_a := [a.vel,a.roll,a.side]
		var end_b := [b.vel,b.roll,b.side]
		a.vel = a.start_vel
		a.roll = a.start_roll
		a.side = a.start_side
		b.vel = b.start_vel
		b.roll = b.start_roll
		b.side = b.start_side
		impact_a = _cloth_step(a,dt*time_fraction)
		impact_b = _cloth_step(b,dt*time_fraction)
		if (b.vel-a.vel).dot(normal)>=0.0:
			a.vel = end_a[0]
			a.roll = end_a[1]
			a.side = end_a[2]
			b.vel = end_b[0]
			b.roll = end_b[1]
			b.side = end_b[2]
			return
	var relative := (b.vel-a.vel).dot(normal)
	if relative>=0.0:
		return
	var ia := 1.0/a.mass
	var ib := 1.0/b.mass
	var impulse := -(1.0+BALL_RESTITUTION)*relative/(ia+ib)
	if time_fraction>=0.0:
		a.pos = a.previous_pos.lerp(a.pos,time_fraction)-normal*0.0005
		b.pos = b.previous_pos.lerp(b.pos,time_fraction)+normal*0.0005
	a.vel -= normal*impulse*ia
	b.vel += normal*impulse*ib
	if physical_contacts:
		_ball_friction(a,b,normal,impulse)
		# A previous segment must never be replayed using the new velocity.
		# For overlap-only contacts there is no known remaining travel time.
		var segment_time := dt*(1.0-time_fraction) if time_fraction>=0.0 else 0.0
		for body in [a,b]:
			body.jaw_start = body.pos
			body.jaw_start_vel = body.vel
			body.jaw_start_roll = body.roll
			body.jaw_start_side = body.side
			body.jaw_time = segment_time
	if time_fraction>=0.0:
		var remaining := dt*(1.0-time_fraction)
		if physical_contacts:
			var after_a := _cloth_step(a,remaining)
			var after_b := _cloth_step(b,remaining)
			a.pos += after_a
			b.pos += after_b
			if a.kind==Kind.WHITE:
				shot_distance += impact_a.length()+after_a.length()-free_a.length()
			if b.kind==Kind.WHITE:
				shot_distance += impact_b.length()+after_b.length()-free_b.length()
		else:
			a.pos += a.vel*remaining
			b.pos += b.vel*remaining
	contact_mask |= mask
	if i==0 and first_contact==-1:
		first_contact = j

static func cushion_restitution(base: float,normal_speed: float) -> float:
	# Calibrate to the normal component, not the total speed. A glancing
	# impact can remain gentle even if the ball travels quickly along a rail.
	var soft := 1.0-smoothstep(0.0,CUSHION_SOFT_SPEED,normal_speed)
	var firm := smoothstep(1000.0,CUSHION_FIRM_SPEED,normal_speed)
	return clampf(base-CUSHION_SOFT_LOSS*soft+CUSHION_FIRM_GAIN*firm,0.0,0.96)

func _physical_cushion_overlap(ball: Ball) -> void:
	var best := ball.radius*ball.radius
	var nearest_point := Vector2.ZERO
	var is_jaw := false
	for rail in rails:
		var nearest := Geometry2D.get_closest_point_to_segment(ball.pos,rail[0],rail[1])
		var squared := ball.pos.distance_squared_to(nearest)
		if squared<best:
			best = squared
			nearest_point = nearest
			is_jaw = absf(rail[0].x-rail[1].x)>0.01 and absf(rail[0].y-rail[1].y)>0.01
	if best>=ball.radius*ball.radius:
		return
	var dist := sqrt(best)
	var n := (ball.pos-nearest_point)/dist if dist>0.00001 else (CENTRE-nearest_point).normalized()
	ball.pos += n*(ball.radius-dist+0.001)
	if ball.vel.dot(n)<0.0:
		_rail_impulse(ball,n,is_jaw)
		_record_rail(ball,n)
		if ball.kind==Kind.WHITE:
			white_rail_hits += 1
		if first_contact!=-1:
			cushion_after_contact = true

func _cushions(ball: Ball) -> void:
	if ball.pos.x>LEFT+ball.radius and ball.pos.x<RIGHT-ball.radius and ball.pos.y>TOP+ball.radius and ball.pos.y<BOTTOM-ball.radius:
		return
	if physical_contacts:
		_physical_cushion_overlap(ball)
		return
	for rail in rails:
		var nearest := Geometry2D.get_closest_point_to_segment(ball.pos,rail[0],rail[1])
		var offset := ball.pos-nearest
		var squared := offset.length_squared()
		if squared >= ball.radius*ball.radius:
			continue
		var dist := sqrt(squared)
		var n := offset/dist if dist>0.00001 else (CENTRE-nearest).normalized()
		ball.pos += n*(ball.radius-dist+0.001)
		var speed := ball.vel.dot(n)
		if speed < 0:
			if ball.kind == Kind.WHITE:
				white_rail_hits += 1
			if physical_contacts:
				var jaw := absf(rail[0].x-rail[1].x)>0.01 and absf(rail[0].y-rail[1].y)>0.01
				_rail_impulse(ball,n,jaw)
				_record_rail(ball,n)
				if first_contact != -1:
					cushion_after_contact = true
				continue
			_record_rail(ball,n)
			var rolling := (ball.vel-ball.roll).length_squared()<=9.0
			var restitution := ROLL_RESTITUTION if rolling else RAIL_RESTITUTION
			# Empirical oblique cushion loss from the recorded rebound sequence.
			# Preserve the established head-on restitution and smoothly blend for angled impacts.
			var tangent := n.orthogonal()
			var tangent_speed := ball.vel.dot(tangent)
			var weight := clampf(absf(tangent_speed)/maxf(1.0,absf(speed))*8.0,0.0,1.0)
			if rolling and oblique_rail_loss:
				restitution = lerpf(ROLL_RESTITUTION,0.55,weight)
				ball.vel -= tangent*tangent_speed*0.20*weight
			elif not rolling and sliding_rail_loss:
				# Sliding impacts lose tangential energy as well as normal speed.
				# Keep the established head-on response; blend by incidence angle.
				restitution = lerpf(RAIL_RESTITUTION,SLIDING_OBLIQUE_RESTITUTION,weight)
				ball.vel -= tangent*tangent_speed*SLIDING_TANGENT_LOSS*weight
			restitution = cushion_restitution(restitution,absf(speed))
			ball.vel -= n*(1.0+restitution)*speed
			if rolling:
				ball.roll = ball.vel
			else:
				var roll_normal := ball.roll.dot(n)
				var roll_restitution := RAIL_RESTITUTION*0.65
				if sliding_rail_loss:
					roll_restitution = lerpf(roll_restitution,SLIDING_ROLL_RESTITUTION,weight)
					ball.roll -= tangent*ball.roll.dot(tangent)*(1.0-SLIDING_TANGENT_ROLL_RETENTION)*weight
				if roll_normal<0.0:
					ball.roll -= n*(1.0+roll_restitution)*roll_normal
			var transfer := SIDE_CUSHION_TRANSFER if enhanced_spin else 0.18
			var limit := absf(speed)*(SIDE_CUSHION_LIMIT if enhanced_spin else 0.28)
			ball.vel += tangent*clampf(ball.side*transfer,-limit,limit)
			ball.side *= SIDE_CUSHION_RETENTION if enhanced_spin else 0.55
			if first_contact != -1:
				cushion_after_contact = true

func trace(direction: Vector2) -> Dictionary:
	var origin := balls[0].pos
	var dir := direction.normalized()
	var best := 1500.0
	var hit := -1
	for rail in rails:
		var normal := (rail[1]-rail[0]).normalized().orthogonal()*WHITE_RADIUS
		for side in [-1.0,1.0]:
			var intersection = Geometry2D.segment_intersects_segment(origin,origin+dir*best,rail[0]+normal*side,rail[1]+normal*side)
			if intersection != null:
				best = minf(best,origin.distance_to(intersection))
		for endpoint in rail:
			var distance := _ray_circle(origin,dir,endpoint,WHITE_RADIUS)
			if distance>=0 and distance<best:
				best = distance
	for i in range(pockets.size()):
		var distance := _ray_circle(origin,dir,pockets[i],_pocket_radius(i))
		if distance>=0 and distance<best:
			best = distance
	for i in range(1,balls.size()):
		if not balls[i].active:
			continue
		var distance := _ray_circle(origin,dir,balls[i].pos,WHITE_RADIUS+balls[i].radius)
		if distance>=0 and distance<best:
			best = distance
			hit = i
	return {"point":origin+dir*best,"ball":hit}

func _ray_circle(origin: Vector2,dir: Vector2,centre: Vector2,radius: float) -> float:
	var offset := centre-origin
	var along := offset.dot(dir)
	var discriminant := radius*radius-(offset.length_squared()-along*along)
	if discriminant < 0:
		return -1.0
	var distance := along-sqrt(discriminant)
	if distance>=0:
		return distance
	return 0.0 if offset.length_squared()<=radius*radius and along>0.0 else -1.0
