shader_type canvas_item;
render_mode unshaded;
uniform sampler2D numbers : filter_linear, repeat_disable;
uniform int ball_kind = 0;
uniform float ball_number = 0.0;
uniform vec3 axis_x = vec3(1.0,0.0,0.0);
uniform vec3 axis_y = vec3(0.0,1.0,0.0);
uniform vec3 axis_z = vec3(0.0,0.0,1.0);
// Original rendered materials, based on Pro15 photographs under diffuse lighting.
const vec3 IVORY = vec3(0.96,0.91,0.79);
const vec3 RED = vec3(0.53,0.034,0.087);
const vec3 YELLOW = vec3(1.0,0.66,0.015);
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
		float stripe = 1.0-smoothstep(0.56,0.59,abs(local.y));
		base = mix(IVORY,RED,stripe);
	}else if(ball_kind == 2){base=YELLOW;}
	else if(ball_kind == 3){base=BLACK;}
	if(ball_kind != 0){
		// Inlaid numbered discs on opposite faces, with rotation and foreshortening.
		vec2 disc = vec2(local.x*(local.z>=0.0?1.0:-1.0),local.y);
		float r = length(disc);
		float border = 1.0-smoothstep(0.395,0.425,r);
		base=mix(base,vec3(0.025),border);
		float paper = 1.0-smoothstep(0.315,0.34,r);
		base=mix(base,IVORY,paper);
		vec2 glyph_uv = disc/0.58+0.5;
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
		float edge=0.115+0.035*cos(theta*3.0);
		base=mix(base,vec3(0.025,0.03,0.035),1.0-smoothstep(edge-0.009,edge+0.012,rr));
	}
	vec3 light=normalize(vec3(-0.36,-0.48,0.80));
	float diffuse=0.60+0.40*max(0.0,dot(n,light));
	float rim=pow(max(0.0,n.z),0.26);
	vec3 color=base*diffuse*(0.53+0.47*rim);
	float spec=pow(max(0.0,dot(n,normalize(vec3(-0.40,-0.46,0.79)))),55.0);
	float spec2=pow(max(0.0,dot(n,normalize(vec3(0.39,-0.42,0.82)))),120.0);
	color+=vec3(1.0,0.98,0.94)*(0.72*spec+0.30*spec2);
	float alpha=(1.0-smoothstep(0.91,1.0,d))*tint.a;
	COLOR=vec4(color,alpha);
}