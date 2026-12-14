shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D noise_map : repeat_enable, filter_linear_mipmap;
uniform float age = 0.;
uniform float light_level = 1.;
varying float opacity;
varying vec2 direction;

void vertex(){
	// Emit a short exhalation, then spread the cloud under wind and gravity.
	float t = max(0.,age-.28*VERTEX.y);
	float spread = .67+.32*VERTEX.x;
	vec3 center = vec3(VERTEX.x*t*spread+t*.83,t*(9.-6.2*t-1.1*VERTEX.y),VERTEX.z*t*spread);
	vec4 eye = MODELVIEW_MATRIX*vec4(center,1.);
	eye.xy += (UV-.5)*(.24+t*1.28);
	POSITION = PROJECTION_MATRIX*eye;
	opacity = smoothstep(.0,.075,t)*(1.-smoothstep(.19,.73,t))*.28;
	direction = VERTEX.xz;
}

void fragment(){
	float billow = texture(noise_map,direction+UV*.53).b;
	float mask = 1.-smoothstep(.04,.50,length(UV-.5)+.24*(billow-.5));
	ALBEDO = vec3(.71,.88,.96)*light_level;
	ALPHA = opacity*mask*(.35+.97*billow);
}
