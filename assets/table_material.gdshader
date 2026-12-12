shader_type canvas_item;
render_mode unshaded;
uniform sampler2D grain : repeat_enable, filter_linear;
void fragment(){
	vec4 c=texture(TEXTURE,UV);
	vec2 p=UV*vec2(1280.0,720.0);
	// Continuous pigment mask from original table artwork: no rectangular texture seams.
	float pigment=smoothstep(0.10,0.22,min(c.g,c.b)-c.r);
	float inside=step(141.0,p.x)*step(p.x,1139.0)*step(113.0,p.y)*step(p.y,631.0);
	float fine=texture(grain,p/91.0).r-0.5;
	float fibre=texture(grain,(p+vec2(37.0,19.0))/vec2(136.0,68.0)).r-0.5;
	float noise=(fine*0.065+fibre*0.025)*pigment*inside;
	c.rgb+=vec3(noise);
	COLOR=c;
}