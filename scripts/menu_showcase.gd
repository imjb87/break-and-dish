extends Node2D
## A static, separately lit 3D product shot using the actual table and
## numbered ball meshes. No match, timer or physics stepping in the menu.
const Physics = preload("res://scripts/pool_physics.gd")
const Renderer = preload("res://scripts/table_world_3d.gd")
var renderer: Node2D
var texture: Texture2D

func _ready() -> void:
	var sim = Physics.new()
	sim.empty_table()
	# Compose foreground subjects rather than showing the whole table.
	# Ball scale stays physical; only the showcase camera changes.
	sim.place_white(Vector2(540,550))
	sim.place_object(8,Vector2(472,591))
	sim.place_object(3,Vector2(432,520))
	sim.place_object(12,Vector2(805,581))
	sim.place_object(6,Vector2(903,526))
	sim.place_object(10,Vector2(865,454))
	var grain := Image.create(128,128,false,Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4185
	for y in range(128):
		for x in range(128):
			var v := rng.randf()
			grain.set_pixel(x,y,Color(v,v,v))
	grain.generate_mipmaps()
	renderer = Renderer.new()
	add_child(renderer)
	renderer.setup(sim,ImageTexture.create_from_image(grain),460.0)
	renderer.image.hide()
	renderer.view.size = Vector2i(1440,720)
	renderer.view.msaa_3d = Viewport.MSAA_2X
	# Near cloth-level perspective like a real pool-room product photo.
	# The distant rail stays low enough to leave a clean dark hero area.
	renderer.camera.position = Vector3(0,0.23,0.80)
	renderer.camera.look_at(Vector3(0,0.085,-0.54),Vector3.UP)
	renderer.camera.set_perspective(46.0,0.02,8.0)
	for i in range(sim.balls.size()):
		var ball = sim.balls[i]
		var mesh: MeshInstance3D = renderer.balls[i]
		mesh.visible = ball.active
		var contact: MeshInstance3D = renderer.contacts[i]
		contact.visible = ball.active
		if not ball.active:
			continue
		mesh.position = Renderer.point(ball.pos,ball.radius)
		mesh.scale = Vector3.ONE*ball.radius*Renderer.S
		contact.position = Renderer.point(ball.pos+Vector2(ball.radius*0.19,ball.radius*0.27),0.12)
		contact.scale = Vector3(ball.radius*1.48*Renderer.S,1.0,ball.radius*1.36*Renderer.S)
		var material := mesh.material_override as ShaderMaterial
		material.set_shader_parameter("ball_kind",ball.kind)
		material.set_shader_parameter("ball_number",float(ball.number))
		var facing: Basis = Basis(Vector3.RIGHT,-1.13) if ball.number in [8,12] else ball.orientation
		material.set_shader_parameter("axis_x",facing.x)
		material.set_shader_parameter("axis_y",facing.y)
		material.set_shader_parameter("axis_z",facing.z)
	renderer.cue.hide()
	# The existing physically shaded meshes receive softer studio light.
	for node in renderer.world.get_children():
		if node is DirectionalLight3D:
			node.light_energy *= 1.22
	# Cabinet fascia gives the low camera real depth rather than a flat
	# illustration. Keep it below the playing bed and pocket wells.
	var cabinet := BoxMesh.new()
	cabinet.size = Vector3(1.92,0.13,1.095)
	var body := MeshInstance3D.new()
	body.mesh = cabinet
	body.position = Vector3(0,-0.115,0.020)
	var laminate := StandardMaterial3D.new()
	laminate.albedo_color = Color("#20262c")
	laminate.roughness = 0.63
	body.material_override = laminate
	renderer.world.add_child(body)
	renderer.view.render_target_update_mode = SubViewport.UPDATE_ONCE
	texture = renderer.view.get_texture()
