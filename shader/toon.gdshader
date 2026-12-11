shader_type spatial;
render_mode unshaded;

uniform bool use_shadows = true;
uniform bool use_specular_highlight = true;
uniform bool use_rim_light = true;
uniform bool use_rim_light_2 = true;

uniform sampler2D body_texture : source_color, filter_linear_mipmap;
uniform sampler2D shadow_mask_texture : hint_default_black, filter_linear_mipmap;
uniform sampler2D specular_mask_texture : hint_default_white, filter_linear_mipmap;
uniform sampler2D rim_mask_texture : hint_default_white, filter_linear_mipmap;

uniform vec3 light_direction = vec3(-0.14, 0.42, 0.897);

uniform vec4 shadow_tint_color : source_color = vec4(1.0, 0.0, 0.627, 1.0);
uniform float shadow_multiply_factor : hint_range(0.0, 1.0) = 0.798;
uniform float shadow_size : hint_range(-1.0, 1.0, 0.01) = 0.0;

uniform float specular_highlight_size : hint_range(0.0, 1.0, 0.001) = 0.995;
uniform vec4 specular_highlight_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

uniform float rim_light_size : hint_range(0.0, 1.0, 0.001) = 0.74;
uniform vec4 rim_light_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

uniform float rim_light_size_2 : hint_range(0.0, 1.0, 0.001) = 0.85;
uniform vec4 rim_light_color_2 : source_color = vec4(1.0, 1.0, 1.0, 1.0);
instance uniform float flash : hint_range(0.0, 1.0) = 0.0;

void fragment() 
{
	vec3 world_normal = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	vec3 sphere_normal = normalize(light_direction);
	vec3 view_dir = normalize((INV_VIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
	vec4 albedo_tex = texture(body_texture, UV);
	float shadow_mask = 1.0;
	if (use_shadows) 
	{
		float shadow_map_val = texture(shadow_mask_texture, UV).r;
		float main_dot = dot(world_normal, sphere_normal);
		float threshold = shadow_map_val - shadow_size;
		float smooth_width = fwidth(main_dot);
		shadow_mask = smoothstep(threshold - smooth_width, threshold + smooth_width, main_dot);
	}
	float rim_dot = 1.0 - clamp(dot(world_normal, view_dir), 0.0, 1.0);
	float rim_light_mask = 0.0;
	if (use_rim_light) 
	{
		float rim_mask_val = texture(rim_mask_texture, UV).r;
		rim_light_mask = step(rim_light_size, rim_dot) * rim_mask_val * shadow_mask;
	}
	float rim_light_mask_2 = 0.0;
	if (use_rim_light_2) 
	{
		rim_light_mask_2 = step(rim_light_size_2, rim_dot);
	}
	float specular_highlight_mask = 0.0;
	if (use_specular_highlight) 
	{
		vec3 half_vector = normalize(view_dir + sphere_normal);
		float specular_dot = max(dot(world_normal, half_vector), 0.0);
		float spec_mask_val = texture(specular_mask_texture, UV).r;
		specular_highlight_mask = step(specular_highlight_size, specular_dot) * spec_mask_val * shadow_mask;
	}
	vec3 multiplied_color = mix(albedo_tex.rgb, albedo_tex.rgb * shadow_tint_color.rgb, shadow_multiply_factor);
	vec3 current_stage = mix(multiplied_color, albedo_tex.rgb, shadow_mask);
	current_stage = mix(current_stage, rim_light_color.rgb, rim_light_mask);
	current_stage = mix(current_stage, specular_highlight_color.rgb, specular_highlight_mask);
	vec3 final_color = mix(current_stage, rim_light_color_2.rgb, rim_light_mask_2);
	ALBEDO = final_color;
	EMISSION = vec3(flash * 1.5);
}