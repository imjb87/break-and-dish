shader_type canvas_item;
render_mode unshaded;
uniform sampler2D grain : repeat_enable, filter_linear;
void fragment(){
	vec4 c=texture(TEXTURE,UV);
	vec2 p=UV*vec2(1280.0,720.0);
	float pigment=smoothstep(0.10,0.22,min(c.g,c.b)-c.r);
	float inside=step(141.0,p.x)*step(p.x,1139.0)*step(110.0,p.y)*step(p.y,634.0);
	float fine=texture(grain,p/91.0).r-0.5;
	float fibre=texture(grain,(p+vec2(37.0,19.0))/vec2(136.0,68.0)).r-0.5;
	c.rgb+=vec3((fine*0.065+fibre*0.025)*pigment*inside);
	// The satin metal is a separate surface: restrict the finish to the
	// neutral, light-coloured casting pixels, never the cloth or pocket liner.
	vec2 q=vec2(min(abs(p.x-145.0),abs(p.x-1135.0)),min(abs(p.y-117.0),abs(p.y-627.0)));
	float lum=dot(c.rgb,vec3(0.2126,0.7152,0.0722));
	float chroma=max(max(c.r,c.g),c.b)-min(min(c.r,c.g),c.b);
	float metal=smoothstep(0.26,0.43,lum)*(1.0-smoothstep(0.045,0.10,chroma))*(1.0-step(62.0,max(q.x,q.y)));
	// Mirror the grain orientation with each casting, following the diagonal
	// from the outer corner toward the pocket. Broad reflection plus micrograin.
	vec2 local=vec2(p.x<640.0?p.x-145.0:1135.0-p.x,p.y<372.0?p.y-117.0:627.0-p.y);
	float u=(local.x-local.y)*0.70710678;
	float v=(local.x+local.y)*0.70710678;
	float streak=texture(grain,vec2(u/57.0,v/8.0)).r-0.5;
	float micro=texture(grain,local/31.0).r-0.5;
	float lobe=exp(-pow((v+35.0)/14.0,2.0));
	float soft=exp(-pow((u-8.0)/29.0,2.0));
	c.rgb+=metal*(vec3(streak*0.11+micro*0.028)+vec3(0.10,0.105,0.115)*lobe*soft);
	// Low-sheen HPL: subtle fine stippling, not a decorative ridge.
	float frame=step(84.0,p.x)*step(p.x,1196.0)*step(56.0,p.y)*step(p.y,688.0);
	float rail=(1.0-step(141.0,p.x)*step(p.x,1139.0)*step(110.0,p.y)*step(p.y,634.0))*frame;
	float laminate=rail*(1.0-smoothstep(0.03,0.075,chroma))*smoothstep(0.09,0.13,lum)*(1.0-smoothstep(0.23,0.31,lum));
	c.rgb+=vec3(fine*0.022+fibre*0.009)*laminate;
	// Dark moulded liner: a subtly warm-neutral polymer, separate from
	// the cool metal casting and matte laminate. Fine non-directional grain,
	// with none of the metallic streak or broad specular finish.
	float pocket_dist=min(length(vec2(min(abs(p.x-145.0),abs(p.x-1135.0)),min(abs(p.y-117.0),abs(p.y-627.0)))),length(vec2(abs(p.x-640.0),min(abs(p.y-110.0),abs(p.y-634.0)))));
	float polymer=(1.0-step(44.0,pocket_dist))*smoothstep(0.004,0.012,c.r-c.g)*smoothstep(0.006,0.014,c.b-c.r)*smoothstep(0.10,0.14,lum)*(1.0-smoothstep(0.27,0.32,lum));
	float pebble=texture(grain,p/48.0).r-0.5;
	c.rgb+=vec3(pebble*0.029+fine*0.008)*polymer;
	COLOR=vec4(clamp(c.rgb,vec3(0.0),vec3(1.0)),c.a);
}