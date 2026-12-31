shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, fog_disabled, shadows_disabled;
uniform sampler2D field : repeat_enable, filter_linear_mipmap;
uniform float dawn;
varying vec3 ray;

void vertex(){
	ray = mat3(MODEL_MATRIX) * VERTEX;
}

void fragment(){
	vec3 d = normalize(ray);
	vec2 uv = d.xz / (max(d.y,0.0)+0.18);
	vec2 drift = vec2(0.005,-0.0016)*TIME;
	float flow = texture(field,uv*0.27 + drift).r;
	float wisp = texture(field,uv*0.71+drift*1.72+flow*0.11).r;
	float fog = smoothstep(0.4,0.72,flow*0.68+wisp*0.32);
	float disk = distance(d,normalize(vec3(0.23,0.32,-1.0)));
	ALBEDO = mix(vec3(0.075,0.13,0.19),vec3(0.98,0.72,0.56),dawn);
	ALPHA = 0.52*fog*smoothstep(0.02,0.2,d.y)*smoothstep(0.1,0.23,disk);
}
