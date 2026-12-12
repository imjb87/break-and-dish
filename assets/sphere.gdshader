shader_type canvas_item;
render_mode unshaded;
uniform sampler2D numbers : filter_linear, repeat_disable;
uniform int ball_kind = 0;
uniform float ball_number = 0.0;
uniform vec3 pocket_clip = vec3(0.0,0.0,-1.0);
uniform vec4 corner_throat = vec4(0.0);
// In ball radii: height of the slate plane relative to the sphere centre.
uniform float pocket_slate_plane = 2.0;
// Only an entering or legitimately rebounding ball can project over the mouth.
uniform vec2 pocket_mouth = vec2(0.0);
uniform float pocket_mouth_width = 0.0;
uniform bool pocket_allow_mouth = false;
// Screen-space half plane of the opaque slate lip; disabled by default.
uniform vec3 chute_clip = vec3(0.0,0.0,2.0);
uniform vec3 axis_x = vec3(1.0,0.0,0.0);
uniform vec3 axis_y = vec3(0.0,1.0,0.0);
uniform vec3 axis_z = vec3(0.0,0.0,1.0);
// Original rendered materials, based on Pro15 photographs under diffuse lighting.
const vec3 IVORY = vec3(0.97,0.94,0.86);
const vec3 RED = vec3(0.62,0.035,0.052);
const vec3 YELLOW = vec3(0.98,0.72,0.035);
const vec3 BLACK = vec3(0.019,0.022,0.026);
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
		// Continuous dark circular inlay, with three rounded inward locator
		// tabs. The numerals are set in warm ivory resin, not overlaid UI text.
		float border = 1.0-smoothstep(0.414,0.431,r);
		base=mix(base,vec3(0.012,0.014,0.016),border);
		float paper = 1.0-smoothstep(0.332,0.347,r);
		for(int i=0;i<3;i++){
			float angle=-1.5707963+float(i)*2.0943951;
			vec2 tab=vec2(cos(angle),sin(angle))*0.343;
			paper*=smoothstep(0.036,0.050,length(disc-tab));
		}
		base=mix(base,IVORY,paper);
		vec2 glyph_uv = disc/0.78+0.5;
		if(glyph_uv.x>=0.0 && glyph_uv.x<=1.0 && glyph_uv.y>=0.0 && glyph_uv.y<=1.0){
			float ink = texture(numbers,vec2((ball_number+glyph_uv.x)/16.0,glyph_uv.y)).a;
			base=mix(base,vec3(0.012),ink*paper);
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
	// Polished phenolic resin: diffuse body colour and a neutral dielectric
	// reflection layer. All markings rotate with the body; lights do not.
	vec3 light=normalize(vec3(-0.32,-0.42,0.85));
	float ndl=max(0.0,dot(n,light));
	float nz=max(0.0,n.z);
	float fresnel=0.04+0.30*pow(1.0-nz,5.0);
	float diffuse=0.48+0.19*nz+0.40*ndl;
	vec3 color=base*diffuse;
	vec3 ray=reflect(vec3(0.0,0.0,-1.0),n);
	// Broad cloth bounce and a restrained cool rim, especially on black resin.
	float bounce=smoothstep(0.22,0.95,length(q))*(0.35+0.65*smoothstep(-0.3,0.9,q.y));
	vec3 environment=mix(vec3(0.16,0.19,0.20),vec3(0.065,0.34,0.39),bounce);
	color=mix(color,environment,fresnel);
	color+=vec3(0.008,0.025,0.030)*bounce*(0.65+0.35*dot(base,vec3(0.33)));
	// Softbox reflections are evaluated on the reflected ray. A broad low
	// intensity halo surrounds a bright, rounded rectangular light source.
	vec2 uv1=ray.xy-vec2(-0.32,-0.42);
	vec2 rect1=max(abs(uv1)-vec2(0.20,0.055),vec2(0.0));
	float box1=(1.0-smoothstep(0.015,0.075,length(rect1)))*smoothstep(0.38,0.68,ray.z);
	float halo=exp(-dot(uv1*vec2(2.4,5.0),uv1*vec2(2.4,5.0)))*max(0.0,ray.z);
	vec2 uv2=ray.xy-vec2(0.46,-0.30);
	vec2 rect2=max(abs(uv2)-vec2(0.12,0.032),vec2(0.0));
	float box2=(1.0-smoothstep(0.012,0.058,length(rect2)))*smoothstep(0.35,0.65,ray.z);
	color=mix(color,vec3(1.0,0.985,0.955),clamp(box1*0.84+halo*0.15+box2*0.36,0.0,0.96));
	float aa=max(fwidth(d),0.012)*0.65;
	float alpha=(1.0-smoothstep(1.0-aa,1.0+aa,d))*tint.a;
	if(pocket_clip.z>0.0){
		vec2 p=q+pocket_clip.xy;
		float edge=length(p);
		float aperture=1.0-smoothstep(pocket_clip.z-0.015,pocket_clip.z+0.015,edge);
		// The opening is a solid mask, not a depth-weighted opacity blend.
		// During entry/rejection only, permit the part of the sphere above
		// the slate through the inward-facing mouth corridor.
		float above= smoothstep(pocket_slate_plane-0.015,pocket_slate_plane+0.015,n.z);
		float mouth=0.0;
		// Recessed slate is solid; only reveal the part of the sphere above it.
		if(corner_throat.x>0.0){
			float shape=length(p-pocket_mouth*corner_throat.z);
			float recess=corner_throat.w*(1.0-smoothstep(corner_throat.y,corner_throat.x,shape));
			float recessed_surface=(1.0-smoothstep(corner_throat.x-0.015,corner_throat.x+0.015,shape))*smoothstep(pocket_slate_plane-recess-0.015,pocket_slate_plane-recess+0.015,n.z);
			float front=corner_throat.z>0.0?step(0.0,dot(p,pocket_mouth)):1.0;
			aperture=max(aperture,recessed_surface*front);
		}
		if(pocket_allow_mouth){
			float lateral=abs(dot(p,vec2(-pocket_mouth.y,pocket_mouth.x)));
			mouth=step(0.0,dot(p,pocket_mouth))*(1.0-smoothstep(pocket_mouth_width-0.015,pocket_mouth_width+0.015,lateral))*above;
		}
		alpha*=max(aperture,mouth);
	}
	alpha *= 1.0-smoothstep(chute_clip.z-0.025,chute_clip.z+0.025,dot(q,chute_clip.xy));
	COLOR=vec4(color*tint.rgb,alpha);
}