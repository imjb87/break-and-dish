shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D numbers : filter_linear, repeat_disable;
uniform int ball_kind = 0;
uniform float ball_number = 0.0;
uniform float pocket_depth = 0.0;
uniform float pocket_floor_depth = 24.82;
uniform vec3 axis_x = vec3(1.0,0.0,0.0);
uniform vec3 axis_y = vec3(0.0,1.0,0.0);
uniform vec3 axis_z = vec3(0.0,0.0,1.0);
const vec3 IVORY = vec3(0.97,0.94,0.86);
const vec3 RED = vec3(0.56,0.024,0.040);
const vec3 YELLOW = vec3(0.98,0.64,0.018);
const vec3 BLACK = vec3(0.019,0.022,0.026);

varying vec3 sphere_normal;
void vertex(){
	sphere_normal = normalize(vec3(VERTEX.x,VERTEX.z,VERTEX.y));
}
void fragment(){
	vec3 n = normalize(sphere_normal);
	vec3 local = vec3(dot(n,axis_x),dot(n,axis_y),dot(n,axis_z));
	vec3 base = IVORY;
	if(ball_kind == 1){
		float stripe = 1.0-smoothstep(0.60,0.625,abs(local.y));
		base = mix(IVORY,RED,stripe);
	}else if(ball_kind == 2){base=YELLOW;}
	else if(ball_kind == 3){base=BLACK;}
	if(ball_kind != 0){
		// Inlaid numbered discs on opposite faces, with rotation and foreshortening.
		vec2 disc = vec2(local.x*(local.z>=0.0?1.0:-1.0),local.y);
		float r = length(disc);
		// Continuous dark circular inlay, with three rounded inward locator
		// tabs. The numerals are set in warm ivory resin, not overlaid UI text.
		float aa_ring=max(fwidth(r)*0.65,0.012);
		float border = 1.0-smoothstep(0.515-aa_ring,0.515+aa_ring,r);
		base=mix(base,vec3(0.012,0.014,0.016),border);
		float paper = 1.0-smoothstep(0.435-aa_ring,0.435+aa_ring,r);
		for(int i=0;i<3;i++){
			float angle=-1.5707963+float(i)*2.0943951;
			vec2 tab=vec2(cos(angle),sin(angle))*0.439;
			paper*=smoothstep(0.024,0.037,length(disc-tab));
		}
		base=mix(base,IVORY,paper);
		vec2 glyph_uv = disc/1.04+0.5;
		if(glyph_uv.x>=0.0 && glyph_uv.x<=1.0 && glyph_uv.y>=0.0 && glyph_uv.y<=1.0){
			float ink = texture(numbers,vec2((ball_number+glyph_uv.x)/16.0,glyph_uv.y)).a;
			base=mix(base,vec3(0.012),smoothstep(0.12,0.65,ink)*paper);
		}
	}else{
		// Six dark three-lobed training markers, as on the tournament cue ball.
		vec3 a=abs(local);
		vec2 rotor = local.xy;
		if(a.x>=a.y && a.x>=a.z){rotor=local.yz;}
		else if(a.y>=a.x && a.y>=a.z){rotor=local.xz;}
		float rr=length(rotor);
		float theta=atan(rotor.y,rotor.x);
		float edge=0.15+0.06*cos(theta*3.0);
		base=mix(base,vec3(0.025,0.03,0.035),1.0-smoothstep(edge-0.009,edge+0.012,rr));
	}

	// Clear resin has more body contrast toward the silhouette.
	float body=0.44+0.46*smoothstep(0.0,0.93,max(0.0,n.z));
	// The overhead source is occluded by the pocket walls as the sphere
	// descends. Attenuate ambient/body lighting and the fixed reflections
	// together, with no alpha fade or artificial change to the radius.
	float depth_fraction=clamp(pocket_depth/pocket_floor_depth,0.0,2.0);
	float cavity=1.0-0.68*smoothstep(0.0,1.20,depth_fraction);
	float sky=1.0-0.94*smoothstep(0.0,1.30,depth_fraction);
	ALBEDO=base*body*cavity;
	ROUGHNESS=0.145;
	METALLIC=0.0;
	SPECULAR=0.24*sky;
	// Fixed overhead strip reflection; the direct illumination and shadows
	// are calculated by the 3D renderer, rather than painted on the sphere.
	vec3 ray=reflect(vec3(0.0,0.0,-1.0),n);
	vec2 uv1=ray.xy-vec2(-0.43,-0.51);
	vec2 box=max(abs(uv1)-vec2(0.22,0.045),vec2(0.0));
	float light=(1.0-smoothstep(0.01,0.08,length(box)))*smoothstep(0.35,0.65,ray.z);
	float fill=exp(-dot((ray.xy-vec2(0.42,-0.28))*vec2(5.0,14.0),(ray.xy-vec2(0.42,-0.28))*vec2(5.0,14.0)))*max(0.0,ray.z);
	float rim=pow(1.0-max(0.0,n.z),3.0);
	EMISSION=(vec3(0.88,0.86,0.82)*(light*0.65+fill*0.19)+vec3(0.012,0.056,0.063)*rim)*sky;
}
