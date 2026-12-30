shader_type canvas_item;

uniform float radius = 18.0;
uniform vec2 rect_size = vec2(400.0, 225.0);

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	vec2 q = abs(UV * rect_size - rect_size * 0.5) - (rect_size * 0.5 - vec2(radius));
	float d = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - radius;
	float mask = 1.0 - smoothstep(-0.9, 0.9, d);
	COLOR = vec4(base.rgb, base.a * mask);
}
