shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D artwork : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D pickup_art : source_color, filter_linear, repeat_disable;
uniform bool bed_recess=false;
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
	float pigment=smoothstep(0.10,0.22,min(c.g,c.b)-c.r);
	// The artwork itself is the cloth mask. Neutral rubber/casting pixels
	// never participate, even when the circular arc crosses their footprint.
	vec2 corner_local=vec2(p.x<640.0?p.x-145.0:1135.0-p.x,p.y<372.0?p.y-117.0:627.0-p.y);
	float corner_lip=step(0.0,corner_local.x)*step(0.0,corner_local.y)*(1.0-smoothstep(24.0,30.265492,corners))*step(0.5,pigment);
	float middle_inward=p.y<372.0?p.y-110.0:634.0-p.y;
	float middle_lip=step(0.0,middle_inward)*(1.0-smoothstep(22.0,29.0,middles));
	if(bed_recess){
		// Cloth only, no transparent mask or separate decal. The shallow
		// shadow follows the same smooth ramp as the tessellated bed.
		c.rgb*=1.0-max(0.30*corner_lip,0.23*middle_lip*pigment);
	}
	float inside=step(141.0,p.x)*step(p.x,1139.0)*step(110.0,p.y)*step(p.y,634.0);
	float fine=texture(grain,p/128.0).r-0.5;
	float fibre=texture(grain,(p+vec2(37.0,19.0))/vec2(220.0,46.0)).r-0.5;
	// Worsted cloth has fine, low-contrast directional fibres, not coarse noise.
	float weave=texture(grain,(p+vec2(17.0,9.0))/vec2(43.0,190.0)).r-0.5;
	c.rgb+=vec3((fine*0.022+fibre*0.019+weave*0.012)*pigment*inside);
	// Soft ambient occlusion along the straight cushion noses; smoothly
	// suppress the effect near pocket approaches and on the cushion faces.
	float bed=step(160.0,p.x)*step(p.x,1120.0)*step(132.0,p.y)*step(p.y,612.0);
	float dx=min(p.x-160.0,1120.0-p.x);
	float dy=min(p.y-132.0,612.0-p.y);
	float near_corner=smoothstep(25.0,68.0,min(abs(p.x-160.0),abs(p.x-1120.0))+min(abs(p.y-132.0),abs(p.y-612.0)));
	float near_middle=smoothstep(35.0,65.0,abs(p.x-640.0));
	float occlusion=exp(-max(0.0,dx)/5.0)*0.16*near_corner+exp(-max(0.0,dy)/5.0)*0.16*near_corner*near_middle;
	c.rgb*=1.0-clamp(occlusion,0.0,0.22)*bed*pigment;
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
	c.rgb+=metal*(vec3(streak*0.065+micro*0.016)+vec3(0.10,0.105,0.115)*lobe*soft);
	// Low-sheen HPL: subtle fine stippling, not a decorative ridge.
	float frame=step(84.0,p.x)*step(p.x,1196.0)*step(56.0,p.y)*step(p.y,688.0);
	float rail=(1.0-step(141.0,p.x)*step(p.x,1139.0)*step(110.0,p.y)*step(p.y,634.0))*frame;
	float laminate=rail*(1.0-smoothstep(0.03,0.075,chroma))*smoothstep(0.09,0.13,lum)*(1.0-smoothstep(0.23,0.31,lum));
	c.rgb+=vec3(fine*0.013+fibre*0.006)*laminate;
	// Dark moulded liner: a subtly warm-neutral polymer, separate from
	// the cool metal casting and matte laminate. Fine non-directional grain,
	// with none of the metallic streak or broad specular finish.
	float pocket_dist=min(length(vec2(min(abs(p.x-145.0),abs(p.x-1135.0)),min(abs(p.y-117.0),abs(p.y-627.0)))),length(vec2(abs(p.x-640.0),min(abs(p.y-110.0),abs(p.y-634.0)))));
	float polymer=(1.0-step(44.0,pocket_dist))*smoothstep(0.004,0.012,c.r-c.g)*smoothstep(0.006,0.014,c.b-c.r)*smoothstep(0.10,0.14,lum)*(1.0-smoothstep(0.27,0.32,lum));
	float pebble=texture(grain,p/48.0).r-0.5;
	c.rgb+=vec3(pebble*0.018+fine*0.008)*polymer;

	float cloth=pigment;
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
	// Retain the established teal palette; compensate for the spatial lights.
	ALBEDO=clamp(c.rgb,vec3(0.0),vec3(1.0))*mix(0.77,0.65,cloth);
	ROUGHNESS=mix(mix(0.72,0.94,cloth),0.42,metal);
	METALLIC=metal*0.25;
	SPECULAR=mix(mix(0.18,0.09,cloth),0.40,metal);
}
