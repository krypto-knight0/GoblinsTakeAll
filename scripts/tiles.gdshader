shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D tiles : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color;
void fragment(){
    vec3 clay=texture(tiles,UV).rgb;
    ALBEDO=tint*(.18+1.24*clay.r);
    ROUGHNESS=.84;
}
