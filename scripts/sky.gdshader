// Web adaptation of ProfesorShader's Anime Style Sky Shader (CC0).
// https://godotshaders.com/shader/anime-style-sky-shader/
shader_type sky;
render_mode disable_fog;
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform vec3 horizon : source_color = vec3(.51,.86,1.);
uniform vec3 zenith : source_color = vec3(.034,.21,.65);
uniform float cloud_cutoff = .515;
uniform float cloud_speed = .003;
uniform vec3 sun_dir = vec3(.39,.74,.55);

float coverage(vec2 uv, float t) {
    float wide = textureLod(clouds,uv+vec2(t,.09),0.).r;
    float fine = textureLod(clouds,uv*2.+vec2(t*1.55,.28),0.).r;
    return wide*(.45+.55*fine);
}
void sky() {
    float h=max(EYEDIR.y,0.);
    vec3 base=mix(horizon,zenith,pow(h,.44));
    float s=max(0.,dot(EYEDIR,normalize(sun_dir)));
    base+=vec3(1.,.92,.76)*(smoothstep(.998,.9984,s)+.29*pow(s,18.));
    // Cylindrical noise at the horizon blends into an overhead projection.
    float t=TIME*cloud_speed;
    vec2 uv=vec2(atan(EYEDIR.x,EYEDIR.z)*3./TAU,-h*1.18);
    float cover=coverage(uv,t);
    if(h>.58){
        cover=mix(cover,coverage(EYEDIR.xz*.86,t),smoothstep(.58,.85,h));
    }
    float mask=smoothstep(cloud_cutoff,cloud_cutoff+.036,cover);
    float shade=smoothstep(cloud_cutoff-.025,cloud_cutoff+.045,coverage(uv-vec2(.004,.02),t));
    vec3 white=mix(vec3(1.,.995,.96),vec3(.79,.9,1.),shade*(1.-.55*s));
    base=mix(base,white,mask*smoothstep(.015,.095,h));
    COLOR=mix(vec3(.84,.945,1.),base,smoothstep(0.,.105,h));
}
