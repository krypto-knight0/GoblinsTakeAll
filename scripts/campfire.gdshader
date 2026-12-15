// Based on gennai's MIT Torch Flame and Smoke Column. See THIRD_PARTY.md.
// Both use the same scrolling texture as the sea and grass on WebGL.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D flow : repeat_enable, filter_linear_mipmap;
uniform bool smoke = false;
varying float fade;

void vertex() {
    vec3 right = normalize(cross(vec3(0.,1.,0.),INV_VIEW_MATRIX[2].xyz));
    vec3 front = vec3(-right.z,0.,right.x);
    MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right,0.),vec4(0.,1.,0.,0.),vec4(front,0.),MODEL_MATRIX[3]);
    float dist = distance(CAMERA_POSITION_WORLD,MODEL_MATRIX[3].xyz);
    fade = smoothstep(.32,.94,dist)*(1.-smoothstep(29.,36.,dist));
}

void fragment() {
    float x = UV.x*2.-1.;
    float h = 1.-UV.y;
    float t = TIME;
    vec3 tint;
    float alpha;
    if (smoke) {
        vec2 p = vec2(.128*x,.23*h-.054*t);
        float billow = texture(flow,p).r-.5;
        float puff = texture(flow,p*1.58+vec2(billow*.08,.21+.019*t)).r;
        float center = x-.27*h-.63*billow*h;
        float width = .13+.45*h;
        float edge = abs(center)/width;
        float density = smoothstep(.05,.72,.93-edge+billow+.84*(puff-.5));
        alpha = .53*density*smoothstep(0.,.18,h)*(1.-smoothstep(.39,.96,h));
        tint = mix(vec3(.28,.24,.27),vec3(.88,.82,.74),smoothstep(.14,.84,puff-.22*center));
        tint += vec3(.48,.16,.015)*(1.-smoothstep(0.,.32,h));
    } else {
        vec2 p = vec2(.15*x,.27*h-.24*t);
        float curl = texture(flow,p).r-.5;
        float tip = texture(flow,p*1.94+vec2(.32,.12*t)).r-.5;
        float drift = h*(.16+.93*curl+.36*tip);
        float width = (.76-.60*h)*smoothstep(-.085,.14,h);
        float field = width-abs(x-drift)-.19*h+.41*tip+.23*curl;
        float hot = smoothstep(.035,.47,field+.115-.33*h);
        tint = mix(vec3(1.,.16,.018),vec3(1.,.66,.035),smoothstep(-.023,.21,field));
        tint = mix(tint,vec3(1.,.97,.61),hot);
        alpha = smoothstep(-.025,.05,field)*smoothstep(0.,.09,h)*(1.-smoothstep(.78,.99,h));
    }
    ALBEDO = tint;
    ALPHA = alpha*fade;
}
