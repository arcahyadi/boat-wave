shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec3 hue : source_color;
varying float brightness;
void vertex() {
	brightness = 1.-smoothstep(-43.,43.,VERTEX.y);
}
void fragment() {
	float rim = clamp(abs(dot(VIEW,NORMAL)),0.,1.);
	ALBEDO = hue;
	ALPHA = .18 * brightness * smoothstep(.0,.36,rim);
}
