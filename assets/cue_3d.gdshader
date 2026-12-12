shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D cue_art : source_color, filter_linear_mipmap, repeat_disable;
void fragment(){
	vec4 c=texture(cue_art,UV);
	ALBEDO=c.rgb*0.86;
	float brass=step(4.3/390.0,UV.y)*(1.0-step(9.0/390.0,UV.y));
	float rubber=step(384.8/390.0,UV.y);
	ROUGHNESS=mix(0.38,0.23,brass);
	ROUGHNESS=mix(ROUGHNESS,0.88,rubber);
	METALLIC=brass*0.55;
	SPECULAR=0.3;
}
