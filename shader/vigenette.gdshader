shader_type canvas_item;

uniform float strength = 0.55;
uniform float inner = 0.35; 
uniform float outer = 0.85;

void fragment() 
{
	float d = length(SCREEN_UV - vec2(0.5));
	float v = smoothstep(inner, outer, d);
	COLOR = vec4(0.0, 0.0, 0.0, v * strength);
}