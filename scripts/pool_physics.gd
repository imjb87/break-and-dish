extends RefCounted
## Planar fixed-step prototype. Distances in logical table pixels.
const LEFT := 160.0
const RIGHT := 1120.0
const TOP := 132.0
const BOTTOM := 612.0
const CENTRE := Vector2(640, 372)
const BAULK := 400.0
const RADIUS := 13.0
const WHITE_RADIUS := RADIUS * 15.0 / 16.0
const STEP := 1.0 / 240.0
const MAX_SPEED := 1500.0
const DECEL := 115.0
const BALL_RESTITUTION := 0.96
const RAIL_RESTITUTION := 0.78
const CAPTURE := 19.0

enum Kind { WHITE, RED, YELLOW, BLACK }

class Ball extends RefCounted:
	var kind: int
	var pos: Vector2
	var vel := Vector2.ZERO
	var radius: float
	var mass: float
	var active := true

	func _init(p: Vector2, k: int, r: float) -> void:
		pos = p
		kind = k
		radius = r
		mass = pow(r / 13.0, 3.0)

var balls: Array[Ball] = []
var pockets := PackedVector2Array([
	Vector2(149, 121), Vector2(640, 116), Vector2(1131, 121),
	Vector2(149, 623), Vector2(640, 628), Vector2(1131, 623)])
var rails: Array[PackedVector2Array] = []
var accumulator := 0.0
var first_contact := -1
var potted: Array[int] = []
var escaped: Array[int] = []
var cushion_after_contact := false

func _init() -> void:
	for y in [TOP, BOTTOM]:
		var out: float = -1.0 if y == TOP else 1.0
		_rail(Vector2(188,y), Vector2(613,y))
		_rail(Vector2(667,y), Vector2(1092,y))
		_rail(Vector2(188,y), Vector2(170,y+out*19))
		_rail(Vector2(613,y), Vector2(622,y+out*19))
		_rail(Vector2(667,y), Vector2(658,y+out*19))
		_rail(Vector2(1092,y), Vector2(1110,y+out*19))
	for x in [LEFT, RIGHT]:
		var out: float = -1.0 if x == LEFT else 1.0
		_rail(Vector2(x,160), Vector2(x,584))
		_rail(Vector2(x,160), Vector2(x+out*19,142))
		_rail(Vector2(x,584), Vector2(x+out*19,602))
	rack()

func _rail(a: Vector2, b: Vector2) -> void:
	rails.append(PackedVector2Array([a,b]))

func rack() -> void:
	balls.clear()
	balls.append(Ball.new(Vector2(340,372), Kind.WHITE, WHITE_RADIUS))
	# Provisional rack pattern; official arrangement to be verified with rules.
	var pattern := [Kind.RED, Kind.YELLOW, Kind.RED,
		Kind.RED, Kind.BLACK, Kind.YELLOW,
		Kind.YELLOW, Kind.RED, Kind.YELLOW, Kind.RED,
		Kind.RED, Kind.YELLOW, Kind.RED, Kind.YELLOW, Kind.YELLOW]
	var index := 0
	var spacing := RADIUS * 2.0 + 0.05
	var apex := 880.0 - sqrt(3.0) * spacing
	for row in range(5):
		for col in range(row+1):
			var p := Vector2(apex + row*spacing*sqrt(3.0)/2.0, 372.0+(col-row/2.0)*spacing)
			balls.append(Ball.new(p,pattern[index],RADIUS))
			index += 1
	accumulator = 0.0
	_clear_shot()

func _clear_shot() -> void:
	first_contact = -1
	potted.clear()
	escaped.clear()
	cushion_after_contact = false

func moving() -> bool:
	for ball in balls:
		if ball.active and ball.vel != Vector2.ZERO:
			return true
	return false

func strike(direction: Vector2, power: float) -> bool:
	if moving() or not balls[0].active or direction.is_zero_approx() or power <= 0:
		return false
	_clear_shot()
	balls[0].vel = direction.normalized()*MAX_SPEED*clampf(power,0.0,1.0)
	return true

func can_place_white(p: Vector2) -> bool:
	if not Rect2(LEFT+WHITE_RADIUS,TOP+WHITE_RADIUS,RIGHT-LEFT-2*WHITE_RADIUS,BOTTOM-TOP-2*WHITE_RADIUS).has_point(p):
		return false
	for i in range(1,balls.size()):
		if balls[i].active and balls[i].pos.distance_to(p) < balls[i].radius+WHITE_RADIUS+0.1:
			return false
	for pocket in pockets:
		if pocket.distance_to(p) < CAPTURE+WHITE_RADIUS:
			return false
	return true

func place_white(p: Vector2) -> bool:
	if moving() or not can_place_white(p):
		return false
	balls[0].pos = p
	balls[0].vel = Vector2.ZERO
	balls[0].active = true
	return true

func advance(delta: float) -> void:
	if not moving():
		accumulator = 0.0
		return
	accumulator += minf(delta,0.1)
	while accumulator >= STEP:
		_step()
		accumulator -= STEP

func _step() -> void:
	for ball in balls:
		if not ball.active:
			continue
		ball.pos += ball.vel*STEP
		ball.vel = ball.vel.move_toward(Vector2.ZERO, DECEL*STEP)
		if ball.vel.length_squared() < 4.0:
			ball.vel = Vector2.ZERO
		_capture(ball)
	for iteration in range(3):
		for i in range(balls.size()):
			if not balls[i].active:
				continue
			for j in range(i+1,balls.size()):
				if balls[j].active:
					_collide(i,j)
		for ball in balls:
			if ball.active:
				_cushions(ball)
				_capture(ball)

func _capture(ball: Ball) -> void:
	for pocket in pockets:
		if ball.pos.distance_squared_to(pocket) <= CAPTURE*CAPTURE:
			ball.active = false
			ball.vel = Vector2.ZERO
			potted.append(ball.kind)
			return
	# Escape guard: record separately, not as a pot.
	if not Rect2(LEFT-45,TOP-45,RIGHT-LEFT+90,BOTTOM-TOP+90).has_point(ball.pos):
		ball.active = false
		ball.vel = Vector2.ZERO
		escaped.append(ball.kind)

func _collide(i: int,j: int) -> void:
	var a := balls[i]
	var b := balls[j]
	var offset := b.pos-a.pos
	var dist := offset.length()
	var minimum := a.radius+b.radius
	if dist >= minimum:
		return
	var n := offset/dist if dist>0.00001 else Vector2.RIGHT
	var ia := 1.0/a.mass
	var ib := 1.0/b.mass
	var correction := n*(minimum-dist+0.001)/(ia+ib)
	a.pos -= correction*ia
	b.pos += correction*ib
	var relative := (b.vel-a.vel).dot(n)
	if relative >= 0:
		return
	var impulse := -(1.0+BALL_RESTITUTION)*relative/(ia+ib)
	a.vel -= n*impulse*ia
	b.vel += n*impulse*ib
	if i == 0 and first_contact == -1:
		first_contact = j

func _cushions(ball: Ball) -> void:
	for rail in rails:
		var nearest := Geometry2D.get_closest_point_to_segment(ball.pos,rail[0],rail[1])
		var offset := ball.pos-nearest
		var dist := offset.length()
		if dist >= ball.radius:
			continue
		var n := offset/dist if dist>0.00001 else (CENTRE-nearest).normalized()
		ball.pos += n*(ball.radius-dist+0.001)
		var speed := ball.vel.dot(n)
		if speed < 0:
			ball.vel -= n*(1.0+RAIL_RESTITUTION)*speed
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
	for pocket in pockets:
		var distance := _ray_circle(origin,dir,pocket,CAPTURE)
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
	return distance if distance>=0 else -1.0
