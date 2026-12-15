// WebGL adaptation of Malido's Absorption Based Stylized Water (CC0).
// https://godotshaders.com/shader/absorption-based-stylized-water/
// Compatibility uses [-1,1] clip Z. One depth read, no SSR ray march or fma.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D waves : repeat_enable, filter_linear_mipmap;
uniform vec3 deep : source_color = vec3(.035,.36,.68);
uniform vec3 shallow : source_color = vec3(.07,.8,.81);
uniform float absorption = .84;
uniform float edge_width = .21;
varying vec3 surface;
void vertex(){
    VERTEX.xz*=.063+.937*pow(abs(VERTEX.xz)/550.,vec2(3.));
    vec2 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
    float a=textureLod(waves,p*.029+TIME*vec2(-.018,.002),1.).r;
    float b=textureLod(waves,p*.04+TIME*vec2(.009,.018),1.).r;
    VERTEX.y+=(a+b-1.)*.138;
    surface=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
    vec2 p=surface.xz;
    float z=textureLod(depth_tex,SCREEN_UV,0.).r;
    vec4 point=INV_PROJECTION_MATRIX*vec4(vec3(SCREEN_UV,z)*2.-1.,1.);
    vec3 bottom=(INV_VIEW_MATRIX*vec4(point.xyz/point.w,1.)).xyz;
    float depth=z<.00001?24.:max(0.,surface.y-bottom.y);
    float absorbed=1.-exp(-absorption*depth);
    float a=texture(waves,p*vec2(.072,.16)+vec2(TIME*.029,0.)).r;
    float b=texture(waves,p*vec2(.044,.129)+vec2(.012,-.033)*TIME).r;
    vec2 ripple=vec2(a,b)-.5;
    vec2 uv=SCREEN_UV+.015*ripple*absorbed;
    vec3 floor_color=textureLod(screen_tex,uv,0.).rgb;
    vec3 sea=mix(shallow,deep,absorbed*absorbed);
    vec3 color=mix(floor_color*exp(-depth*vec3(1.8,.36,.12)),sea,.32+.68*absorbed);
    vec3 eye=normalize(CAMERA_POSITION_WORLD-surface);
    float fresnel=pow(1.-clamp(eye.y+.1*ripple.x,0.,1.),3.);
    color=mix(color,vec3(.29,.71,.91),fresnel*.82);
    float foam=1.-smoothstep(.03,edge_width,depth-.28*ripple.x);
    float glint=smoothstep(.67,.74,.6*a+.4*b);
    float caustic=1.-smoothstep(.01,.085,abs(a-b));
    color+=.08*caustic*(1.-absorbed)+.08*(a+b-1.);
    color=mix(color,vec3(.94,1.,1.),clamp(foam+glint*.75,0.,1.));
    ALBEDO=mix(color,vec3(.52,.84,.94),smoothstep(65.,450.,length(p)));
}
