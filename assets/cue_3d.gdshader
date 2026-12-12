shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D cue_art : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 power_mask=vec4(0.0);
uniform vec4 wheel_mask=vec4(0.0);
varying vec2 table_position;
void vertex(){
	table_position=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz*574.8031496+vec2(640.0,360.0);
}
bool in_mask(vec2 p,vec4 r){
	return p.x>=r.x && p.x<=r.z && p.y>=r.y && p.y<=r.w;
}
void fragment(){
	// Controls are translucent textures, so explicitly occlude the
	// playing cue where they are drawn. Track the animated control bounds.
	if(in_mask(table_position,power_mask)||in_mask(table_position,wheel_mask)) discard;
	vec4 c=texture(cue_art,UV);
	ALBEDO=c.rgb*0.98;
	float brass=step(4.3/390.0,UV.y)*(1.0-step(9.0/390.0,UV.y));
	float rubber=step(384.8/390.0,UV.y);
	ROUGHNESS=mix(0.38,0.23,brass);
	ROUGHNESS=mix(ROUGHNESS,0.88,rubber);
	METALLIC=brass*0.55;
	SPECULAR=0.3;
}
