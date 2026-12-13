shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float lights = 0.0;
varying vec3 model_p;
varying vec3 model_n;
void vertex(){
	model_p = VERTEX;
	model_n = NORMAL;
}
void fragment(){
	vec3 n = abs(model_n);
	vec2 uv = n.y>.7 ? model_p.xz : (n.x>n.z ? model_p.zy : model_p.xy);
	float brush = texture(grain, uv*vec2(.67,3.1)).b;
	float wear = texture(grain, uv*.6).b;
	float pigment = floor(brush*5.)*.027+wear*.14;
	vec3 base = pow(COLOR.rgb, vec3(2.18));
	ALBEDO = base * (.82 + pigment);
	ROUGHNESS = .76;
	if(COLOR.a<.15){
		EMISSION = base*(.32+2.8*lights);
	} else if(COLOR.a<.45){
		ALBEDO += vec3(.06,.095,.12)*pow(1.-abs(dot(NORMAL,VIEW)),2.);
		ROUGHNESS = .17;
		METALLIC = .23;
	}
}
