shader_type canvas_item;
// Godot 4: COLOR in fragment() already equals texture(TEXTURE, UV) * modulate.
// Multiplying by texture(TEXTURE, UV) again squares every channel and darkens the art.
uniform float saturation = 1.0;
uniform bool phone_window = false;
varying vec2 local_pos;

void vertex() {
 local_pos = VERTEX;
}

void fragment() {
 // KEEP_ASPECT_COVERED 裁过的 UV 不再覆盖整幅插画。手机圆角按窗口坐标计算。
 vec2 dimensions = phone_window ? vec2(166.0, 129.0) : vec2(796.0, 454.0);
 vec2 pos = phone_window ? local_pos : UV * dimensions;
 float radius = phone_window ? 15.0 : 58.0;
 vec2 q = abs(pos - dimensions * 0.5) - (dimensions * 0.5 - radius);
 float distance_to_edge = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - radius;
 float gray = dot(COLOR.rgb, vec3(0.299, 0.587, 0.114));
 COLOR.rgb = mix(vec3(gray), COLOR.rgb, saturation);
 COLOR.a *= 1.0 - smoothstep(-1.0, 1.0, distance_to_edge);
}
