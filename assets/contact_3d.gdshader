shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
varying vec2 p;
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz*574.8031496+vec2(640.0,360.0);
}
void fragment(){
	if(p.x<160.0 || p.x>1120.0 || p.y<132.0 || p.y>612.0) discard;
	vec2 q=UV*2.0-1.0;
	float d=length(q);
	float soft=exp(-d*d*4.0)*(1.0-smoothstep(0.76,1.0,d));
	ALBEDO=vec3(0.025,0.055,0.065);
	ALPHA=soft*0.40;
}
