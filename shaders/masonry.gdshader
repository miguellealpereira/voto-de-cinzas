shader_type spatial;
render_mode cull_disabled;
uniform sampler2D blocks : repeat_enable, filter_linear_mipmap;

void fragment(){
	vec3 base = COLOR.rgb;
	if (COLOR.a < 0.5){
		vec3 mask = texture(blocks, UV).rgb;
		base *= (0.69 + 0.68*mask.r)*(1.0-0.54*mask.b);
		base *= mix(vec3(1.0),vec3(.68,.92,.48),mask.g);
		AO = 1.0-0.45*mask.b;
		ROUGHNESS = .75+.23*mask.b;
	} else {
		ROUGHNESS = 1.0;
	}
	ALBEDO = base;
}
