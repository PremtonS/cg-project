shader_type spatial;
render_mode cull_front, unshaded;

uniform vec4 outline_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float outline_thickness : hint_range(0.0, 2, 0.001) = 0.01;
uniform float distance_scaling : hint_range(0.0, 2.0, 0.05) = 0.5;

void vertex() 
{
    float camera_distance = - (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
    float distance_factor = max(camera_distance * distance_scaling, 0.1);
    float local_thickness = outline_thickness * COLOR.r * distance_factor;
    VERTEX += NORMAL * local_thickness;
}

void fragment() 
{
    ALBEDO = outline_color.rgb;
    ALPHA = outline_color.a;
}