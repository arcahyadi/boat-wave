shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;

uniform float elapsed;
uniform float density;
uniform float brightness;
uniform float cabin;
uniform vec3 translation;
varying float opacity;

void vertex() {
	// A box of drop trajectories follows the camera, keeping rain in world axes.
	vec3 camera = CAMERA_POSITION_WORLD + translation;
	vec3 ext = vec3(44.,25.,44.);
	vec3 velocity = vec3(1.9+density*2.6,-18.,1.6);
	vec3 wrapped = mod(VERTEX + velocity*elapsed-camera + ext*.5,ext)-ext*.5;
	float h = UV.y;
	vec3 across = INV_VIEW_MATRIX[0].xyz;
	vec3 v = wrapped + velocity*(.009+.012*COLOR.g)*h + (UV.x-.5)*across*.011;
	float distance_fade = smoothstep(1.2,3.6,length(v))*(1.-smoothstep(15.,22.,length(v)));
	opacity = step(COLOR.r,density)*(.10+.30*COLOR.b)*density*distance_fade;
	opacity *= 1.-smoothstep(9.5,12.5,abs(wrapped.y));
	opacity *= 1.-.43*cabin;
	vec3 wp = v + CAMERA_POSITION_WORLD;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(wp,1.);
}

void fragment() {
	ALBEDO = vec3(.59,.78,.86)*brightness;
	ALPHA = opacity*(1.-abs(UV.y-.5)*1.9);
}
