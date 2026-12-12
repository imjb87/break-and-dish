extends SceneTree
## Independent native Jolt experiment; not the live game solver.
## Metric balls, gravity, sphere contacts and restitution. These are
## capability checks, not calibration against Iron Man measurements.
var laboratory: Node3D
var failed := false

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool,label: String) -> void:
	print("JOLT LAB ", "PASS " if ok else "FAIL ",label)
	failed = failed or not ok

func _sphere(p: Vector3,bounce: float,gravity: float) -> RigidBody3D:
	var body := RigidBody3D.new()
	body.mass = 0.1185
	body.gravity_scale = gravity
	body.can_sleep = false
	body.continuous_cd = true
	body.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	body.angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	body.linear_damp = 0.0
	body.angular_damp = 0.0
	body.physics_material_override = PhysicsMaterial.new()
	body.physics_material_override.bounce = bounce
	body.physics_material_override.friction = 0.0
	var collision := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.0254
	collision.shape = sphere
	body.add_child(collision)
	body.position = p
	laboratory.add_child(body)
	return body

func _run() -> void:
	_check(ProjectSettings.get_setting("physics/3d/physics_engine")=="Jolt Physics","native engine selected")
	laboratory = Node3D.new()
	root.add_child(laboratory)
	var floor := StaticBody3D.new()
	var floor_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.0,0.05,1.0)
	floor_shape.shape = box
	floor.add_child(floor_shape)
	floor.position = Vector3(0,-0.025,0)
	floor.physics_material_override = PhysicsMaterial.new()
	floor.physics_material_override.bounce = 0.4
	laboratory.add_child(floor)
	var falling := _sphere(Vector3(0,0.20,0),0.0,1.0)
	var a := _sphere(Vector3(-0.20,0.40,0.2),0.97,0.0)
	var b := _sphere(Vector3(0.0,0.40,0.2),0.0,0.0)
	a.linear_velocity = Vector3.RIGHT
	var lowest := INF
	var bounced := false
	var transferred := false
	var downward := false
	for i in range(90):
		await physics_frame
		lowest = minf(lowest,falling.position.y)
		downward = downward or falling.linear_velocity.y < -0.5
		bounced = bounced or (downward and falling.linear_velocity.y>0.10)
		transferred = transferred or b.linear_velocity.x>0.75
	_check(downward and bounced and lowest>0.018,"gravity, floor contact and upward rebound")
	_check(transferred,"sphere-to-sphere momentum transfer")
	print("JOLT LAB floor minimum m ",lowest," recipient speed m/s ",b.linear_velocity.x)
	quit(1 if failed else 0)
