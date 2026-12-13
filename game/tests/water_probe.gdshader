shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, world_vertex_coords;
#include "res://sea/gerstner.gdshaderinc"

varying float height;
void vertex() {
	vec3 n;
	float compression;
	VERTEX = ocean_at(VERTEX.xz, n, compression);
	height = VERTEX.y;
}
void fragment() {
	// Coarse metres in red and fractional metres in green. Keep away from the
	// sRGB toe. The test decodes the captured backbuffer, including dithering.
	float h = clamp(height+15.,0.,30.);
	ALBEDO = .1 + .8*vec3(floor(h)/30.,fract(h),.5);
}
