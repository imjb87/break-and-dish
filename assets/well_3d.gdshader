shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
	float radial=length(local.xz);
	float vertical=clamp(local.y/0.0432+0.5,0.0,1.0);
	float side=smoothstep(0.011,0.041,radial);
	// The floor is dark and the liner catches light only near its lip.
	ALBEDO=mix(vec3(0.011,0.012,0.015),vec3(0.055,0.060,0.067),side*vertical*vertical);
}
