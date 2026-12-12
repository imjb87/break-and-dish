shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec2 outlet_direction=vec2(0.0,1.0);
uniform float floor_depth_m=0.04318;
uniform float outlet_offset_m=0.013;
uniform float outlet_radius_m=0.026;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
	float radial=length(local.xz);
	float vertical=clamp(local.y/floor_depth_m+0.5,0.0,1.0);
	// The return channel begins at the inward end of the liner floor.
	// Cut an open-ended circular slot there, rather than rendering a
	// solid cap through the ball as it falls into the chute.
	vec2 offset=local.xz-outlet_direction*outlet_offset_m;
	float along=dot(offset,outlet_direction);
	vec2 across=offset-outlet_direction*max(0.0,along);
	if(local.y<=-floor_depth_m*0.5+0.00005 && length(across)<outlet_radius_m) discard;
	float side=smoothstep(0.011,0.041,radial);
	// The floor is dark and the liner catches light only near its lip.
	ALBEDO=mix(vec3(0.011,0.012,0.015),vec3(0.055,0.060,0.067),side*vertical*vertical);
}
