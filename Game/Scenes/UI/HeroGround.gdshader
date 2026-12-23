shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

float falloff(vec2 p, vec2 scale) {
 vec2 q = p / scale;
 return exp(-dot(q, q));
}

void fragment() {
 vec2 p = (UV - vec2(0.5)) * 1.52;
 vec2 foot = vec2(abs(p.x) - 0.108, p.y - 0.042);
 float contact = falloff(foot, vec2(0.074, 0.137));
 float shadow = 0.52 * falloff(p, vec2(0.29, 0.21)) + 0.64 * contact;
 float radius = length(p);
 float edge = max(fwidth(radius), 0.0005);
 float line_distance = min(abs(radius - 0.316), abs(radius - 0.338));
 float ring = (1.0 - smoothstep(0.0005, 0.0009 + edge, line_distance)) * min(1.0, 0.0027 / edge);
 float angle = atan(p.y, p.x);
 float marks = smoothstep(0.91, 0.985, cos(32.0 * angle)) * (1.0 - smoothstep(0.006, 0.008 + edge, abs(radius - 0.327)));
 float brass = clamp(0.56 * ring + 0.38 * marks, 0.0, 0.55);
 ALBEDO = mix(vec3(0.035, 0.032, 0.045), vec3(0.93, 0.693, 0.363), brass / max(0.001, shadow + brass));
 ALPHA = clamp(shadow + brass, 0.0, 0.97);
}
