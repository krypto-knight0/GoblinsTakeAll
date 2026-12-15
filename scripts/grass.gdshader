// Adapted from Calico, Stylized Customable Grass (CC0).
// https://godotshaders.com/shader/stylized-customable-grass/
shader_type spatial;
render_mode cull_disabled, world_vertex_coords, specular_disabled, diffuse_lambert;
uniform sampler2D noise_map : repeat_enable, filter_linear_mipmap;
uniform vec3 player_position;
uniform vec3 root_color : source_color = vec3(.23,.43,.10);
uniform vec3 tips : source_color = vec3(.68,.84,.23);
uniform vec3 fern : source_color = vec3(.32,.68,.19);
uniform vec3 straw : source_color = vec3(.86,.85,.34);
uniform vec2 wind = vec2(.041,.015);
uniform float flatten_radius = .85;
varying vec3 blade_color;
void vertex() {
    vec2 p=VERTEX.xz;
    float a=textureLod(noise_map,p*.022,1.).r;
    float b=textureLod(noise_map,p*.054,1.).r;
    float gust=textureLod(noise_map,p*.013-TIME*wind,1.).r;
    float press=1.-smoothstep(.12,flatten_radius,distance(VERTEX,player_position));
    float scale=mix(.62,1.34,a*b+a*.35)+.18*(gust-.5);
    float sway=(gust-.34)*.27+.035*sin(TIME*3.+p.y*3.6+p.x*2.);
    VERTEX.y*=scale*(1.-.82*press);
    VERTEX.xz+=UV.y*(vec2(1.,.28)*sway*(1.-press)+(p-player_position.xz)*press*.6);
    NORMAL=vec3(0.,1.,0.);
    vec3 tone=mix(mix(tips,fern,smoothstep(.32,.69,a)),straw,smoothstep(.48,.85,b)*.68);
    blade_color=mix(root_color,tone,UV.y)*(.89+gust*.25-.19*press);
}
void fragment(){
    ALBEDO=blade_color;
    ROUGHNESS=1.;
}
