shader_type canvas_item;
render_mode unshaded;
uniform sampler2D numbers : filter_linear, repeat_disable;
uniform int ball_kind = 0;
uniform float ball_number = 0.0;
uniform vec3 pocket_clip = vec3(0.0,0.0,-1.0);
uniform float pocket_occlusion = 0.0;
uniform vec3 axis_x = vec3(1.0,0.0,0.0);
uniform vec3 axis_y = vec3(0.0,1.0,0.0);
uniform vec3 axis_z = vec3(0.0,0.0,1.0);
// Original rendered materials, based on Pro15 photographs under diffuse lighting.
const vec3 IVORY = vec3(0.99,0.96,0.87);
const vec3 RED = vec3(0.57,0.035,0.06);
const vec3 YELLOW = vec3(1.0,0.70,0.012);
const vec3 BLACK = vec3(0.035,0.043,0.052);
varying vec4 tint;
void vertex(){ tint = COLOR; }
void fragment(){
	vec2 q = UV*2.0-1.0;
	float d = dot(q,q);
	vec3 n = vec3(q,sqrt(max(0.0,1.0-d)));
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
		float ring_radius = 0.46+0.012*cos(atan(disc.y,disc.x)*8.0);
		float border = 1.0-smoothstep(ring_radius-0.014,ring_radius+0.014,r);
		base=mix(base,vec3(0.025),border);
		float paper = 1.0-smoothstep(0.35,0.367,r);
		base=mix(base,IVORY,paper);
		vec2 glyph_uv = disc/0.69+0.5;
		if(glyph_uv.x>=0.0 && glyph_uv.x<=1.0 && glyph_uv.y>=0.0 && glyph_uv.y<=1.0){
			float ink = texture(numbers,vec2((ball_number+glyph_uv.x)/16.0,glyph_uv.y)).a;
			base=mix(base,vec3(0.02),ink*paper);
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
	vec3 light=normalize(vec3(-0.36,-0.48,0.80));
	float diffuse=0.75+0.25*max(0.0,dot(n,light));
	float rim=pow(max(0.0,n.z),0.26);
	vec3 color=base*diffuse*(0.58+0.42*rim);
	// Cloth-coloured bounce light on the lower hemisphere.
	color+=vec3(0.0,0.105,0.12)*smoothstep(0.20,0.98,q.y)*(1.0-0.42*rim);
	float spec=pow(max(0.0,dot(n,normalize(vec3(-0.40,-0.46,0.79)))),55.0);
	float spec2=pow(max(0.0,dot(n,normalize(vec3(0.39,-0.42,0.82)))),120.0);
	float strip1 = exp(-pow((q.x+0.29)/0.13,2.0)-pow((q.y+0.56)/0.055,2.0));
	float strip2 = exp(-pow((q.x+0.09)/0.18,2.0)-pow((q.y+0.43)/0.045,2.0));
	color+=vec3(1.0,0.98,0.94)*(0.52*spec+0.16*spec2+0.44*strip1+0.30*strip2);
	float alpha=(1.0-smoothstep(0.91,1.0,d))*tint.a;
	if(pocket_clip.z>0.0){
		float edge=length(q+pocket_clip.xy);
		float visible=1.0-smoothstep(pocket_clip.z-0.035,pocket_clip.z+0.035,edge);
		alpha*=mix(1.0,visible,pocket_occlusion);
	}
	COLOR=vec4(color*tint.rgb,alpha);
}