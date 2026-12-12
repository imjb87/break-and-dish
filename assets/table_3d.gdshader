shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D artwork : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D pickup_art : source_color, filter_linear, repeat_disable;
uniform bool break_wash=false;
uniform bool pickup=false;
uniform vec2 pickup_position=vec2(0.0);
uniform float pickup_radius=75.0;
varying vec2 p;
void vertex(){
	vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	p=w.xz*574.8031496+vec2(640.0,360.0);
}
void fragment(){
	vec4 c=texture(artwork,p/vec2(1280.0,720.0));
	if(c.a<0.5) discard;
	// True openings in the top surface: depth testing, not sprite fading.
	float corners=length(vec2(min(abs(p.x-145.0),abs(p.x-1135.0)),min(abs(p.y-117.0),abs(p.y-627.0))));
	float middles=length(vec2(abs(p.x-640.0),min(abs(p.y-110.0),abs(p.y-634.0))));
	if(corners<24.0 || middles<22.0) discard;
	float cloth=smoothstep(0.10,0.22,min(c.g,c.b)-c.r);
	float grain_value=texture(grain,p/128.0).r-0.5;
	float weave=texture(grain,p/vec2(180.0,42.0)).r-0.5;
	c.rgb+=vec3(grain_value*0.009+weave*0.006)*cloth;
	if(break_wash && p.x>=160.0 && p.x<=400.0 && p.y>=132.0 && p.y<=612.0){
		c.rgb=mix(c.rgb,vec3(0.90,0.97,1.0),0.20);
	}
	if(pickup){
		vec2 uv=(p-pickup_position)/(2.0*pickup_radius)+0.5;
		if(all(greaterThanEqual(uv,vec2(0.0))) && all(lessThanEqual(uv,vec2(1.0)))){
			vec4 mark=texture(pickup_art,uv);
			c.rgb=mix(c.rgb,mark.rgb,mark.a);
		}
	}
	ALBEDO=c.rgb*0.72;
	ROUGHNESS=mix(0.66,0.95,cloth);
	SPECULAR=mix(0.25,0.12,cloth);
}
