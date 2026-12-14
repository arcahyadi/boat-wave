shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float elapsed;
uniform float heavy;
uniform float light_level;
uniform float speed;
uniform float deck_scale;
varying float fade;

void vertex() {
	float t = fract(COLOR.r + elapsed*(1.25 + COLOR.g*.48));
	float side = 2.*step(.5,COLOR.b)-1.;
	float power = clamp(speed*(.65+COLOR.g*.35)+heavy*.98,0.,1.45);
	vec3 start = vec3(side*.76,.08,-2.28+COLOR.g*.98);
	vec3 velocity = vec3(side*(1.12+COLOR.g)*power, (1.65+fract(COLOR.b*2.)*1.96)*power, speed*6.);
	vec3 pos = (start + velocity*t - vec3(0.,4.9*t*t,0.))*deck_scale;
	float radius = (.012+.046*COLOR.g+.105*t)*power;
	vec3 eye = (MODELVIEW_MATRIX*vec4(pos,1.)).xyz+vec3((UV-.5)*radius*2.,0.);
	POSITION = PROJECTION_MATRIX*vec4(eye,1.);
	fade = smoothstep(.0,.18,t)*(1.-smoothstep(.44,.94,t))*power;
}

void fragment() {
	float a = 1.-smoothstep(.03,.49,distance(UV,vec2(.5)));
	ALBEDO = vec3(.83,.95,.97)*light_level;
	ALPHA = fade*a;
}
