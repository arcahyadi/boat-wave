shader_type canvas_item;
render_mode unshaded;
uniform float amount=1.;
uniform float portrait=0.;
void fragment(){
	float side = pow(1.0-smoothstep(.0,.59,UV.x),1.25);
	float top = (1.0-smoothstep(0.,.53,UV.y))*.76;
	float low = smoothstep(.49,1.,UV.y);
	float a = mix(side*.88+low*.38,top+low*.78,portrait);
	float vignette = .24*smoothstep(.27,.73,length(UV-.5));
	COLOR = vec4(.018,.089,.123,clamp((a+vignette)*amount,.0,.965));
}
