shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
uniform sampler2D grain : repeat_enable;
varying vec2 coord;
float hash(vec2 p) { return fract(52.982*fract(dot(p,vec2(.06711056,.00583715)))); }
void vertex(){coord=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
void fragment(){
    vec2 p=coord;
    float n=texture(grain,p*.13).r;
    float big=texture(grain,p*.021).r;
    float fine=texture(grain,p*.84).r;
    vec2 q=abs(p);
    float d=min(q.x-1.57,max(abs(q.x-11.6)-1.28,q.y-16.65));
    d=min(d,max(abs(q.y-5.8)-1.33,q.x-18.8));
    d=min(d,max(abs(q.y-16.65)-1.,q.x-11.6));
    d=min(d,max(abs(q.x-5.8)-.93,abs(q.y-4.34)-1.45));
    float road=1.-smoothstep(-.17,.31,d+.69*(n-.5)+.48*(big-.5));
    vec3 meadow=mix(vec3(.235,.455,.093),vec3(.65,.76,.235),big*.73+.27*n);
    vec3 dirt=mix(vec3(.60,.395,.207),vec3(.89,.69,.4),n*.5+big*.5);
    // Staggered, softly bevelled stone courses along the streets.
    vec2 tile=p*vec2(2.5,3.45)+.12*vec2(n,big);
    tile.x+=step(.5,fract(tile.y*.5))*.5;
    float seed=hash(floor(tile));
    vec2 cell=abs(fract(tile)-.5);
    float edge=length(max(cell-.28,0.))-.17+.064*(fine-.5);
    vec3 stone=mix(vec3(.46,.426,.365),vec3(.79,.738,.61),seed)+.08*(n-.5);
    stone+=.066*smoothstep(-.09,-.035,edge);
    float paved=(1.-smoothstep(-.025,.007,edge))*(1.-smoothstep(-.72,.1,d+.42*(n-.5)+.43*seed));
    vec3 land=mix(meadow,mix(dirt,stone,paved),road);
    vec3 sand=mix(vec3(.82,.627,.38),vec3(1.,.869,.587),big*.64+n*.36);
    sand*=mix(.74,1.,smoothstep(-.75,.065,UV.x));
    ALBEDO=mix(sand,land,smoothstep(1.2,2.72,UV.x+1.35*(big-.5)+.79*(n-.5)))+.039*(fine-.5);
    ROUGHNESS=1.;
}
