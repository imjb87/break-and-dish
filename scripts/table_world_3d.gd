extends Node2D
## Experimental spatial renderer. The measured planar solver remains authoritative.
const Physics = preload("res://scripts/pool_physics.gd")
const S := 1.0/Physics.PX_PER_METRE
const TABLE_SHADER = preload("res://assets/table_3d.gdshader")
const BALL_SHADER = preload("res://assets/ball_3d.gdshader")
const CUE_SHADER = preload("res://assets/cue_3d.gdshader")
const TABLE_ART = preload("res://assets/table.svg")
const CUE_ART = preload("res://assets/power_cue.svg")
const NUMBERS = preload("res://assets/numbers.svg")
const PICKUP_ART = preload("res://assets/white_pickup.svg")
var view: SubViewport
var image: Sprite2D
var camera: Camera3D
var world: Node3D
var surface: ShaderMaterial
var bed_surface: ShaderMaterial
var contacts: Array[MeshInstance3D] = []
const CONTACT_SHADER = preload("res://assets/contact_3d.gdshader")
const WELL_SHADER = preload("res://assets/well_3d.gdshader")
var balls: Array[MeshInstance3D] = []
var wells: Array[MeshInstance3D] = []
var cue: MeshInstance3D

static func point(p: Vector2,h: float=0.0) -> Vector3:
	return Vector3((p.x-640.0)*S,h*S,(p.y-360.0)*S)

func setup(sim,grain: Texture2D,cue_length: float) -> void:
	view = SubViewport.new()
	view.size = Vector2i(1280,720)
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_2X
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(view)
	world = Node3D.new()
	view.add_child(world)
	image = Sprite2D.new()
	image.centered = false
	image.texture = view.get_texture()
	add_child(image)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color(0.94,0.96,1.0)
	environment.environment.ambient_light_energy = 0.72
	world.add_child(environment)
	camera = Camera3D.new()
	world.add_child(camera)
	camera.position = Vector3(0,3.5,0)
	camera.look_at(Vector3.ZERO,Vector3(0,0,-1))
	camera.set_orthogonal(720.0*S,0.01,6.0)
	camera.current = true
	var key := DirectionalLight3D.new()
	world.add_child(key)
	key.position = Vector3(-0.52,3.5,-0.66)
	key.look_at(Vector3.ZERO)
	key.light_color = Color(1.0,0.97,0.91)
	key.light_energy = 0.38
	key.shadow_enabled = true
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	key.directional_shadow_max_distance = 5.0
	key.shadow_bias = 0.025
	key.shadow_normal_bias = 0.45
	key.shadow_blur = 1.4
	key.shadow_opacity = 0.58
	var fill := DirectionalLight3D.new()
	world.add_child(fill)
	fill.position = Vector3(1.1,2.3,-0.4)
	fill.look_at(Vector3.ZERO)
	fill.light_energy = 0.10
	fill.light_color = Color(0.85,0.93,1.0)
	surface = ShaderMaterial.new()
	surface.shader = TABLE_SHADER
	surface.set_shader_parameter("artwork",TABLE_ART)
	surface.set_shader_parameter("grain",grain)
	surface.set_shader_parameter("pickup_art",PICKUP_ART)
	bed_surface = surface.duplicate() as ShaderMaterial
	bed_surface.set_shader_parameter("bed_recess",true)
	_mesh(_bed_mesh(sim.pockets),bed_surface).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Closed raised profiles use the existing visible cushion polygon,
	# not new collision coordinates. The 2D solver is untouched.
	var top := PackedVector2Array([Vector2(175,113),Vector2(180,122),Vector2(186,128),Vector2(194,131),Vector2(204,132),Vector2(584,132),Vector2(594,131),Vector2(603,127),Vector2(611,120),Vector2(618,110),Vector2(175,110)])
	var left := PackedVector2Array([Vector2(141,147),Vector2(150,152),Vector2(156,158),Vector2(159,166),Vector2(160,176),Vector2(160,568),Vector2(159,578),Vector2(156,586),Vector2(150,592),Vector2(141,597)])
	for flip_x in [false,true]:
		for flip_y in [false,true]:
			_cushion(top,flip_x,flip_y,false)
		_cushion(left,flip_x,false,true)
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = Color("#030405")
	for pocket in sim.pockets:
		var liner := ShaderMaterial.new()
		liner.shader = WELL_SHADER
		liner.set_shader_parameter("outlet_direction",Physics._pocket_inward(pocket))
		liner.set_shader_parameter("floor_depth_m",Physics.POCKET_FLOOR_DEPTH*S)
		liner.set_shader_parameter("outlet_offset_m",(Physics.pocket_opening(pocket)-Physics.RADIUS-0.5)*0.80*S)
		liner.set_shader_parameter("outlet_radius_m",(Physics.RADIUS+0.8)*S)
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = Physics.pocket_opening(pocket)*S
		cylinder.bottom_radius = cylinder.top_radius
		cylinder.height = Physics.POCKET_FLOOR_DEPTH*S
		cylinder.radial_segments = 48
		cylinder.rings = 1
		cylinder.cap_top = false
		cylinder.cap_bottom = true
		var well := _mesh(cylinder,liner)
		well.position = point(pocket,-Physics.POCKET_FLOOR_DEPTH*0.5)
		well.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wells.append(well)
		# The outlet opens into a dark channel rather than a transparent
		# hole through the whole scene. The backing sits below all ball travel.
		var backing := CylinderMesh.new()
		backing.top_radius = cylinder.top_radius
		backing.bottom_radius = cylinder.top_radius
		backing.height = 0.002
		backing.radial_segments = 48
		var backing_mesh := _mesh(backing,dark)
		backing_mesh.position = point(pocket,-Physics.DROP_DEPTH-2.0)
		backing_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 48
	sphere.rings = 24
	var contact_plane := PlaneMesh.new()
	contact_plane.size = Vector2(2.0,2.0)
	var contact_material := ShaderMaterial.new()
	contact_material.shader = CONTACT_SHADER
	for i in range(16):
		var material := ShaderMaterial.new()
		material.shader = BALL_SHADER
		material.set_shader_parameter("numbers",NUMBERS)
		balls.append(_mesh(sphere,material))
		var contact := _mesh(contact_plane,contact_material)
		contact.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		contacts.append(contact)
	var cue_material := ShaderMaterial.new()
	cue_material.shader = CUE_SHADER
	cue_material.set_shader_parameter("cue_art",CUE_ART)
	cue = _mesh(_cue_mesh(cue_length),cue_material)

func _bed_mesh(pockets: PackedVector2Array) -> ArrayMesh:
	# One continuous bed with dense vertices around all six lips.
	# No overlay geometry or intersecting annulus at the openings.
	var xs := PackedFloat32Array([0.0,112.0])
	for i in range(113,179):
		xs.append(float(i))
	for i in range(609,672):
		xs.append(float(i))
	xs.append(1102.0)
	for i in range(1103,1169):
		xs.append(float(i))
	xs.append(1280.0)
	var ys := PackedFloat32Array([0.0])
	for i in range(79,155):
		ys.append(float(i))
	for i in range(589,666):
		ys.append(float(i))
	ys.append(720.0)
	var art := TABLE_ART.get_image()
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for y in ys:
		for x in xs:
			var pos := Vector2(x,y)
			var depth := 0.0
			for pocket in pockets:
				depth = maxf(depth,Physics.pocket_throat_recess(pos,pocket))
			if depth>0.0:
				var pixel := art.get_pixel(clampi(roundi(x*art.get_width()/1280.0),0,art.get_width()-1),clampi(roundi(y*art.get_height()/720.0),0,art.get_height()-1))
				# Neutral metal/polymer remains at the original height.
				depth *= smoothstep(0.12,0.24,minf(pixel.g,pixel.b)-pixel.r)
			vertices.append(point(pos,-depth))
			normals.append(Vector3.UP)
	for y in range(ys.size()-1):
		for x in range(xs.size()-1):
			var i := y*xs.size()+x
			indices.append_array(PackedInt32Array([i,i+1,i+xs.size(),i+1,i+xs.size()+1,i+xs.size()]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

func _mesh(mesh: Mesh,material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	world.add_child(instance)
	return instance

func _cushion(source: PackedVector2Array,flip_x: bool,flip_y: bool,side: bool) -> void:
	var polygon := PackedVector2Array()
	var top: Array[Vector3] = []
	for p in source:
		var h := lerpf(16.0,8.0,clampf((p.x-141.0)/19.0 if side else (p.y-110.0)/22.0,0.0,1.0))
		var mapped := Vector2(1280.0-p.x if flip_x else p.x,744.0-p.y if flip_y else p.y)
		polygon.append(mapped)
		top.append(point(mapped,h))
	var indices := Geometry2D.triangulate_polygon(polygon)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in indices:
		var sx := (-1.0 if flip_x else 1.0)*8.0/19.0 if side else 0.0
		var sz := (-1.0 if flip_y else 1.0)*8.0/22.0 if not side else 0.0
		st.set_normal(Vector3(sx,1.0,sz).normalized())
		st.add_vertex(top[index])
	for i in range(top.size()):
		var j := (i+1)%top.size()
		var a := top[i]
		var b := top[j]
		var c := point(polygon[i])
		var d := point(polygon[j])
		var normal := Vector3(b.z-a.z,0.0,a.x-b.x).normalized()
		for vertex in [a,b,d,a,d,c]:
			st.set_normal(normal)
			st.add_vertex(vertex)
	_mesh(st.commit(),surface).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _cue_mesh(length_px: float) -> ArrayMesh:
	# Profile derived from the same SVG dimensions including the rubber nub.
	var profile := [Vector2(1.0,2.1),Vector2(2.1,2.5),Vector2(4.3,2.5),Vector2(9,2.5),Vector2(229,4.82),Vector2(384.8,6.47),Vector2(386.15,6.47),Vector2(386.8,5.8),Vector2(386.81,3.85),Vector2(387.95,3.85),Vector2(389.25,2.55)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(profile.size()-1):
		for j in range(24):
			for v in [Vector2i(i,j),Vector2i(i+1,j),Vector2i(i+1,j+1),Vector2i(i,j),Vector2i(i+1,j+1),Vector2i(i,j+1)]:
				var ring: Vector2 = profile[v.x]
				var theta := TAU*float(v.y)/24.0
				var normal := Vector3(cos(theta),0,sin(theta))
				st.set_normal(normal)
				st.set_uv(Vector2(0.5+normal.x*ring.y/17.0*0.97,ring.x/390.0))
				st.add_vertex(Vector3(normal.x*ring.y,ring.x,normal.z*ring.y)*(length_px*S/390.0))
	# End caps: sample well within the artwork so the bumper stays opaque.
	for end in [0,profile.size()-1]:
		var ring: Vector2 = profile[end]
		for j in range(24):
			for k in [-1,j,j+1]:
				var theta := TAU*float(k)/24.0
				var radial := Vector2.ZERO if k==-1 else Vector2(cos(theta),sin(theta))*ring.y
				st.set_normal(Vector3.DOWN if end==0 else Vector3.UP)
				st.set_uv(Vector2(0.5+radial.x/17.0*0.90,ring.x/390.0))
				st.add_vertex(Vector3(radial.x,ring.x,radial.y)*(length_px*S/390.0))
	return st.commit()

func layout(logical_size: Vector2) -> void:
	view.size = Vector2i(maxi(1,roundi(logical_size.x)),maxi(1,roundi(logical_size.y)))
	camera.size = float(view.size.y)*S
	image.position = Vector2(640,360)-Vector2(view.size)*0.5
	view.render_target_update_mode = SubViewport.UPDATE_ONCE

func sync(scene) -> void:
	for i in range(balls.size()):
		var ball = scene.sim.balls[i]
		var mesh := balls[i]
		mesh.visible = ball.active or ball.drop>0.0
		var contact := contacts[i]
		contact.visible = ball.active
		if ball.active:
			var r: float = ball.radius
			contact.position = point(scene.sim.render_position(ball)+Vector2(r*0.19,r*0.27),0.12)
			contact.scale = Vector3(r*1.48*S,1.0,r*1.36*S)
		if not mesh.visible:
			continue
		var p: Vector2 = scene.sim.render_position(ball) if ball.active else ball.pos
		var depth: float = 0.0 if ball.active else ball.drop_depth
		mesh.position = point(p,ball.radius-depth)
		mesh.scale = Vector3.ONE*ball.radius*S
		var material := mesh.material_override as ShaderMaterial
		material.set_shader_parameter("ball_kind",ball.kind)
		material.set_shader_parameter("ball_number",float(ball.number))
		material.set_shader_parameter("pocket_depth",maxf(0.0,depth))
		material.set_shader_parameter("pocket_floor_depth",Physics.POCKET_FLOOR_DEPTH)
		material.set_shader_parameter("axis_x",ball.orientation.x)
		material.set_shader_parameter("axis_y",ball.orientation.y)
		material.set_shader_parameter("axis_z",ball.orientation.z)
	var dir := Vector2.from_angle(scene.angle)
	var tip: Vector2 = scene.sim.balls[0].pos-dir*(Physics.WHITE_RADIUS+(6.0 if scene.stroke_left<=0.0 else 0.0)+scene.power*240.0)
	cue.visible = (not scene.match_mode or scene.referee.phase==0) and not scene.sim.moving() and scene.sim.balls[0].active and not scene.placing and scene.gesture!="white_drag" and not scene.spin_open
	var backwards := Vector3(-dir.x,0,-dir.y)
	var sideways := Vector3(dir.y,0,-dir.x)
	# Orthographic aiming: draw the cue above all ball silhouettes, while
	# keeping the projected tip and shot mechanics exactly unchanged.
	cue.transform = Transform3D(Basis(sideways,backwards,sideways.cross(backwards)),point(tip,Physics.RADIUS*2.0+1.0))
	var cue_material := cue.material_override as ShaderMaterial
	var left_shift: float = scene.side_left_delta-scene.controls_slide*(scene.screen_size.x*0.12+75.0)
	var right_shift: float = scene.side_right_delta+scene.controls_slide*(scene.screen_size.x*0.12+75.0)
	cue_material.set_shader_parameter("power_mask",Vector4(-34.0+left_shift,174.0,18.0+left_shift,576.0))
	cue_material.set_shader_parameter("wheel_mask",Vector4(1260.0+right_shift,151.0,1332.0+right_shift,591.0))
	for mat in [surface,bed_surface]:
		mat.set_shader_parameter("break_wash",scene._break_zone_visible())
		mat.set_shader_parameter("pickup",scene._white_pickup_visible())
		mat.set_shader_parameter("pickup_position",scene.sim.balls[0].pos)
		mat.set_shader_parameter("pickup_radius",Physics.WHITE_RADIUS*5.5)
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
