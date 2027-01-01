shader_type spatial;
render_mode cull_disabled;
uniform sampler2D blocks : repeat_enable, filter_linear_mipmap;

uniform sampler2D wall_color : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D wall_normal : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D wall_arm : repeat_enable, filter_linear_mipmap;

void fragment(){
	vec3 base = COLOR.rgb;
	NORMAL_MAP = vec3(.5,.5,1.0);
	NORMAL_MAP_DEPTH = 0.0;
	// Vertex alpha identifies the surface without an extra draw per wall.
	if (COLOR.a > .25 && COLOR.a < .75) {
		vec3 stone = texture(wall_color,UV).rgb;
		vec3 arm = texture(wall_arm,UV).rgb;
		base = stone * mix(vec3(1.0),COLOR.rgb*2.5,.52)*1.28;
		NORMAL_MAP = texture(wall_normal,UV).rgb;
		NORMAL_MAP_DEPTH = 1.1;
		AO = arm.r;
		ROUGHNESS = arm.g;
		METALLIC = arm.b;
	} else if (COLOR.a < .25){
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
