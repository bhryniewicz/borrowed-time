// Tło ekranu „kurs udziałów”: dwie ilustracje autora bez przemalowania – tylko przyciemnione i lekko zabarwione. Im
// wyższy kurs (`climb` 0…1), tym więcej drugiej (biuro → sala zwycięstwa); kadr jedzie w górę wolniej niż arkusze.
shader_type canvas_item;

uniform sampler2D high_tex : filter_linear, repeat_disable;
uniform float climb : hint_range(0.0, 1.0) = 0.0;
uniform float light = 0.9;
uniform float zoom = 0.84;
uniform vec4 tint : source_color = vec4(0.106, 0.102, 0.114, 1.0);
uniform float tint_k = 0.12;

void fragment() {
	vec2 uv = UV * zoom + vec2(climb, 1.0 - climb) * (1.0 - zoom);
	vec3 col = mix(texture(TEXTURE, uv).rgb, texture(high_tex, uv).rgb, smoothstep(0.35, 0.85, climb));
	COLOR = vec4(mix(col, tint.rgb, tint_k) * light, 1.0);
}
