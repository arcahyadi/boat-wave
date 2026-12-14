shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform sampler2D sheet : source_color, filter_linear_mipmap;
uniform float backlight;
void fragment() {
	vec3 ink = texture(sheet,UV).rgb;
	float rim = 1.-smoothstep(.36,.49,length(UV2-.5));
	ALBEDO = ink * (.5+.5*rim);
	float glass = smoothstep(-.48,.8,(INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.)).y);
	EMISSION = ink*(.23+.91*backlight)+vec3(.045,.067,.077)*glass*(1.-backlight*.83);
	ROUGHNESS = .22;
	SPECULAR = .33;
}
