shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float lights = 0.;
uniform float wetness : hint_range(0.,1.);
uniform float ambient_level = 1.;
varying vec3 model_p;
varying vec3 model_n;

void vertex() {
	model_p = VERTEX;
	model_n = NORMAL;
}

void fragment() {
	vec3 n = abs(model_n);
	vec2 uv = n.y>.67 ? model_p.xz : (n.x>n.z ? model_p.zy : model_p.xy);
	vec4 stain = texture(grain,uv*.57);
	vec3 base = pow(COLOR.rgb,vec3(2.18));
	// Vertex alpha encodes the finish. It never writes ALPHA, so solid
	// fittings and decking stay in the opaque pass even in a downpour.
	float metal = float(COLOR.a>=.2 && COLOR.a<.45);
	float wood = float(COLOR.a>=.48 && COLOR.a<.73);
	float varnish = float(COLOR.a>=.73 && COLOR.a<.90);
	float exposure = .43+.57*max(model_n.y,0.);
	float wet = wetness*exposure*smoothstep(.04,.69,stain.b+.32*wetness);
	float pigment = .87+stain.b*.20;
	vec2 bump = stain.rg-.5;
	if (wood>.5) {
		vec2 plank = COLOR.a<.6 ? uv.yx : uv;
		vec2 warp = texture(grain,plank*vec2(.42,1.22)).rg-.5;
		vec2 rings = plank*vec2(.52,5.7)+warp*.14;
		vec4 fibre = texture(grain,rings);
		float grain_line = texture(grain,rings*vec2(1.5,3.1)).b;
		pigment *= .54+.55*fibre.b+.35*grain_line;
		bump = fibre.rg-.5;
	}
	float edge = pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),4.);
	float sheen = max(metal,max(wood*.57,varnish*.48));
	float varnished = clamp(sheen+wet*.63,0.,1.);
	vec3 direction = normalize(mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL));
	vec3 sky = mix(vec3(.026,.04,.053),vec3(.47,.66,.79),smoothstep(-.31,.45,direction.y));
	float reflectivity = mix(.012,.079,varnished)+edge*(.14+.28*wet);
	vec3 rough = mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*vec3(bump.x,0.,bump.y);
	NORMAL = normalize(NORMAL+rough*(.062-.034*metal));
	ALBEDO = base*pigment*(1.-.30*wet);
	ROUGHNESS = clamp(.79-.54*varnished+(stain.b-.5)*.21,.15,.90);
	METALLIC = metal*.68;
	SPECULAR = .43+.24*wet;
	EMISSION = sky*ambient_level*reflectivity*varnished*mix(vec3(1.),base*1.65,metal);
	if(COLOR.a<.15) {
		EMISSION = base*(.36+2.48*lights);
	} else if (lights>.01) {
		// Warm bounce from the bridge lights on the nearby varnish.
		EMISSION += base*vec3(.18,.060,.012)*lights*wood*(1.-ambient_level);
	}
}
